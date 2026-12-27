# Large messages (case 3)

Raw results: [largemsg.csv](../results/linux-amd-ryzen-5-4600h-31gb/largemsg.csv) (Linux, Ryzen 5 4600H).

Mean of 5 runs; memory is peak RSS of the whole process.

1,000 x 1,000 nested integers passed back and forth between two processes for 200 hops.

Erlang copies the structure on every send, while Inko moves a `uni` value without copying, so this case mostly shows that difference.

The 200 hops take only about 5 ms in Inko, so its throughput varies between runs (29k to 45k msg/s here).
