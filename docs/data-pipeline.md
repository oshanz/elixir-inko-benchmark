# Data pipeline (case 4)

Raw results: [pipeline.csv](../results/linux-amd-ryzen-5-4600h-31gb/pipeline.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-27 on Linux 6.18. Mean of 5 runs; memory is peak RSS of the whole process.

5,000,000 records through three processes.

## Message flow

Both programs have the same shape. `main` starts the processes and times the run.

```mermaid
flowchart TD
    G["generate<br/>sends record IDs from the count down to 1"]
    T["transform<br/>value = (id * 31 + 7) mod 1009"]
    A["aggregate<br/>adds each value to the sum"]
    M["main<br/>prints the sum and records per second"]

    G -- record ID --> T
    T -- value --> A
    A -- "sum, after the last record" --> M
```

For example, record 100 becomes 3107 mod 1009 = 80.

In Elixir, `aggregate` counts the records and sends `{:done, sum}` after the
last one. In Inko, a `finish` message follows the records through the stages and
the sum is returned through a promise.

## Results

One record is one message per stage, and the generator doesn't wait for the later stages, so the mailboxes fill up; that is where the memory goes.

One of the five Inko runs reached only 399k records/s, against 734k to 747k for the other four, which pulls its mean down from about 740k. A repeat of all five runs stayed between 730k and 759k.

An earlier macOS run (Apple M1, built without protocol consolidation) is in [pipeline.csv](../results/darwin-apple-m1-8gb/pipeline.csv): about 4.98M records/s and 492 MiB for Elixir, 0.48M records/s and 162 MiB for Inko. It is from another machine, so don't compare it with the numbers above.
