# Fairness (case 10)

Raw results: [fairness.csv](../results/linux-amd-ryzen-5-4600h-31gb/fairness.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): 100 hog processes, 10,000 requests with one due every 1 ms, mean of 5 runs.

Latency runs from when a request was due, not when it was sent, so a late timer counts. Idle (`FAIR_HOGS=0`), p99 was about 1.8 ms in Elixir and 10 ms in Inko, nearly all of it the client waking late. With 11 hogs, one fewer than the 12 threads, p99 was about 3.4 ms and 11 ms. With 12 or more, Inko never finished. These two settings were run by hand and are not in `results/`.

## Why Inko starves

Inko's threads look at the shared run queue only when they have nothing else to run. This explanation comes from reading the 0.22.0 runtime and matches the runs above; the runtime was not instrumented.

- A preempted process goes back on its own thread's queue (`inko_process_yield` in `rt/src/runtime/process.rs`).
- A thread takes from its own queue first, then other threads' queues, then the shared one (`rt/src/scheduler/process.rs`).
- A process whose `sleep` ends goes on the shared queue (`rt/src/scheduler/timeouts.rs`).

With a hog on every thread, each thread keeps resuming its own, so `Main` is never picked up after `sleep` and sends no requests. With 11 hogs, the spare thread reaches the shared queue. Processes spawned by `Main` also start there: with 48 hogs, only 11 or 12 ever ran.

The graphs show 100 hogs on 12 threads. Which hog lands on which thread is illustrative. The Elixir side describes the BEAM from general knowledge, not from its source.

Elixir: every ready process is in some thread's queue.

```text
THREAD    RUNNING   ITS OWN QUEUE (front → back)
──────    ───────   ──────────────────────────────────────────
  T1       h1       h13  h25  h37  h49  h61  h73  h85  h97  ◄── Main joins here
  T2       h2       h14  h26  h38  h50  h62  h74  h86  h98
  T3       h3       h15  h27  h39  h51  h63  h75  h87  h99
  T4       h4       h16  h28  h40  h52  h64  h76  h88  h100
  T5       h5       h17  h29  h41  h53  h65  h77  h89
  ...      ...      ...
  T12      h12      h24  h36  h48  h60  h72  h84  h96
            ▲                                          │
            └──── turn over: go to the back ───────────┘

Asleep until a message arrives:  Echo, Collector
Request path:                    Main ──► Echo ──► Collector
```

Inko: `Main` and the hogs that never started wait in the shared queue.

```text
SHARED QUEUE    h13  h14  h15  ...  h99  h100  Main
                ╳ not read while a thread's own queue has a hog

THREAD    RUNNING   ITS OWN QUEUE
──────    ───────   ─────────────────────────────
  T1       h1       empty ⟲ preempted h1 goes in and comes straight out
  T2       h2       empty ⟲
  T3       h3       empty ⟲
  ...      ...      ...
  T12      h12      empty ⟲

Main thread (extra, runs only Main):  waits for a worker to hand Main over
Waiting for a message:                Echo, Collector
Request path:                         Main ╳ Echo ╳ Collector   (0 requests sent)
```

## Design decisions

Neither scheduler is tuned.

- **Requests are sent at a fixed rate**, without waiting for earlier replies, so a long stall counts against every request due during it. Sending one request at a time would be simpler, but a stall would count as one slow request. The cost is that timer differences show up, so the programs also report how late requests were sent (`late_p999_ns`).
- **Hogs never sleep or send messages.** Their arithmetic is kept live so it can't be optimised away.
- **Starvation is a result, not a failure.** `run.sh` kills a run after `FAIR_TIMEOUT` seconds and records it as `starved`.
