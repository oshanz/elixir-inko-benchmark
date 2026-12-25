| # | Case | What to do | Measure | Elixir | Inko | Result | Tested on |
|---|---|---|---|---|---|---|---|
| 1 | [Spawn cost](docs/spawn-cost.md) | Start 100k to 1M processes that each reply once | Spawn time, memory per process | **about 1.13M spawns/s**<br>about 291 MiB | about 1.05M spawns/s<br>**about 57 MiB** | Elixir 1.08x faster; Inko 5.1x less memory | [Mac](results/darwin-unrecorded/) |
| 2 | [Ring](docs/ring.md) | Pass a token around 1,000 processes millions of times | Messages per second | **about 3.05M msg/s**<br>about 73 MiB | about 0.55M msg/s<br>**about 11 MiB** | Elixir 5.5x faster; Inko 6.6x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 3 | [Large messages](docs/large-messages.md) | Send big nested structures between processes | Throughput, peak memory | about 127 msg/s<br>about 702 MiB | **about 78.5k msg/s**<br>**about 15 MiB** | Inko 618x faster, 47x less memory | [Mac](results/darwin-unrecorded/) |
| 4 | [Data pipeline](docs/data-pipeline.md) | Generate, transform and aggregate records in separate processes | Records per second, memory | **about 4.98M records/s**<br>about 492 MiB | about 0.48M records/s<br>**about 162 MiB** | Elixir 10x faster; Inko 3.0x less memory | [Mac](results/darwin-unrecorded/) |
| 5 | [CPU-bound](docs/cpu-bound.md) | n-body, spectral-norm, binary-trees, parsing | Run time | n-body: 8.84 s, 67 MiB<br>spectral-norm: 2.73 s, 67 MiB<br>binary-trees: **1.22 s**, 188 MiB<br>parsing: **1.14 s**, 635 MiB | n-body: **0.58 s**, **3.4 MiB**<br>spectral-norm: **0.17 s**, **3.5 MiB**<br>binary-trees: 5.49 s, **75 MiB**<br>parsing: 1.56 s, **46 MiB** | n-body: Inko 15x faster, 20x less memory<br>spectral-norm: Inko 16x faster, 19x less memory<br>binary-trees: Elixir 4.5x faster, Inko 2.5x less memory<br>parsing: Elixir 1.4x faster, Inko 14x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 6 | [Parallel scaling](docs/parallel-scaling.md) | Run CPU work on 1, 2, 4 and 8 cores | Speedup per core | **per core on 2 / 4 / 8:<br>99% / 100% / 75%**<br>7.91 s on 1, 1.31 s on 8<br>about 64 MiB | per core on 2 / 4 / 8:<br>98% / 95% / 64%<br>**1.99 s on 1, 0.39 s on 8**<br>**about 3 MiB** | Elixir scales better (6.0x vs 5.1x on 8); Inko 3.4x to 4.0x faster | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 7 | [Allocation churn](docs/allocation-churn.md) | Allocate and drop many objects under load | p99.9 and max latency | **p99.9 about 24 µs**<br>max about 15.6 ms<br>about 367 MiB | p99.9 about 30 µs<br>**max about 1.1 ms**<br>**about 49 MiB** | Elixir 1.2x lower p99.9; Inko 14x lower max, 7.5x less memory | [Mac](results/darwin-unrecorded/) |
| 8 | [Memory footprint](docs/memory-footprint.md) | Hold 100k processes with real state | Peak and steady memory | **about 379 MiB steady<br>about 384 MiB peak** | about 892 MiB steady<br>about 892 MiB peak | Elixir 2.4x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 9 | [Startup](docs/startup.md) | Run a short command-line program | Wall-clock time | 144 ms<br>67 MiB | **1.4 ms**<br>**4 MiB** | Inko 103x faster, 17x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 10 | [Fairness](docs/fairness.md) | Send small requests while other processes hog the CPU | p99 and p99.9 latency | **p99 about 9.0 ms<br>p99.9 about 16 ms**<br>about 68 MiB | starved: no result within 60 s | Elixir answers; Inko never does with 100 hogs | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 11 | [Broadcast](docs/broadcast.md) | Send a 1 KB or 1 MB binary to 10,000 subscribers | Delivery time, memory | 1 KB: **9.8 ms**, 215 MiB<br>1 MB: **10 ms**, 156 MiB | 1 KB: 20 ms, **84 MiB**<br>1 MB: 20 ms, **85 MiB** | 1 KB: Elixir 2.1x faster, Inko 2.6x less memory<br>1 MB: Elixir 2.0x faster, Inko 1.8x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 12 | [Many connections](docs/many-connections.md) | Hold many WebSocket or TCP clients | Max connections, latency, memory | all of 100,000<br>p99 about 2.3 ms<br>about 1.74 GiB | all of 100,000<br>p99 about 2.1 ms<br>**about 1.54 GiB** | Same p99; Inko 1.1x less memory at 100k, 8x less at 1k. No maximum found | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 13 | [Building output](docs/building-output.md) | Assemble large responses from many small strings | Throughput, allocations (as peak memory) | **about 319 responses/s**<br>about 86 MiB | about 286 responses/s<br>**about 4.4 MiB** | Elixir 1.1x faster; Inko 19x less memory | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 14 | [HTTP + JSON](docs/http-json.md) | Parse, compute and respond under load | Requests per second, latency | about 58k req/s on 256 connections<br>p99 1.6 ms at 17k req/s<br>about 133 MiB | **about 62k req/s on 256 connections<br>p99 1.2 ms at 17k req/s<br>about 9 MiB** | Inko 1.07x faster, 15x less memory; Elixir 1.1x faster on 8 connections | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |
| 15 | [Fault recovery](docs/fault-recovery.md) | Inject failures under load | Throughput during failures | **about 905k req/s at 10% failures**<br>about 1.06M with none<br>about 78 MiB | about 332k req/s at 10% failures<br>about 345k with none<br>**about 6.6 MiB** | Elixir 2.7x faster at 10% failures; Inko 12x less memory. An Inko panic would still end the program | [Linux, Ryzen 5 4600H](results/linux-amd-ryzen-5-4600h-31gb/) |

