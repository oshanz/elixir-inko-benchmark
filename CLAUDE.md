# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Elixir vs. Inko benchmarks: the same programs written in both languages. The README table lists the planned cases; blank rows are not implemented yet. There is no test suite or linter; correctness is checked by both languages producing the same answer.

## Commands

```sh
mise install                       # tool versions are pinned in mise.toml
./run.sh                           # build and run everything
./run.sh cpu                       # or: startup, ring, spawn, largemsg, pipeline, churn, fairness, scaling, memory, faults, output, http, connections, broadcast
NBODY=1000000 ./run.sh cpu         # size/run-count variables are listed at the top of run.sh
```

`run.sh` overwrites the committed files in `results/`, including when sizes are reduced for a quick check. Don't commit those unless a new measurement is intended.

To build and run one benchmark without touching `results/`:

```sh
eval "$(mise env -s bash)"
mkdir -p build/elixir
elixirc -o build/elixir bench/elixir/nbody.ex
inko build --release bench/inko/nbody.inko      # binary: build/release/nbody
ebin=$(elixir -e 'IO.puts(Application.app_dir(:elixir, "ebin"))')
erl -noshell -pa "$ebin" build/elixir -s Elixir.Bench.Nbody main -extra 1000
build/release/nbody 1000
```

## How the harness works

Each case is a pair, `bench/elixir/<name>.ex` and `bench/inko/<name>.inko`. `run.sh` relies on these conventions:

- The Elixir module is `Bench.<Name>`, with only the first letter capitalised. `main/0` reads `:init.get_plain_arguments()` and ends with `:erlang.halt()`, because it runs under plain `erl`, not `elixir`.
- Inko programs take the same positional arguments through `env.arguments`.

There are three ways to measure:

- **hyperfine** (`bench`: startup and the CPU-bound programs): both outputs must be identical, so print only the deterministic answer. Writes `results/<machine>/<name>.{csv,md}`.
- **Self-timed** (one shell function per case: ring, spawn, largemsg, pipeline, churn, fairness, scaling, memory, faults, output, broadcast): the program prints `<check> <metric...>`, space-separated, and times its own work. The function adds peak RSS via `timed` and fails if `<check>` differs between any runs (in `faults`, between runs at the same failure rate). Writes `results/<machine>/<name>.csv` with its own header. `memory` differs: it prints `ready`, idles while `run.sh` reads its RSS with `ps`, then prints only the check.
- **External load** (`http`): the program is a server that runs until killed. `run.sh` drives it with `oha`, converts the report with `jq`, and compares one reply body with spaces removed. Bandit is declared in `bench/http_deps/` and built by `build_http`, only for `http`, `connections` and `all`.
- **Held connections** (`connections`): the program is a WebSocket echo server. One Elixir client, `bench/elixir/connclient.ex`, drives both languages, prints `ready` while `run.sh` reads the server's RSS, then prints the check and latencies. Writes `results/<machine>/connections.csv`.

A new case needs the two sources, its size variables, a function or `bench` call, entries in both the `case` statement (including `all`) and the usage comment and message, a README row and a `docs/<case>.md` page linked from it.

`run.sh` must work on Linux and macOS (bash 3.2, BSD `time`).

## Writing Inko

- Binary operators have no precedence and run left to right: parenthesize every mixed expression. Getting this wrong compiles and gives wrong results.
- 0.22 has no `Float` square root in the standard library; use C's `sqrt` through `import extern 'm'`.
- Record new limitations or surprises in `docs/inko-limitations.md`.

## Reporting results

The README table, the per-case pages in `docs/` and the performance section of `docs/inko-limitations.md` are updated by hand from `results/`. Rows were measured on different machines (Linux and macOS), so say where new numbers came from and don't compare across them. The README's "Tested on" column links every machine folder that has results for that case, separated by `<br>`, with the machine behind the row's figures first.
