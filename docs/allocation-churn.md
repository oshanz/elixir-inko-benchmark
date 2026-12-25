# Allocation churn (case 7)

Raw results: [churn.csv](../results/darwin-apple-m1-8gb/churn.csv) (macOS, Apple M1).

Measured on macOS, so not directly comparable with the Linux rows. Mean of 5 runs; memory is peak RSS of the whole process.

One process holds 1,000,000 live pairs, then runs 200,000 iterations that each allocate 1,000 short-lived pairs, sum them and drop them. Latency is the time of one iteration; p99.9 and max are the mean over 5 runs. Inko's max varied a lot between runs (75 µs to 5.2 ms), so it needs more runs.
