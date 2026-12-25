# Fairness (case 10)

Raw results: [fairness.csv](../results/linux-amd-ryzen-5-4600h-31gb/fairness.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): 100 hog processes, 10,000 requests with one due every 1 ms, mean of 5 runs.

Latency runs from when a request was due, not when it was sent, so a late timer counts. Idle (`FAIR_HOGS=0`), p99 was about 1.8 ms in Elixir and 10 ms in Inko, nearly all of it the client waking late. With 11 hogs, one fewer than the 12 threads, p99 was about 3.4 ms and 11 ms. With 12 or more, Inko never finished. These two settings were run by hand and are not in `results/`.

## Design decisions

Neither scheduler is tuned.

- **Requests are sent at a fixed rate**, without waiting for earlier replies, so a long stall counts against every request due during it. Sending one request at a time would be simpler, but a stall would count as one slow request. The cost is that timer differences show up, so the programs also report how late requests were sent (`late_p999_ns`).
- **Hogs never sleep or send messages.** Their arithmetic is kept live so it can't be optimised away.
- **Starvation is a result, not a failure.** `run.sh` kills a run after `FAIR_TIMEOUT` seconds and records it as `starved`.
