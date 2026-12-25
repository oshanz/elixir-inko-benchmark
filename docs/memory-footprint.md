# Memory footprint (case 8): why Inko is higher

Raw results: [memory.csv](../results/linux-amd-ryzen-5-4600h-31gb/memory.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H) with Inko 0.22.0 and 100,000 idle processes holding no state. The breakdown is from one run of `build/release/memory 100000 0`, reading `/proc/<pid>/smaps` after it printed `ready`.

| Memory | Resident |
|---|---|
| About 100k stack areas, one page touched in each | 400,004 KiB |
| About 100k private pages, one per process | 399,956 KiB |
| One other large block | 28,420 KiB |
| Everything else | about 4,800 KiB |
| Total | 833,180 KiB |

- Each live process writes to at least two 4 KiB pages of its own, so it costs 8 KiB before holding any data.
- The runtime gives each process a 1 MiB stack area: a private page for process data, a guard page, then the stack (`rt/src/stack.rs`). The 1 MiB is reserved address space; only written pages take memory.
- An Erlang process has no separate native stack. Its stack and data share one small block that grows as needed. With no state, the whole Elixir program peaked at about 360 MiB, roughly 3.7 KiB per process.
- The 100 integers in the benchmark add about 800 bytes per process in Inko, the raw size of the data. In Elixir they add almost nothing, probably because they fit in the space a new process already has (not checked).

## How the row was measured

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): 100,000 processes, each holding 100 integers, mean of 5 runs. Steady memory is the resident size read with `ps` while every process is idle; peak is the peak RSS of the whole run.

The state is an Elixir tuple and an Inko array, with default runtime settings (no hibernation or heap tuning). With no integers, peak memory was about 360 MiB in Elixir and 814 MiB in Inko; with 1,000 it was about 1.1 GiB and 1.5 GiB. These were single runs by hand and are not in `results/`.
