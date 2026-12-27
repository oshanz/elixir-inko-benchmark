# HTTP + JSON (case 14): a small JSON API under load

Raw results: [http.csv](../results/linux-amd-ryzen-5-4600h-31gb/http.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H, 12 threads). Each server takes `POST /orders` with an order of 20 items, parses the JSON, totals the items and replies with a JSON summary. [`oha`](https://github.com/hatoo/oha) 1.17.0 on the same machine sends the requests over keep-alive connections. Each figure is the mean of 5 runs of 10 s. The CPU governor was `schedutil` and the machine was not idle.

- **Elixir:** [Bandit](https://github.com/mtrudel/bandit) 1.16.0 with a plain Plug and the built-in `JSON`.
- **Inko:** `std.net.http.server` and `std.json`.

## Maximum throughput

Requests are sent as fast as the server answers them.

| Connections | Elixir requests/s | Inko requests/s | Elixir p99 | Inko p99 |
|---|---|---|---|---|
| 8 | **39.8k** (38.9k to 40.4k) | 35.7k (34.1k to 37.0k) | **0.43 ms** | 0.51 ms |
| 64 | 54.9k (50.0k to 57.8k) | **58.7k** (51.3k to 63.4k) | 4.4 ms | **3.3 ms** |
| 256 | 57.9k (57.5k to 58.2k) | **61.8k** (60.3k to 63.9k) | 11.3 ms | **8.0 ms** |

Neither leads by more than about 10%, and at 64 connections the runs overlap.

## Latency at 17,000 requests/s

Both servers get the same rate, about half of the lowest maximum above. A request is timed from when it was due, so a late reply also counts against the ones queued behind it.

| Connections | Elixir p50 / p99 / p99.9 | Inko p50 / p99 / p99.9 |
|---|---|---|
| 8 | 0.56 / **1.5** / **2.5** ms | 0.59 / 3.1 / 6.9 ms |
| 64 | 0.55 / 2.9 / 6.1 ms | **0.51** / **1.2** / **1.8** ms |
| 256 | 0.53 / 1.6 / 3.9 ms | **0.49** / **1.2** / **1.9** ms |

The tail figures are noisy: single runs gave a p99 of up to 7.8 ms for Elixir at 64 connections and 9.3 ms for Inko at 8, both far above their other runs.

## Memory and failures

Peak resident memory of the server at maximum throughput was about 97 to 133 MiB for Elixir and **4 to 9 MiB** for Inko, growing with the number of connections.

No request failed in any run. Inko did not starve here, unlike in [fairness](fairness.md).

## Reading the numbers

- **The load generator shares the CPU.** In a 10 s run at 64 connections, `oha` used about 23 to 25 CPU-seconds and the server 79 to 90, out of 120. These rates are for this pair on one machine, not the most either server could do on its own. CPU time per request was not measured properly.
- **The servers do not do identical work.** Each has its own default response headers, and Inko's JSON puts a space after each `:` and `,`, which adds 7 bytes to a reply. The harness compares the two bodies with spaces removed.
- **The figures above were measured without protocol consolidation**, which `run.sh` now does, as a Mix release does, so Elixir is likely undersold here. In a separate short check on the same busy machine (3 pairs of 6 s runs at each connection count), consolidating raised Elixir's maximum throughput by about 6 to 9%. That is about as large as Inko's lead at 64 and 256 connections. The figures above have not been re-measured.
- **Very large numbers differ.** An order whose total overflows 64 bits gets a wrong total from the Inko server and a correct one from Elixir. The benchmark's order is far below that.

## Design decisions

The goal is to compare servers people would actually use. Network and database performance, TLS and Elixir web frameworks are out of scope.

- **Bandit on the Elixir side**, as Phoenix's default server, though it brings a package dependency and a Mix step.
- **Rejected: `:inets` httpd.** It ships with Erlang but is rarely used for APIs, and would likely undersell Elixir.
- **Rejected: a hand-written server on `:gen_tcp`.** No dependencies, but it would do much less per request than Inko's server.
- **Only integers in the JSON**, so number formatting can't differ.
- **The fixed rate is below what the slower server sustains.** The default `HTTP_RATE` was chosen as about half the lowest mean maximum, so pick it again on a much slower or faster machine.
- **Starvation and failed requests are recorded**, not worked around and not treated as a failed run.
