# Fault recovery benchmark (README row 15)

A small change: one new case, `faults`, following the existing harness.

## Intent

Show how much throughput each language keeps while some requests fail and the
failed worker has to be replaced.

Not a goal: showing that the two have the same fault isolation. They don't. An
Inko panic exits the whole program, and the README will say so.

## Approaches

1. **Each language's own way (picked).** Elixir workers crash and are replaced;
   Inko workers return an `Error` and are replaced. Numbers for both, but a
   crash is compared with an expected error.
2. **Real crashes only.** Most literal, but Inko would have no number.
3. **Restart the whole Inko program** after each panic. Real crashes on both
   sides, but it mostly measures startup and loses all state.

## Design

- A dispatcher keeps 100 workers busy, one request each at a time, until
  1,000,000 requests are done.
- Each worker builds 100 integers of state when it starts. A request is a short
  integer computation using that state.
- Every Nth request fails: N = none, 1000, 100, 10 (0%, 0.1%, 1%, 10%).
- A failed request is counted and not retried. The worker is discarded and a
  new one, with fresh state, takes its place.
- Elixir: the dispatcher uses `spawn_monitor`; the worker calls
  `exit(:injected)`. This skips the error log that `raise` would write for every
  crash, which would otherwise dominate the result.
- Inko: the worker sends back `Result.Error`; the dispatcher drops it and
  creates a new process.
- Each program prints `<sum>-<failures> <requests_per_sec>`. The first field
  must be the same in both languages and every run at a given rate.

## Harness and docs

- `bench/elixir/faults.ex`, `bench/inko/faults.inko`.
- `run.sh faults`, variables `FAULT_WORKERS`, `FAULT_REQUESTS`, `FAULT_EVERY`
  (list of N, 0 = none), `FAULT_RUNS` (5). Writes `results/faults.csv` with
  peak RSS.
- README row 15 and notes; the panic limitation and the measured result in
  `docs/inko-limitations.md`.

Left to the builder: the exact computation and message layout.
