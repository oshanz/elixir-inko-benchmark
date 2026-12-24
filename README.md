| # | Case | What to do | Measure |
|---|---|---|---|
| 1 | Spawn cost | Start 100k to 1M processes that each reply once | Spawn time, memory per process |
| 2 | Ring | Pass a token around 1,000 processes millions of times | Messages per second |
| 3 | Large messages | Send big nested structures between processes | Throughput, peak memory |
| 4 | Data pipeline | Generate, transform and aggregate records in separate processes | Records per second, memory |
| 5 | CPU-bound | n-body, spectral-norm, binary-trees, parsing | Run time |
| 6 | Parallel scaling | Run CPU work on 1, 2, 4 and 8 cores | Speedup per core |
| 7 | Allocation churn | Allocate and drop many objects under load | p99.9 and max latency |
| 8 | Memory footprint | Hold 100k processes with real state | Peak and steady memory |
| 9 | Startup | Run a short command-line program | Wall-clock time |
| 10 | Fairness | Send small requests while other processes hog the CPU | p99 and p99.9 latency |
| 11 | Broadcast | Send a 1 MB binary to 10,000 subscribers | Delivery time, memory |
| 12 | Many connections | Hold many WebSocket or TCP clients | Max connections, latency, memory |
| 13 | Building output | Assemble large responses from many small strings | Throughput, allocations |
| 14 | HTTP + JSON | Parse, compute and respond under load | Requests per second, latency |
| 15 | Fault recovery | Inject failures under load | Throughput during failures |
