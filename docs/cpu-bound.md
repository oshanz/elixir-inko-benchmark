# CPU-bound (case 5)

Raw results: [nbody.csv](../results/linux-amd-ryzen-5-4600h-31gb/nbody.csv), [spectralnorm.csv](../results/linux-amd-ryzen-5-4600h-31gb/spectralnorm.csv), [binarytrees.csv](../results/linux-amd-ryzen-5-4600h-31gb/binarytrees.csv), [parsing.csv](../results/linux-amd-ryzen-5-4600h-31gb/parsing.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-24 on Linux 6.18 (AMD Ryzen 5 4600H); binary-trees again on 2026-12-27, on the same machine, with the Elixir production build.

n-body 5,000,000 steps; spectral-norm n = 1,500; binary-trees depth 19; parsing 1,000,000 lines.
