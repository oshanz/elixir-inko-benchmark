# Spawn cost (case 1)

1,000,000 processes, each replying once and exiting. Mean of 5 runs; memory is peak RSS of the whole process.

Limits:

- The machine was not idle: the load average was about 3 when the runs started, with desktop applications open.
- The gap in spawn rate is small and moved between measurements (see below).

Raw results: [spawn.csv](../results/linux-amd-ryzen-5-4600h-31gb/spawn.csv) (Linux, Ryzen 5 4600H).

## Results

Measured on 2026-12-27 on Linux 6.18.

| Measure | Elixir | Inko | Result |
|---|---|---|---|
| Spawns per second | **579k** | 556k | Elixir 1.04x faster |
| Peak memory | 328 MiB | **48 MiB** | Inko 6.8x less |

A repeat of all five runs gave means of 582k spawns/s for Elixir and 529k for Inko (Elixir 1.10x faster), with 333 MiB and 48 MiB.

An earlier macOS run (Apple M1, built without protocol consolidation) is in [spawn.csv](../results/darwin-apple-m1-8gb/spawn.csv): 1.13M spawns/s for Elixir and 1.05M for Inko, 291 MiB and 57 MiB. It is from another machine, so don't compare it with the numbers above.
