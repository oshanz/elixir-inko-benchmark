# HTTP + JSON (case 14): design

## Intent

Compare requests per second and latency for a small JSON API served over HTTP, written the way a real service in each language would be.

Not a goal: network or database performance, TLS, or comparing Elixir web frameworks.

## Approaches

Which Elixir server to compare with Inko's `std.net.http.server`:

| Approach | Gain | Cost |
|---|---|---|
| **Bandit (picked)** | Phoenix's default server, so it reflects real Elixir use | First package dependency and a Mix step |
| `:inets` httpd | Ships with Erlang | Rarely used for APIs; would likely undersell Elixir |
| Hand-written on `:gen_tcp` | No dependencies | Does much less per request than Inko's server |

Bandit was picked because the comparison should be between servers people would actually use.

## Design

### Servers

- `bench/elixir/http.ex` (`Bench.Http`): a Plug served by Bandit, using the built-in `JSON`. No router or other middleware, no request logging.
- `bench/inko/http.inko`: `std.net.http.server` and `std.json`, no logger.
- Each takes a port, listens on 127.0.0.1 with keep-alive, and runs until killed. Each uses all cores (the runtime defaults).

### Request and response

- `POST /orders` with `{"id": 1, "items": [{"sku": "A1", "quantity": 2, "price": 350}, ...]}`, 20 items. Integers only, so number formatting can't differ.
- Response: `{"id": 1, "items": 20, "quantity": Q, "total": T}`, status 200.
- Both servers parse and compute on every request. The load generator sends the same body every time.

### Load

- `oha`, pinned in `mise.toml`, on the same machine, so it shares the CPU with the server.
- Two measurements at each connection count in `HTTP_CONNS` (8, 64, 256):
  - **Throughput:** flat out for `HTTP_SECS` (10) seconds.
  - **Latency:** p50, p99 and p99.9 at a fixed `HTTP_RATE`, the same for both languages and below what the slower one sustains, with latency correction on.
- `HTTP_RUNS` (5) runs. A short unrecorded warm-up before each.
- Inko may starve connections once more are busy than it has threads (see the fairness case). This is measured and reported, not worked around. A server that stops answering, or requests that fail or time out, are recorded rather than failing the run.

### Harness

- An `http` function in `run.sh`: start the server, wait until it answers, check one response body is byte-identical between the two languages, run `oha`, record peak memory, stop the server.
- `results/http.csv`: `language,connections,run,mode,requests_per_sec,p50_ms,p99_ms,p999_ms,failed,peak_rss_kb`.
- Bandit is declared in a small Mix project with a committed lock file. It is fetched and built only for `http` and `all`; the other cases keep building without it.
- `run.sh` stays compatible with bash 3.2 and macOS.

### Docs

`docs/http-json.md`, README row 14 and case lists, `run.sh` usage, `CLAUDE.md`, and any new Inko limitations.

## Left to the builder

Where the Mix project sits, the Bandit version, the default `HTTP_RATE` (from a trial run), and how the response keys are ordered so the bodies match.