## About the results

Better values in the table above are in bold. Each program result is run time or throughput, then peak memory. Each case name links to a page about that case.

| Machine | CPU | Memory | OS | Cases |
|---|---|---|---|---|
| Linux | AMD Ryzen 5 4600H (6 cores, 12 threads) | 30 GiB | openSUSE Tumbleweed, kernel 6.18 | 2, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15 |
| macOS | not recorded | not recorded | macOS | 1, 3, 4, 7 |

Don't compare results across the two machines. "Tested on" links every machine that has results for the row. The figures in the row come from the first one listed.

| Tool | Version |
|---|---|
| Elixir | 1.20.5 |
| Erlang/OTP | 29.1.2 |
| Inko | 0.22.0 |
| hyperfine | 2.0.0 |
| Bandit | 1.16.0 |
| oha | 1.17.0 |
| jq | 1.8.2 |

These are preliminary: on the Linux machine the CPU governor was `schedutil`, not `performance`, and the machine was not idle. Elixir times include about 0.14 s of BEAM startup.

## Running

Cases 9 (startup), 7 (allocation churn), 5 (CPU-bound), 4 (data pipeline), 3 (large messages), 2 (ring), 1 (spawn), 6 (parallel scaling), 10 (fairness), 8 (memory footprint), 11 (broadcast), 12 (many connections), 13 (building output), 14 (HTTP + JSON) and 15 (fault recovery) are implemented. Tool versions are pinned in `mise.toml`.

```sh
mise install
./run.sh            # everything
./run.sh cpu        # or: startup, ring, spawn, largemsg, pipeline, churn, fairness, scaling, memory, faults, output, http, connections, broadcast
NBODY=1000000 ./run.sh cpu
```

Results are written to a folder per machine, named from its OS, CPU and memory, such as `results/linux-amd-ryzen-5-4600h-31gb/`. Set `RESULTS` to use another folder.

- Elixir is compiled ahead of time and run with plain `erl`, without the `elixir` command's boot.
- Inko 0.22 has no `Float` square root in its standard library, so the Inko programs call C's `sqrt`.
- Inko evaluates binary operators strictly left to right, so parenthesize mixed expressions.
- More in [Inko limitations](docs/inko-limitations.md).
