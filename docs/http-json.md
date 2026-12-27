# HTTP + JSON (case 14): a small JSON API under load

Raw results: [http.csv](../results/linux-amd-ryzen-5-4600h-31gb/http.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-27 on Linux 6.18 (Ryzen 5 4600H, 12 threads). Each server takes `POST /orders` with an order of 20 items, parses the JSON, totals the items and replies with a JSON summary. [`oha`](https://github.com/hatoo/oha) 1.17.0 on the same machine sends the requests over keep-alive connections. Each figure is the mean of 5 runs of 10 s. The CPU governor was `schedutil` and other load on the machine was not checked.

- **Elixir:** [Bandit](https://github.com/mtrudel/bandit) 1.16.0 with a plain Plug and the built-in `JSON`.
- **Inko:** `std.net.http.server` and `std.json`.

## Maximum throughput

Requests are sent as fast as the server answers them.

| Connections | Elixir requests/s | Inko requests/s | Elixir p99 | Inko p99 |
|---|---|---|---|---|
| 8 | **41.6k** (38.9k to 42.9k) | 35.1k (34.6k to 36.2k) | **0.42 ms** | 0.54 ms |
| 64 | 59.4k (58.1k to 61.2k) | 59.1k (55.1k to 61.1k) | 4.0 ms | **3.2 ms** |
| 256 | 63.5k (61.6k to 64.7k) | 62.8k (61.9k to 64.3k) | 10.8 ms | **7.7 ms** |

Elixir is about 1.18 times faster at 8 connections. At 64 and 256 the two are about the same and the runs overlap.

## Latency at 17,000 requests/s

Both servers get the same rate, about half of the lowest maximum above. A request is timed from when it was due, so a late reply also counts against the ones queued behind it.

| Connections | Elixir p50 / p99 / p99.9 | Inko p50 / p99 / p99.9 |
|---|---|---|
| 8 | **0.53** / **1.4** / **2.4** ms | 0.60 / 3.2 / 4.1 ms |
| 64 | **0.48** / 1.6 / 3.9 ms | 0.51 / **1.1** / **2.4** ms |
| 256 | **0.48** / 1.5 / 4.0 ms | 0.49 / **1.0** / **1.4** ms |

The tail figures are noisy: single runs gave a p99 of up to 9.9 ms for Inko at 8 connections and 2.9 ms for Elixir at 64, both far above their other runs.

## Memory and failures

Peak resident memory of the server at maximum throughput was about 97 to 143 MiB for Elixir and **4 to 9 MiB** for Inko, growing with the number of connections.

No request failed in any run. Inko did not starve here, unlike in [fairness](fairness.md).

## Reading the numbers

- **The load generator shares the CPU.** In a 10 s run at 64 connections during the 2026-12-25 measurement, `oha` used about 23 to 25 CPU-seconds and the server 79 to 90, out of 120. These rates are for this pair on one machine, not the most either server could do on its own. CPU time per request was not measured properly.
- **The servers do not do identical work.** Each has its own default response headers, and Inko's JSON puts a space after each `:` and `,`, which adds 7 bytes to a reply. The harness compares the two bodies with spaces removed.
- **Very large numbers differ.** An order whose total overflows 64 bits gets a wrong total from the Inko server and a correct one from Elixir. The benchmark's order is far below that.

## Design decisions

The goal is to compare servers people would actually use. Network and database performance, TLS and Elixir web frameworks are out of scope.

- **Bandit on the Elixir side**, as Phoenix's default server, though it brings a package dependency and a Mix step.
- **Rejected: `:inets` httpd.** It ships with Erlang but is rarely used for APIs, and would likely undersell Elixir.
- **Rejected: a hand-written server on `:gen_tcp`.** No dependencies, but it would do much less per request than Inko's server.
- **Only integers in the JSON**, so number formatting can't differ.
- **The fixed rate is below what the slower server sustains.** The default `HTTP_RATE` was chosen as about half the lowest mean maximum, so pick it again on a much slower or faster machine.
- **Starvation and failed requests are recorded**, not worked around and not treated as a failed run.
