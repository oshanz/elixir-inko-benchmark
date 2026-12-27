# Allocation churn (case 7)

## what

Allocation churn is a high rate of creating short-lived objects: a program allocates memory, uses it briefly, drops it and allocates again. The memory in use can stay small while the total allocated over time is large, so the cost being measured is that of allocating and reclaiming.

- **Elixir:** each process has its own heap with a generational garbage collector. Allocating is cheap and a collection copies only what is still alive, but long-lived data in the same process adds to the cost of a full collection.
- **Inko:** there is no garbage collector. A value is freed when its owner goes out of scope, so each short-lived object costs an allocation and a free.

## How it was measured

Each program times itself:

1. It creates 1,000,000 pairs and keeps them alive for the whole run.
2. It runs 200,000 iterations. Each one allocates 1,000 short-lived pairs, sums them and drops them, timed with a monotonic clock.
3. It saves every iteration's time, sorts them, and takes p99.9 and max.
4. It prints a checksum, p99.9 and max.

`run.sh churn` runs each language 5 times, records the peak RSS of the whole process and fails if the checksums differ. The results below are means of the 5 runs.

Limits:

- Only p99.9 and max are saved, not the median or p99.
- The saved times stay in memory, so they add to peak RSS and to the data Elixir's collector handles.
- The machine was not idle: desktop applications kept the load average around 5 to 6. Tail latency is sensitive to that.
- Max comes from a single iteration per run, and Inko's ranged from 0.93 to 1.74 ms.

Raw results: [churn.csv](../results/linux-amd-ryzen-5-4600h-31gb/churn.csv) (Linux, Ryzen 5 4600H).

## Results

Measured on 2026-12-27 on Linux 6.18.

| Measure | Elixir | Inko | Result |
|---|---|---|---|
| p99.9 | 175 µs | **96 µs** | Inko 1.8x lower |
| Max | 16.8 ms | **1.2 ms** | Inko 14x lower |
| Peak memory | 368 MiB | **60 MiB** | Inko 6.2x less |

A repeat of all five runs gave similar means: p99.9 of 170 µs for Elixir and 100 µs for Inko, max of 16.9 ms and 0.78 ms.

An earlier macOS run (Apple M1, built without protocol consolidation) is in [churn.csv](../results/darwin-apple-m1-8gb/churn.csv): p99.9 of 24.4 µs for Elixir and 30.3 µs for Inko, max of 15.6 ms and 1.1 ms, 367 MiB and 49 MiB. It is from another machine, so don't compare it with the numbers above.
