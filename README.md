| # | Case | What to do | Measure | Elixir | Inko | Result |
|---|---|---|---|---|---|---|
| 1 | Spawn cost | Start 100k to 1M processes that each reply once | Spawn time, memory per process | **about 1.13M spawns/s**<br>about 291 MiB | about 1.05M spawns/s<br>**about 57 MiB** | Elixir 1.08x faster; Inko 5.1x less memory |
| 2 | Ring | Pass a token around 1,000 processes millions of times | Messages per second | **about 3.05M msg/s**<br>about 73 MiB | about 0.55M msg/s<br>**about 11 MiB** | Elixir 5.5x faster; Inko 6.6x less memory |
| 3 | Large messages | Send big nested structures between processes | Throughput, peak memory | about 127 msg/s<br>about 702 MiB | **about 78.5k msg/s**<br>**about 15 MiB** | Inko 618x faster, 47x less memory |
| 4 | Data pipeline | Generate, transform and aggregate records in separate processes | Records per second, memory | **about 4.98M records/s**<br>about 492 MiB | about 0.48M records/s<br>**about 162 MiB** | Elixir 10x faster; Inko 3.0x less memory |
| 5 | CPU-bound | n-body, spectral-norm, binary-trees, parsing | Run time | n-body: 8.84 s, 67 MiB<br>spectral-norm: 2.73 s, 67 MiB<br>binary-trees: **1.22 s**, 188 MiB<br>parsing: **1.14 s**, 635 MiB | n-body: **0.58 s**, **3.4 MiB**<br>spectral-norm: **0.17 s**, **3.5 MiB**<br>binary-trees: 5.49 s, **75 MiB**<br>parsing: 1.56 s, **46 MiB** | n-body: Inko 15x faster, 20x less memory<br>spectral-norm: Inko 16x faster, 19x less memory<br>binary-trees: Elixir 4.5x faster, Inko 2.5x less memory<br>parsing: Elixir 1.4x faster, Inko 14x less memory |
| 6 | Parallel scaling | Run CPU work on 1, 2, 4 and 8 cores | Speedup per core | **per core on 2 / 4 / 8:<br>99% / 100% / 75%**<br>7.91 s on 1, 1.31 s on 8<br>about 64 MiB | per core on 2 / 4 / 8:<br>98% / 95% / 64%<br>**1.99 s on 1, 0.39 s on 8**<br>**about 3 MiB** | Elixir scales better (6.0x vs 5.1x on 8); Inko 3.4x to 4.0x faster |
| 7 | Allocation churn | Allocate and drop many objects under load | p99.9 and max latency | **p99.9 about 24 µs**<br>max about 15.6 ms<br>about 367 MiB | p99.9 about 30 µs<br>**max about 1.1 ms**<br>**about 49 MiB** | Elixir 1.2x lower p99.9; Inko 14x lower max, 7.5x less memory |
| 8 | [Memory footprint](docs/memory-footprint.md) | Hold 100k processes with real state | Peak and steady memory | **about 379 MiB steady<br>about 384 MiB peak** | about 892 MiB steady<br>about 892 MiB peak | Elixir 2.4x less memory |
| 9 | Startup | Run a short command-line program | Wall-clock time | 144 ms<br>67 MiB | **1.4 ms**<br>**4 MiB** | Inko 103x faster, 17x less memory |
| 10 | Fairness | Send small requests while other processes hog the CPU | p99 and p99.9 latency | **p99 about 9.0 ms<br>p99.9 about 16 ms**<br>about 68 MiB | starved: no result within 60 s | Elixir answers; Inko never does with 100 hogs |
| 11 | Broadcast | Send a 1 MB binary to 10,000 subscribers | Delivery time, memory |  |  |  |
| 12 | Many connections | Hold many WebSocket or TCP clients | Max connections, latency, memory |  |  |  |
| 13 | Building output | Assemble large responses from many small strings | Throughput, allocations |  |  |  |
| 14 | HTTP + JSON | Parse, compute and respond under load | Requests per second, latency |  |  |  |
| 15 | [Fault recovery](docs/fault-recovery.md) | Inject failures under load | Throughput during failures | **about 905k req/s at 10% failures**<br>about 1.06M with none<br>about 78 MiB | about 332k req/s at 10% failures<br>about 345k with none<br>**about 6.6 MiB** | Elixir 2.7x faster at 10% failures; Inko 12x less memory. An Inko panic would still end the program |

## About the results

First run, 2026-12-24, on an AMD Ryzen 5 4600H (6 cores, 12 threads), Linux 6.18. Elixir 1.20.5 (Erlang 29.1.2), Inko 0.22.0. Better values in the table above are in bold, and blank cells are not implemented yet. Each program result is run time or throughput, then peak memory.

