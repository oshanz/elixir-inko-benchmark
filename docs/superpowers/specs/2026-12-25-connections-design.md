# Many connections (case 12): design

## Intent

Compare what it costs a real-time service in each language to hold many mostly idle WebSocket clients: how many connect, memory per connection and echo latency.

Not a goal: finding the absolute maximum, broadcast (case 11), TLS or network performance.

## Approaches

| Approach | Gain | Cost |
|---|---|---|
| **WebSocket (picked)** | What a real service would run: Bandit and Inko's `std.net.http.server` | Measures the libraries as much as the runtimes |
| Raw TCP | Closer to the bare cost of a process and a socket | Less like a deployed service; case 8 already covers bare processes |

| "Max connections" | Gain | Cost |
|---|---|---|
| **Fixed steps (picked)** | Repeatable and comparable | If both pass the top step we only learn "at least" |
| Ramp until failure | A real ceiling | Set by the kernel or client as much as the language; no swap on the Linux machine |

## Design

- `bench/elixir/connections.ex` (Bandit, `WebSock`) and `bench/inko/connections.inko`: take a port and echo text messages. Idle timeouts are raised to 10 minutes. Everything else is left at its default, including Bandit hibernating idle connections after 15 s.
- `bench/elixir/connclient.ex`: the one load client for both, on `:gen_tcp`, one process per connection, at most 20,000 connections per loopback source address. It connects, prints `ready`, idles `CONN_SETTLE` (20) s, then sends `CONN_RATE` (1,000) messages a second for `CONN_SECS` (10) s, spread over the connections. Latency is measured from the time a message was due. It prints `<check> <connected> <p50_ns> <p99_ns> <p999_ns> <failed>`.
- Steps `CONN_STEPS` (1000 10000 100000), `CONN_RUNS` (5) runs each.
- `run.sh connections`: start the server, run the client, read the server's resident memory with `ps` just before the messages start, record peak memory, stop the server. A run where some connections fail is recorded; a wrong echo fails the run.
- `results/connections.csv`: `language,connections,run,check,connected,p50_ms,p99_ms,p999_ms,failed,steady_rss_kb,peak_rss_kb`.
- macOS has one loopback address by default, so steps above about 16,000 need extra setup there.
- Docs: `docs/many-connections.md`, README row 12, `run.sh` usage, `CLAUDE.md`, any new Inko limitation.
