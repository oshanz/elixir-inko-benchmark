# Broadcast Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Benchmark sending one payload to 10,000 subscriber processes in Elixir and Inko (README case 11).

**Architecture:** A self-timed pair of programs driven by a `broadcast` function in `run.sh`. The publisher sends a shared immutable payload to every subscriber and collects one reply each, on its mailbox (Elixir) or through a collector process that wakes it once per round (Inko; a `Channel` receive per reply was about 6 times slower).

**Tech Stack:** Elixir 1.20.5 / OTP 29.1.2, Inko 0.22.0 (source at `/home/oz/panda/inko`), bash.

**Spec:** `docs/superpowers/specs/2026-12-25-broadcast-design.md`

## Global Constraints

- Arguments: `<subscribers> <bytes> <rounds>`. Output: `<check> <ns_per_broadcast>`.
- Defaults: `BCAST_SUBS=10000`, `BCAST_BYTES="1024 1048576"`, `BCAST_ROUNDS=100`, `BCAST_RUNS=5`.
- Payload is `bytes` copies of ASCII `x`: an Elixir binary, an Inko `String` (never a `ByteArray`).
- `check` = sum over all replies of (payload size + last byte) = `subs * rounds * (bytes + 120)`.
- `run.sh` works on bash 3.2. Parenthesize every mixed Inko expression.
- Commit messages carry no AI attribution.

## Review Focus

- Inko copying the payload per subscriber (`to_byte_array`, interpolation): read the last byte with `String.get`; peak RSS at 1 MB should stay far below 10 GB.
- Timing including setup: the clock starts after subscribers are spawned and the payload is built.
- A round starting before the last one finished: collect all `subs` replies before the next send.
- Zero or missing replies looking like success: `run.sh` compares `check` with the formula, not only between languages.
- Elixir subscriber dropping the payload and letting GC hide memory use: it must stay in the loop's state.

---

### Task 1: Programs and harness

**Files:**
- Create: `bench/elixir/broadcast.ex`, `bench/inko/broadcast.inko`
- Modify: `run.sh` (usage comment, size variables, new `broadcast` function, `case` entries including `all`, usage message)

**Interfaces:**
- Produces: `results/broadcast.csv` with header `language,bytes,run,check,ns_per_broadcast,peak_rss_kb`.

- [ ] **Step 1: Add `broadcast()` to `run.sh`**, shaped like `scaling()`: for each language, each of `$BCAST_BYTES`, each run, call `timed` and append a row. Fail with `broadcast: wrong sum` if a row's check differs from `$(( BCAST_SUBS * BCAST_ROUNDS * (bytes + 120) ))`. Add `broadcast) build; broadcast ;;` and put `broadcast` in `all`.
- [ ] **Step 2: Write `bench/elixir/broadcast.ex`** (`Bench.Broadcast.main/0`, ends with `:erlang.halt()`). Subscriber: `defp subscribe(payload)` loop receiving `{:msg, payload, from}`, replying `{:ok, byte_size(payload) + :binary.last(payload)}`, and recursing with the new payload.
- [ ] **Step 3: Write `bench/inko/broadcast.inko`.** `type async Subscriber` with fields `@payload: String` and `@collector: Collector`, and `fn async mut deliver(payload: String)` that stores the payload and sends `size + last byte` to the collector. `Main` receives the running total from a channel once per round. Build the payload with `'x'.repeat(bytes)`.
- [ ] **Step 4: Check a small run**

Run:
```sh
eval "$(mise env -s bash)"; mkdir -p build/elixir
elixirc -o build/elixir bench/elixir/broadcast.ex
inko build --release bench/inko/broadcast.inko
ebin=$(elixir -e 'IO.puts(Application.app_dir(:elixir, "ebin"))')
erl -noshell -pa "$ebin" build/elixir -s Elixir.Bench.Broadcast main -extra 100 1024 3
build/release/broadcast 100 1024 3
```
Expected: both print `343200` followed by a positive integer.

### Task 2: Measure and document

**Files:**
- Create: `docs/broadcast.md`, `results/broadcast.csv`
- Modify: `README.md` (row 11, machine table, implemented-cases sentence, run comment), `CLAUDE.md` (command list, self-timed list), `docs/inko-limitations.md` (performance row; any surprise found)

**Interfaces:**
- Consumes: `./run.sh broadcast` and its CSV.

- [ ] **Step 1: Run `./run.sh broadcast`.** Expected: exit 0 and 20 data rows.
- [ ] **Step 2: Write the docs** from the CSV means, in the style of `docs/large-messages.md`: both sizes, Linux machine, preliminary. Bold the better values in the README row. State causes only if checked.
- [ ] **Step 3: Verify** every number in the docs against the CSV.
- [ ] **Step 4: Commit** all of the above plus the spec and this plan: `git commit -m "Add broadcast benchmark"`.
