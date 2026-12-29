# Broadcast (case 11): one payload to 10,000 subscribers

Raw results: [broadcast.csv](../results/linux-amd-ryzen-5-4600h-31gb/broadcast.csv) (Linux, Ryzen 5 4600H); [broadcast.csv](../results/darwin-apple-m1-8gb/broadcast.csv) (macOS, Apple M1).

Measured on 2026-12-27 on Linux 6.18 (Ryzen 5 4600H, 12 threads). One publisher sends the same payload to 10,000 subscriber processes and waits for every reply, 100 times. Each figure is the mean of 5 runs. The CPU governor was `schedutil` and the machine was not idle: the load average was about 1.1 before the run.

Shown here is the Elixir program with 3 subscribers and 1 timed round. Inko collects the replies differently, see [How the replies are collected](#how-the-replies-are-collected).

```mermaid
sequenceDiagram
    participant P as publisher
    participant A as subscriber 1
    participant B as subscriber 2
    participant C as subscriber 3

    Note over P,C: subscribers spawned, payload built, one untimed round
    Note over P: timer starts
    P->>A: payload
    P->>B: payload
    P->>C: payload
    A-->>P: size + last byte
    B-->>P: size + last byte
    C-->>P: size + last byte
    Note over P: all 3 replied, timer stops
```

Replies can arrive in any order, and may start before the last send.

Two payload sizes are used. 1 MB is a stress test, closer to pushing config or media. 1 KB stands for a chat message or a live feed update.

| Payload | Elixir time per broadcast | Inko time per broadcast | Elixir peak memory | Inko peak memory |
|---|---|---|---|---|
| 1 KB | **10 ms** | 16 ms | 200 MiB | **84 MiB** |
| 1 MB | **10 ms** | 16 ms | 146 MiB | **85 MiB** |

- **The time is from the first send until the last reply**, so it includes the replies. It is about 1 µs per subscriber in Elixir and 1.6 µs in Inko. Why they differ was not profiled.
- **Neither language copies the payload.** Every subscriber keeps it, so 10,000 copies of 1 MB would need about 10 GB. Erlang reference counts binaries over 64 bytes and Inko reference counts `String`. This is why the two sizes take the same time, unlike [large messages](large-messages.md), where Erlang copies.
- **Elixir used more memory at 1 KB than at 1 MB** in every run. Why was not checked.

## macOS (Apple M1)

Measured on 2026-12-25 on macOS 27.0.1 (Apple M1, 8 GB), with the same sizes and run counts. The load average was about 3 before the run. This is a different machine from the Linux one, so do not compare the two tables.

| Payload | Elixir time per broadcast | Inko time per broadcast | Elixir peak memory | Inko peak memory |
|---|---|---|---|---|
| 1 KB | **8.7 ms** | 18 ms | **178 MiB** | 324 MiB |
| 1 MB | **8.8 ms** | 18 ms | **153 MiB** | 326 MiB |

- **Elixir was about 2.1 times faster** at both sizes.
- **Elixir also used less memory,** 1.8 times less at 1 KB and 2.1 times less at 1 MB. On Linux, Inko used less.
- **Inko's memory is higher here because macOS uses 16 KB pages.** A memory map (`vmmap`) showed each process with a 1 MiB stack mapping and two 16 KB pages of it in memory: the first page (most likely Inko's per-process data) and the one stack page in use. That is 32 KB per subscriber, about 312 MB for 10,000. Peak memory, measured with 1 KB and 10 rounds, rose with the subscriber count: 6 MiB for 1, 39 for 1,000, 165 for 5,000, 323 for 10,000 and 640 for 20,000.
- **With 4 KB pages the same two pages are 8 KB,** about 78 MiB for 10,000, which fits the Linux figures. This was worked out, not measured on Linux.

## How these were measured

`./run.sh broadcast` builds both programs (`MIX_ENV=prod mix compile`, `inko build --release`; the figures here predate the Mix build and used `elixirc`) and runs each language and payload size 5 times. The tables show the mean. No profiler or hyperfine is used.

| What | Tool |
|---|---|
| Time per broadcast | A timer in each program (`System.monotonic_time`, `std.time.Instant`), started after setup and one untimed warm-up round; the elapsed time is divided by the 100 rounds. |
| Peak memory | `/usr/bin/time -l` on macOS, `/usr/bin/time -f '%M'` on Linux: peak RSS of the whole process, including setup |
| Correctness | `run.sh` checks the sum of the replies on every run |

The macOS memory investigation was done by hand and is not part of `run.sh`, and its output is not in `results/`:

| What | Tool |
|---|---|
| Page size (16 KB) | `pagesize` |
| Peak memory against subscriber count (1 to 20,000) | `/usr/bin/time -l` on the Inko binary, one run per count, 1 KB and 10 rounds |
| The two pages in memory per process | `vmmap` on the running Inko process |

`vmmap` was not run on Elixir, so why Elixir's memory changes less between machines was not measured. It is likely that the BEAM allocates process heaps from its own memory pools.

## How the replies are collected

- **Elixir:** each subscriber sends its reply to the publisher's mailbox.
- **Inko:** an async process has no mailbox it can read from, so subscribers call a collector process, which wakes the publisher through a `Channel` once per round.

A first Inko version had each subscriber reply on a `Channel` directly. It took about 130 ms per broadcast, about 6 times longer, in 5 runs of each size. That was with the publisher receiving in `Main`: from an ordinary process it took about 56 to 58 ms (one run 75 ms), about 3 times longer. A `Channel` is itself a process, and each `receive` is a round trip to it.

The sum of the replies (payload size plus last byte) is checked on every run.

## Review findings

A review on 2026-12-25 found no critical problems, and Elixir stayed about 2 times faster. Its timings were for diagnosis: they are not in `results/`.

**Important**

1. **The table's Inko time includes some setup.** A process's stack is created when it first runs, so Inko created 10,000 stacks inside the timed section, which Elixir mostly avoids. At 1 KB, Inko took about 180 ms per broadcast over 1 round, 35 ms over 10 and 20 ms over 100. With one untimed round first it averaged 18.9 ms against 20.7 ms (8 runs each), so the Inko time measured then was about 9% high. Both programs now run an untimed warm-up round. The figures above include it: Linux was measured again on 2026-12-27.

**Minor**

2. Elixir's peak memory grows with the number of rounds: about 107 MiB after 1, 219 MiB after 100 and 246 MiB after 500. Inko stayed at about 85 MiB.
3. The first Inko version's figures were measured by hand: they are not in `results/`. The review reproduced them at 1 KB only.
4. A lost reply hung the run instead of failing it. `run.sh` now kills a run after `RUN_TIMEOUT` seconds (600 by default); the programs still have no timeout.

Not checked by the review: macOS, bash 3.2, why the two languages differ in speed, and the effect of the CPU governor and background load.

## Design decisions

The goal is what it costs each language to send one payload to many processes. Network delivery and pub/sub libraries are out of scope.

- **The payload is shared and immutable** (an Elixir binary, an Inko `String`), which is what a real program in either language would use. So the case does not show a copying difference.
- **Rejected: a copy per subscriber** (Inko `ByteArray`). It would show the cost of copying, but needs about 10 GB at 1 MB and is not how one would write it.
- **Every subscriber keeps the payload in its state**, so that any copying would show up in memory.
- **The clock starts after setup** (subscribers spawned, payload built, one untimed warm-up round), and a round starts only when every reply to the previous one is in.
