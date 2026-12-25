# Data pipeline (case 4)

Raw results: [pipeline.csv](../results/darwin-apple-m1-8gb/pipeline.csv) (macOS, Apple M1).

Measured on macOS, so not directly comparable with the Linux rows. Mean of 5 runs; memory is peak RSS of the whole process.

5,000,000 records through three processes.

One record is one message per stage, and the generator doesn't wait for the later stages, so the mailboxes fill up; that is where the memory goes.
