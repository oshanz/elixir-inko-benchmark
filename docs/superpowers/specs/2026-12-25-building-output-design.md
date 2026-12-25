# Building output (case 13): design

## Intent

Compare how fast each language assembles large responses from many small strings, written the way a real server in that language would do it.

Not a goal: measuring disk or network speed, or concurrency.

## Approaches

| Approach | Elixir | Inko | Trade-off |
|---|---|---|---|
| **A (picked)** | iodata, written without joining | `StringBuffer`, joined into one `String`, then written | What a real server does in each; the two sides do different amounts of copying |
| B | iodata, then `IO.iodata_to_binary` | as A | Same work on both sides, but hides the main way Elixir handles this |
| C | A and B | as A | Shows what iodata saves, at the cost of an extra set of results |

## Design

- Case name `output`: `bench/elixir/output.ex`, `bench/inko/output.inko`, an `output` function in `run.sh`.
- One process builds and writes the responses one after another to `/dev/null`.
- A response is an HTML table of `RESP_ROWS` (10,000) rows, about 580 KB. Each row is `<tr><td>ID</td><td>itemID</td><td>VALUE</td></tr>` and a newline, with `VALUE = ID * 7919 % 10007`. Tags, numbers and `item` stay separate pieces; rows are not preformatted with interpolation.
- `ID` runs on across responses, so no two responses are alike.
- `RESPONSES` (500) responses per run, `RESP_RUNS` (5) runs.
- Self-timed, including integer-to-string conversion. The program prints `<check> <responses_per_sec>`.
- `<check>` is `<total bytes>-<hash>`. The hash is a rolling hash of the first response's bytes, computed after the timed section.
- `results/output.csv`: `language,run,check,responses_per_sec,peak_rss_kb`.
- Peak RSS stands in for "allocations": the two runtimes have no allocation counter in common. `docs/building-output.md` says so.
- README row 13 and the case lists (README, `run.sh`, `CLAUDE.md`) are updated. New Inko surprises go in `docs/inko-limitations.md`.
