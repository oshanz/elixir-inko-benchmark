# Inko limitations found

Found while writing the benchmarks with Inko 0.22.0 (from 2026-12-24).

## Language and standard library

| Limitation | Effect | Workaround |
|---|---|---|
| No operator precedence: binary operators run strictly left to right | `a * b + c * d` means `((a * b) + c) * d`. It compiles and gives wrong results: `nbody` got NaN energy and printed 0 | Parenthesize every mixed expression |
| No square root found for `Float` ([inko#1041](https://codeberg.org/inko-lang/inko/issues/1041)) | `nbody` and `spectralnorm` could not be written with the standard library alone. Based on the `Float` API docs and a compile error, not a full search of the library | Call C's `sqrt` with `import extern 'm'` |
| Busy processes can starve the shared run queue: a preempted process goes back on its thread's own queue, which is served before the shared one | In `fairness`, 11 hogs on 12 threads work and 12 or more starve a sleeping `Main`. With 48 hogs spawned by `Main`, 11 or 12 ever started; spawned by another process, 45 or 46 did. Explanation from reading the 0.22.0 runtime (`rt/src/scheduler/process.rs`) | None used; the case reports `starved` |
| `sleep` of 1 ms woke about 10 ms late on idle Linux | A 1 ms request schedule went out in bursts | None; latency is measured from the due time |
| Each live process keeps its own stack memory | In `memory`, 100,000 idle processes with no state used about 814 MiB, roughly 8 KiB each. `/proc/<pid>/smaps` showed one 4 KiB private page and one 4 KiB stack page per process. From the 0.22.0 source: each process gets a 1 MiB mapping with a guard page (`rt/src/stack.rs`), and only touched pages count. The source also notes that many processes may need a higher memory map limit; this machine's `vm.max_map_count` is 1048576, and lower limits were not tested | None |
| A panic in any process exits the whole program (`rt/src/runtime/process.rs` in 0.22.0) | One process can't crash and be replaced, so `faults` can only recover from errors returned as values | Return a `Result` for failures that are expected |
| `Option[Node]` is not sendable as written, where `Node` is a process type | The compiler rejects storing it in a process field, even `Option.None` | Wrap it: `recover Option.Some(node)` |

## Smaller surprises

These cost a compile cycle each but are not limitations.

- `std.json` writes a space after each `:` and `,` even in its compact form (`Generator.new(0)`), although its doc comments show none. There is no option to turn this off. Reported as [inko#1042](https://codeberg.org/inko-lang/inko/issues/1042); closed as fixed on 2026-12-28, milestone 0.23.0.
- `Array.get` and `get_mut` return a `Result`, while `Int.parse` returns an `Option`.
- `Option` has no `or_panic`; we used `get`.
- `or_panic` takes no message; `or_panic_with` does.
- `for b in text.to_byte_array.iter` compiles but panics at runtime (the temporary array is dropped while the iterator borrows it). Store the array in a variable first.
- `Result[Int, String]` can't be sent to another process as written; `uni Result[Int, String]` with `recover` can.
- A `Channel` can only be given to another process as `recover chan.clone`.
- `Channel.receive` is a round trip to the channel's own process. Collecting 10,000 replies one `receive` at a time made `broadcast` about 6 times slower than counting them in a collector process when receiving in `Main`, and about 3 times slower from an ordinary process.
- Each process keeps at least two pages of its stack mapping in memory, so memory per process follows the page size. With macOS's 16 KB pages that is 32 KB: `broadcast` with 10,000 subscribers peaked at about 325 MiB, against 85 MiB on Linux. Details in [Broadcast](broadcast.md).
- `next` is a keyword, so it can't name a field or argument.
- `Float.round` requires a number of decimals.

## Performance

Means of repeated runs, with sizes and machine details on the per-case pages linked from the [README](../README.md). The causes have not been profiled, so these are observations rather than confirmed limitations of Inko. Our code may be part of the reason.

| Case | Inko compared with Elixir |
|---|---|
| spawn cost, spawns per second | 1.04 to 1.10 times lower (peak memory was 6.8 times lower) |
| Ring, messages per second | about 5.5 times lower |
| Data pipeline, records per second | about 3.5 times lower (peak memory was 2.6 times lower) |
| binary-trees, run time | 2.7 times slower |
| parsing, run time | 1.4 times slower |
| building output, responses per second | about 1.1 times lower (peak memory was 19 times lower) |
| HTTP + JSON, requests per second | 1.18 times lower on 8 connections, about the same on 64 and 256 |
| many connections, memory and p99 latency | about the same p99 and memory at 100,000 connections (5.5 times less memory at 1,000) |
| broadcast, 10,000 subscribers | about 1.5 times slower on Linux and 2 times on macOS (on Linux, peak memory was 1.7 to 2.4 times lower; on macOS it was about 2 times higher) |
| fairness, 100 hogs | no result within 60 s |
| memory footprint, 100,000 live processes | 2.4 times more memory |
| fault recovery, requests per second | 2.7 times lower at 10% failures, 3.1 times lower with none |
| parallel scaling, speedup on 8 threads | 5.1x against 6.0x (run time was still 3.4 times lower) |

Inko was faster on startup, large messages, n-body, spectral-norm, parallel scaling and allocation churn (p99.9 and max latency). It used less peak memory in every other case that finished, except memory footprint and broadcast on macOS.
