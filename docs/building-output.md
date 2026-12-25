# Building output (case 13): assembling large responses

Raw results: [output.csv](../results/linux-amd-ryzen-5-4600h-31gb/output.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): one process builds 500 HTML tables of 10,000 rows each (about 580 KB per response) and writes them to `/dev/null`, mean of 5 runs, timed inside the program (no runtime startup). The CPU governor was `schedutil` and the machine was not idle.

| | Elixir | Inko |
|---|---|---|
| Responses per second | **319** (315 to 324) | 286 (277 to 294) |
| Peak memory | about 86 MiB | **about 4.4 MiB** |

Each row is built from separate pieces: tags, numbers converted to strings, and the word `item`.

- **Elixir** builds a nested list of the pieces (iodata) and passes it to `:file.write` without joining it. OTP still copies the small pieces into one buffer before writing: `strace` showed a single `writev` entry holding the whole response (OTP 29.1.2).
- **Inko** pushes each piece into a `StringBuffer`, turns it into one `String` and writes that.

Allocations are not counted, because the two runtimes have no counter in common; peak memory is reported instead. Writing to `/dev/null` leaves disk and network speed out.

Both programs must report the same total byte count and the same hash of the first response. These are computed after the timed section by building the responses again, so they check what was built, not what reached the file.

## Design decisions

The goal is to compare how each language assembles large responses the way a real server in that language would. Disk speed, network speed and concurrency are out of scope.

- **Each language does it its own way**, so the two sides do different amounts of copying.
- **Rejected: joining the iodata** with `IO.iodata_to_binary` in Elixir. The work would match, but it hides the main way Elixir handles this.
- **Rejected: measuring both Elixir variants.** It would show what iodata saves, at the cost of an extra set of results.
- **Rows are not preformatted** with string interpolation: tags, numbers and `item` stay separate pieces.
- **Row ids run on across responses**, so no two responses are alike.
