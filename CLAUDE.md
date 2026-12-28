# CLAUDE.md

Elixir vs. Inko benchmarks. No tests or linter: correctness is both languages producing the same answer.

## Commands

```sh
mise install                       # tool versions are pinned in mise.toml
./run.sh                           # everything
RESULTS=build/quick NBODY=1000000 ./run.sh cpu   # one case, quick check
```

`run.sh` overwrites the committed files in `results/`, even with reduced sizes. Set `RESULTS` unless a new measurement is intended.

One program by hand (`run.sh` only runs whole cases):

```sh
eval "$(mise env -s bash)"
inko build --release bench/inko/nbody.inko && build/release/nbody 1000
(cd bench/http_deps && MIX_ENV=prod MIX_BUILD_ROOT="$PWD/../../build/mix/_build" mix compile)  # deps fetched by an earlier ./run.sh
erl -noshell -pa "$(elixir -e 'IO.puts(Application.app_dir(:elixir, "ebin"))')" \
  build/mix/_build/prod/lib/http_deps/{ebin,consolidated} -s Elixir.Bench.Nbody main -extra 1000
```

## Harness

- Check "Design decisions" in `docs/<case>.md` before changing a case.
- Each case is `bench/elixir/<name>.ex` plus `bench/inko/<name>.inko` with the same positional arguments. The Elixir module is `Bench.<Name>` (only the first letter capitalised) and runs under plain `erl`: `main/0` reads `:init.get_plain_arguments()` and ends with `:erlang.halt()`.
- `bench/elixir/` is compiled by the Mix project in `bench/http_deps` (prod, consolidated protocols). Don't measure plain `elixirc` output.
- `run.sh` builds every program first, so one broken source blocks all cases. It must work on Linux (GNU `/usr/bin/time`) and macOS (bash 3.2, BSD `time`).
- A new case needs both sources, size variables, a function or `bench` call in `run.sh`, its `case` entries (including `all`), usage comment and message, a README row and a linked `docs/<case>.md`.

What a program prints depends on how `run.sh` measures it:

- **hyperfine** (startup, CPU-bound): only the deterministic answer.
- **Self-timed**: `<check> <metric...>`, space-separated; `<check>` must match across runs (in `faults`, across runs at the same failure rate). `memory` instead prints `ready`, idles while its RSS is read, then prints the check.
- **`http`, `connections`**: servers driven by an external load generator or `bench/elixir/connclient.ex`.

## Writing Inko

- Binary operators have no precedence and run left to right: parenthesize every mixed expression, or results are silently wrong.
- Check `docs/inko-limitations.md` first, and record new limitations or surprises there.

## Reporting results

README table, `docs/` pages and the performance section of `docs/inko-limitations.md` are updated by hand from `results/`. Every README row is from the Linux machine named in its intro. Each `docs/` page states its date and machine; some also keep macOS results. Don't compare across machines.
