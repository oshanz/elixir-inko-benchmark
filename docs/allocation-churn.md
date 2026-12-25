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
- Measured on macOS (Apple M1), so not directly comparable with the Linux rows.
- Inko's max varied a lot between runs (75 µs to 5.2 ms), so it needs more runs.

Raw results: [churn.csv](../results/darwin-apple-m1-8gb/churn.csv).

## Results

| Measure | Elixir | Inko | Result |
|---|---|---|---|
| p99.9 | **24.4 µs** | 30.3 µs | Elixir 1.2x lower |
| Max | 15.6 ms | **1.1 ms** | Inko 14x lower |
| Peak memory | 367 MiB | **49 MiB** | Inko 7.5x less |

Inko's mean max comes mostly from one run of 5.2 ms; its median max is 144 µs.
