# CLAUDE.md

Elixir vs. Inko benchmarks: the same programs written in both languages. There is no test suite or linter; correctness is checked by both languages producing the same answer.

## Commands

```sh
mise install                       # tool versions are pinned in mise.toml
./run.sh                           # everything
./run.sh cpu                       # one case; names and size variables are at the top of run.sh
RESULTS=build/quick NBODY=1000000 ./run.sh cpu   # quick check
```

`run.sh` overwrites the committed files in `results/`, even with reduced sizes. Set `RESULTS` unless a new measurement is intended.

One program by hand (`run.sh` can only run whole cases):

```sh
eval "$(mise env -s bash)"
inko build --release bench/inko/nbody.inko && build/release/nbody 1000
(cd bench/http_deps && MIX_ENV=prod MIX_BUILD_ROOT="$PWD/../../build/mix/_build" mix compile)
erl -noshell -pa "$(elixir -e 'IO.puts(Application.app_dir(:elixir, "ebin"))')" \
  build/mix/_build/prod/lib/http_deps/{ebin,consolidated} -s Elixir.Bench.Nbody main -extra 1000
```

The Mix step needs dependencies already fetched by one `./run.sh` run. Linux also needs GNU `/usr/bin/time`; `http` and `connections` use `curl`.

`run.sh` builds every program before running any case, so one broken source blocks all of them.

## Harness

Check the "Design decisions" section of `docs/<case>.md` before changing a case; it records why some are built as they are.

Each case is a pair, `bench/elixir/<name>.ex` and `bench/inko/<name>.inko`, taking the same positional arguments. The Elixir module is `Bench.<Name>` (only the first letter capitalised); it runs under plain `erl`, so `main/0` reads `:init.get_plain_arguments()` and ends with `:erlang.halt()`.

What a program must print depends on how `run.sh` measures it:

- **hyperfine** (startup, CPU-bound): only the deterministic answer, identical in both languages.
- **Self-timed**: `<check> <metric...>`, space-separated; `<check>` must match across runs (in `faults`, across runs at the same failure rate). `memory` instead prints `ready`, idles while its RSS is read, then prints the check.
- **`http`, `connections`**: servers driven by an external load generator or by `bench/elixir/connclient.ex`.

All of `bench/elixir/` is compiled by the Mix project in `bench/http_deps` (`MIX_ENV=prod`, consolidated protocols, Bandit). Don't measure plain `elixirc` output.

A new case needs both sources, size variables, a function or `bench` call in `run.sh`, entries in its `case` statement (including `all`), usage comment and usage message, a README row and a linked `docs/<case>.md`.

`run.sh` must work on Linux and macOS (bash 3.2, BSD `time`).

## Writing Inko

- Binary operators have no precedence and run left to right: parenthesize every mixed expression. Getting this wrong compiles and gives wrong results.
- 0.22 has no `Float` square root in the standard library; use C's `sqrt` through `import extern 'm'`.
- Record new limitations or surprises in `docs/inko-limitations.md`.

## Reporting results

The README table, the pages in `docs/` and the performance section of `docs/inko-limitations.md` are updated by hand from `results/`. Every README row is from the Linux machine named in its intro. Each `docs/` page states the date and machine of its measurements. Some pages also keep macOS results; don't compare across machines.
