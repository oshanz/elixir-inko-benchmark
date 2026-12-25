# Large messages (case 3)

Raw results: [largemsg.csv](../results/darwin-apple-m1-8gb/largemsg.csv) (macOS, Apple M1).

Measured on macOS, so not directly comparable with the Linux rows. Mean of 5 runs; memory is peak RSS of the whole process.

1,000 x 1,000 nested integers passed back and forth between two processes for 200 hops.

Erlang copies the structure on every send, while Inko moves a `uni` value without copying, so this case mostly shows that difference.