Sizes: data pipeline 5,000,000 records through three processes; large messages 1,000 x 1,000 nested integers passed back and forth between two processes for 200 hops; spawn 1,000,000 processes; ring 1,000 processes and 5,000,000 hops; n-body 5,000,000 steps; spectral-norm n = 1,500; binary-trees depth 19; parsing 1,000,000 lines; startup prints one line.

The spawn, large-messages, pipeline and churn rows were measured later, on macOS, so it isn't directly comparable with the Linux numbers. It is the mean of 5 runs; memory is peak RSS of the whole process, and each process replies once and exits.

The fairness row was measured on 2026-12-25 on the Linux machine above (Ryzen 5 4600H, Linux 6.18): 100 hog processes, 10,000 requests with one due every 1 ms, mean of 5 runs.

The parallel-scaling row was measured on 2026-12-25 on the Linux machine above: 64 processes of 40,000,000 integer steps each, mean of 5 runs, timed inside the program (no runtime startup). Memory is on 8 threads.

The memory-footprint row was measured on 2026-12-25 on the Linux machine above: 100,000 processes, each holding 100 integers, mean of 5 runs. Steady memory is the resident size read with `ps` while every process is idle; peak is the peak RSS of the whole run.

The fault-recovery row was measured on 2026-12-25 on the Linux machine above: 100 workers, 1,000,000 requests, mean of 5 runs, timed inside the program (no runtime startup). Memory is peak RSS at 10% failures.

These are preliminary: the CPU governor was `schedutil`, not `performance`, and the machine was not idle. Elixir times include about 0.14 s of BEAM startup.

### Parallel scaling (case 6)

| Cores | Elixir time | Elixir speedup | Elixir per core | Inko time | Inko speedup | Inko per core |
|---|---|---|---|---|---|---|
| 1 | 7.91 s | 1.00x | 100% | **1.99 s** | 1.00x | 100% |
| 2 | 4.00 s | **1.98x** | **99%** | **1.02 s** | 1.95x | 98% |
| 4 | 1.97 s | **4.02x** | **100%** | **0.52 s** | 3.79x | 95% |
| 8 | 1.31 s | **6.04x** | **75%** | **0.39 s** | 5.10x | 64% |

Speedup is the time on 1 core divided by the time on N cores; per core is that divided by N.

## Running

Cases 9 (startup), 7 (allocation churn), 5 (CPU-bound), 4 (data pipeline), 3 (large messages), 2 (ring), 1 (spawn), 6 (parallel scaling), 10 (fairness), 8 (memory footprint) and 15 (fault recovery) are implemented. Tool versions are pinned in `mise.toml`.

```sh
mise install
./run.sh            # everything
./run.sh cpu        # or: startup, ring, spawn, largemsg, pipeline, churn, fairness, scaling, memory, faults
NBODY=1000000 ./run.sh cpu
```

Results are written to `results/`.

- Memory footprint: the state is an Elixir tuple and an Inko array, with default runtime settings (no hibernation or heap tuning). With no integers, peak memory was about 360 MiB in Elixir and 814 MiB in Inko; with 1,000 it was about 1.1 GiB and 1.5 GiB. These were single runs by hand and are not in `results/`. [Why Inko is higher](docs/memory-footprint.md).
- Data pipeline: one record is one message per stage, and the generator doesn't wait for the later stages, so the mailboxes fill up; that is where the memory goes.
- Allocation churn: one process holds 1,000,000 live pairs, then runs 200,000 iterations that each allocate 1,000 short-lived pairs, sum them and drop them. Latency is the time of one iteration; p99.9 and max are the mean over 5 runs. Inko's max varied a lot between runs (75 µs to 5.2 ms), so it needs more runs.
- Large messages: Erlang copies the structure on every send, while Inko moves a `uni` value without copying, so this case mostly shows that difference.
- Elixir is compiled ahead of time and run with plain `erl`, without the `elixir` command's boot.
- Fairness: latency runs from when a request was due, not when it was sent, so a late timer counts. Idle (`FAIR_HOGS=0`), p99 was about 1.8 ms in Elixir and 10 ms in Inko, nearly all of it the client waking late. With 11 hogs, one fewer than the 12 threads, p99 was about 3.4 ms and 11 ms. With 12 or more, Inko never finished. These two settings were run by hand and are not in `results/`.
- Parallel scaling: cores are limited by scheduler threads (`erl +S N:N`, `INKO_PROCESS_THREADS=N`), not by pinning CPUs. The machine has 6 cores and 12 threads, so 8 threads cannot each have their own core, and part of the drop at 8 is the hardware. Clock boost with fewer busy cores may also lower the per-core figures.
- Inko 0.22 has no `Float` square root in its standard library, so the Inko programs call C's `sqrt`.
- Inko evaluates binary operators strictly left to right, so parenthesize mixed expressions.
