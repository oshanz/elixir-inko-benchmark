# Elixir vs. Inko benchmarks

The same programs written in both languages, compared on speed, latency and memory. Better values are in **bold**. Each case name links to its details.

| # | Case | Description | Measure | Elixir | Inko | Result |
|---|---|---|---|---|---|---|
| 1 | [Spawn cost](docs/spawn-cost.md) | 100k to 1M processes are started, and each replies once | Spawn time, memory per process | <table><tr><td>Spawns/s</td><td><b>about 1.13M</b></td></tr><tr><td>Memory</td><td>about 291 MiB</td></tr></table> | <table><tr><td>Spawns/s</td><td>about 1.05M</td></tr><tr><td>Memory</td><td><b>about 57 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Elixir 1.08x faster</td></tr><tr><td>Memory</td><td>Inko 5.1x less</td></tr></table> |
| 2 | [Ring](docs/ring.md) | A token is passed around 1,000 processes millions of times | Messages per second | <table><tr><td>Messages/s</td><td><b>about 3.05M</b></td></tr><tr><td>Memory</td><td>about 73 MiB</td></tr></table> | <table><tr><td>Messages/s</td><td>about 0.55M</td></tr><tr><td>Memory</td><td><b>about 11 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Elixir 5.5x faster</td></tr><tr><td>Memory</td><td>Inko 6.6x less</td></tr></table> |
| 3 | [Large messages](docs/large-messages.md) | Big nested structures are sent between processes | Throughput, peak memory | <table><tr><td>Messages/s</td><td>about 127</td></tr><tr><td>Memory</td><td>about 702 MiB</td></tr></table> | <table><tr><td>Messages/s</td><td><b>about 78.5k</b></td></tr><tr><td>Memory</td><td><b>about 15 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Inko 618x faster</td></tr><tr><td>Memory</td><td>Inko 47x less</td></tr></table> |
| 4 | [Data pipeline](docs/data-pipeline.md) | Records are generated, transformed and aggregated in separate processes | Records per second, memory | <table><tr><td>Records/s</td><td><b>about 4.98M</b></td></tr><tr><td>Memory</td><td>about 492 MiB</td></tr></table> | <table><tr><td>Records/s</td><td>about 0.48M</td></tr><tr><td>Memory</td><td><b>about 162 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Elixir 10x faster</td></tr><tr><td>Memory</td><td>Inko 3.0x less</td></tr></table> |
| 5 | [CPU-bound](docs/cpu-bound.md) | Single-program compute work: n-body, spectral-norm, binary-trees, parsing | Run time | <table><tr><th>Program</th><th>Run time</th><th>Memory</th></tr><tr><td>n-body</td><td>8.84 s</td><td>67 MiB</td></tr><tr><td>spectral-norm</td><td>2.73 s</td><td>67 MiB</td></tr><tr><td>binary-trees</td><td><b>1.22 s</b></td><td>188 MiB</td></tr><tr><td>parsing</td><td><b>1.14 s</b></td><td>635 MiB</td></tr></table> | <table><tr><th>Program</th><th>Run time</th><th>Memory</th></tr><tr><td>n-body</td><td><b>0.58 s</b></td><td><b>3.4 MiB</b></td></tr><tr><td>spectral-norm</td><td><b>0.17 s</b></td><td><b>3.5 MiB</b></td></tr><tr><td>binary-trees</td><td>5.49 s</td><td><b>75 MiB</b></td></tr><tr><td>parsing</td><td>1.56 s</td><td><b>46 MiB</b></td></tr></table> | <table><tr><th>Program</th><th>Run time</th><th>Memory</th></tr><tr><td>n-body</td><td>Inko 15x faster</td><td>Inko 20x less</td></tr><tr><td>spectral-norm</td><td>Inko 16x faster</td><td>Inko 19x less</td></tr><tr><td>binary-trees</td><td>Elixir 4.5x faster</td><td>Inko 2.5x less</td></tr><tr><td>parsing</td><td>Elixir 1.4x faster</td><td>Inko 14x less</td></tr></table> |
| 6 | [Parallel scaling](docs/parallel-scaling.md) | The same CPU work is run on 1, 2, 4 and 8 cores | Speedup per core | <table><tr><th>Cores</th><th>Per core</th></tr><tr><td>2</td><td><b>99%</b></td></tr><tr><td>4</td><td><b>100%</b></td></tr><tr><td>8</td><td><b>75%</b></td></tr></table><table><tr><td>Time on 1</td><td>7.91 s</td></tr><tr><td>Time on 8</td><td>1.31 s</td></tr><tr><td>Memory</td><td>about 64 MiB</td></tr></table> | <table><tr><th>Cores</th><th>Per core</th></tr><tr><td>2</td><td>98%</td></tr><tr><td>4</td><td>95%</td></tr><tr><td>8</td><td>64%</td></tr></table><table><tr><td>Time on 1</td><td><b>1.99 s</b></td></tr><tr><td>Time on 8</td><td><b>0.39 s</b></td></tr><tr><td>Memory</td><td><b>about 3 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Scaling on 8</td><td>Elixir better (6.0x vs 5.1x)</td></tr><tr><td>Speed</td><td>Inko 3.4x to 4.0x faster</td></tr></table> |
| 7 | [Allocation churn](docs/allocation-churn.md) | Many objects are allocated and dropped under load | p99.9 and max latency | <table><tr><td>p99.9</td><td><b>about 24 µs</b></td></tr><tr><td>Max</td><td>about 15.6 ms</td></tr><tr><td>Memory</td><td>about 367 MiB</td></tr></table> | <table><tr><td>p99.9</td><td>about 30 µs</td></tr><tr><td>Max</td><td><b>about 1.1 ms</b></td></tr><tr><td>Memory</td><td><b>about 49 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>p99.9</td><td>Elixir 1.2x lower</td></tr><tr><td>Max</td><td>Inko 14x lower</td></tr><tr><td>Memory</td><td>Inko 7.5x less</td></tr></table> |
| 8 | [Memory footprint](docs/memory-footprint.md) | 100k processes are held in memory, each with real state | Peak and steady memory | <table><tr><td>Steady</td><td><b>about 379 MiB</b></td></tr><tr><td>Peak</td><td><b>about 384 MiB</b></td></tr></table> | <table><tr><td>Steady</td><td>about 892 MiB</td></tr><tr><td>Peak</td><td>about 892 MiB</td></tr></table> | Elixir 2.4x less memory |
| 9 | [Startup](docs/startup.md) | A short command-line program is run from start to exit | Wall-clock time | <table><tr><td>Time</td><td>144 ms</td></tr><tr><td>Memory</td><td>67 MiB</td></tr></table> | <table><tr><td>Time</td><td><b>1.4 ms</b></td></tr><tr><td>Memory</td><td><b>4 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Inko 103x faster</td></tr><tr><td>Memory</td><td>Inko 17x less</td></tr></table> |
| 10 | [Fairness](docs/fairness.md) | Small requests are sent while other processes hog the CPU | p99 and p99.9 latency | <table><tr><td>p99</td><td><b>about 9.0 ms</b></td></tr><tr><td>p99.9</td><td><b>about 16 ms</b></td></tr><tr><td>Memory</td><td>about 68 MiB</td></tr></table> | starved: no result within 60 s | Elixir answers; Inko never does with 100 hogs |
| 11 | [Broadcast](docs/broadcast.md) | A 1 KB or 1 MB binary is sent to 10,000 subscribers | Delivery time, memory | <table><tr><th>Size</th><th>Time</th><th>Memory</th></tr><tr><td>1 KB</td><td><b>9.8 ms</b></td><td>215 MiB</td></tr><tr><td>1 MB</td><td><b>10 ms</b></td><td>156 MiB</td></tr></table> | <table><tr><th>Size</th><th>Time</th><th>Memory</th></tr><tr><td>1 KB</td><td>20 ms</td><td><b>84 MiB</b></td></tr><tr><td>1 MB</td><td>20 ms</td><td><b>85 MiB</b></td></tr></table> | <table><tr><th>Size</th><th>Speed</th><th>Memory</th></tr><tr><td>1 KB</td><td>Elixir 2.1x faster</td><td>Inko 2.6x less</td></tr><tr><td>1 MB</td><td>Elixir 2.0x faster</td><td>Inko 1.8x less</td></tr></table> |
| 12 | [Many connections](docs/many-connections.md) | Many WebSocket or TCP clients are held open at once | Max connections, latency, memory | <table><tr><td>Connections</td><td>all of 100,000</td></tr><tr><td>p99</td><td>about 2.3 ms</td></tr><tr><td>Memory</td><td>about 1.74 GiB</td></tr></table> | <table><tr><td>Connections</td><td>all of 100,000</td></tr><tr><td>p99</td><td>about 2.1 ms</td></tr><tr><td>Memory</td><td><b>about 1.54 GiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>p99</td><td>Same</td></tr><tr><td>Memory at 100k</td><td>Inko 1.1x less</td></tr><tr><td>Memory at 1k</td><td>Inko 8x less</td></tr><tr><td>Max connections</td><td>Not found</td></tr></table> |
| 13 | [Building output](docs/building-output.md) | Large responses are assembled from many small strings | Throughput, allocations (as peak memory) | <table><tr><td>Responses/s</td><td><b>about 319</b></td></tr><tr><td>Memory</td><td>about 86 MiB</td></tr></table> | <table><tr><td>Responses/s</td><td>about 286</td></tr><tr><td>Memory</td><td><b>about 4.4 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed</td><td>Elixir 1.1x faster</td></tr><tr><td>Memory</td><td>Inko 19x less</td></tr></table> |
| 14 | [HTTP + JSON](docs/http-json.md) | An HTTP server parses, computes and responds under load | Requests per second, latency | <table><tr><td>Req/s, 256 connections</td><td>about 58k</td></tr><tr><td>p99 at 17k req/s</td><td>1.6 ms</td></tr><tr><td>Memory</td><td>about 133 MiB</td></tr></table> | <table><tr><td>Req/s, 256 connections</td><td><b>about 62k</b></td></tr><tr><td>p99 at 17k req/s</td><td><b>1.2 ms</b></td></tr><tr><td>Memory</td><td><b>about 9 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed, 256 connections</td><td>Inko 1.07x faster</td></tr><tr><td>Speed, 8 connections</td><td>Elixir 1.1x faster</td></tr><tr><td>Memory</td><td>Inko 15x less</td></tr></table> |
| 15 | [Fault recovery](docs/fault-recovery.md) | Failures are injected while requests are being served | Throughput during failures | <table><tr><td>Req/s, 10% failures</td><td><b>about 905k</b></td></tr><tr><td>Req/s, no failures</td><td>about 1.06M</td></tr><tr><td>Memory</td><td>about 78 MiB</td></tr></table> | <table><tr><td>Req/s, 10% failures</td><td>about 332k</td></tr><tr><td>Req/s, no failures</td><td>about 345k</td></tr><tr><td>Memory</td><td><b>about 6.6 MiB</b></td></tr></table> | <table><tr><th>Measure</th><th>Result</th></tr><tr><td>Speed at 10% failures</td><td>Elixir 2.7x faster</td></tr><tr><td>Memory</td><td>Inko 12x less</td></tr></table>An Inko panic would still end the program |

## About the results


| Machine | CPU | Memory | OS |
|---|---|---|---|
| Linux | AMD Ryzen 5 4600H (6 cores, 12 threads) | 30 GiB | openSUSE Tumbleweed, kernel 6.18 |
| macOS | not recorded | not recorded | macOS |


### Tool versions

| Tool | Version |
|---|---|
| Elixir | 1.20.5 |
| Erlang/OTP | 29.1.2 |
| Inko | 0.22.0 |
| hyperfine | 2.0.0 |
| Bandit | 1.16.0 |
| oha | 1.17.0 |
| jq | 1.8.2 |

## Running

```sh
mise install
./run.sh            # everything
./run.sh cpu        # or: startup, ring, spawn, largemsg, pipeline, churn, fairness, scaling, memory, faults, output, http, connections, broadcast
NBODY=1000000 ./run.sh cpu
```

Results are written to a folder per machine, named from its OS, CPU and memory, such as `results/linux-amd-ryzen-5-4600h-31gb/`. Set `RESULTS` to use another folder.

See the [Inko limitations](docs/inko-limitations.md) encountered along the way.
