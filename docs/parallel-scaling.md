# Parallel scaling (case 6): speedup by core count

Raw results: [scaling.csv](../results/linux-amd-ryzen-5-4600h-31gb/scaling.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): 64 processes of 40,000,000 integer steps each, mean of 5 runs, timed inside the program (no runtime startup). Memory is on 8 threads.

| Cores | Elixir time | Elixir speedup | Elixir per core | Inko time | Inko speedup | Inko per core |
|---|---|---|---|---|---|---|
| 1 | 7.91 s | 1.00x | 100% | **1.99 s** | 1.00x | 100% |
| 2 | 4.00 s | **1.98x** | **99%** | **1.02 s** | 1.95x | 98% |
| 4 | 1.97 s | **4.02x** | **100%** | **0.52 s** | 3.79x | 95% |
| 8 | 1.31 s | **6.04x** | **75%** | **0.39 s** | 5.10x | 64% |

Speedup is the time on 1 core divided by the time on N cores; per core is that divided by N.

Cores are limited by scheduler threads (`erl +S N:N`, `INKO_PROCESS_THREADS=N`), not by pinning CPUs. The machine has 6 cores and 12 threads, so 8 threads cannot each have their own core, and part of the drop at 8 is the hardware. Clock boost with fewer busy cores may also lower the per-core figures.
