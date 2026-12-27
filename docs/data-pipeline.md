# Data pipeline (case 4)

Raw results: [pipeline.csv](../results/linux-amd-ryzen-5-4600h-31gb/pipeline.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-27 on Linux 6.18. Mean of 5 runs; memory is peak RSS of the whole process.

5,000,000 records through three processes.

One record is one message per stage, and the generator doesn't wait for the later stages, so the mailboxes fill up; that is where the memory goes.

One of the five Inko runs reached only 399k records/s, against 734k to 747k for the other four, which pulls its mean down from about 740k. A repeat of all five runs stayed between 730k and 759k.

An earlier macOS run (Apple M1, built without protocol consolidation) is in [pipeline.csv](../results/darwin-apple-m1-8gb/pipeline.csv): about 4.98M records/s and 492 MiB for Elixir, 0.48M records/s and 162 MiB for Inko. It is from another machine, so don't compare it with the numbers above.
