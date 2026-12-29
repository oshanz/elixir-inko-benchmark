# Large messages (case 3)

Raw results: [largemsg.csv](../results/linux-amd-ryzen-5-4600h-31gb/largemsg.csv) (Linux, Ryzen 5 4600H).

Mean of 5 runs; memory is peak RSS of the whole process.

1,000 x 1,000 nested integers passed back and forth between two processes for 200 hops.

Both programs do the same thing, shown here with 4 hops. Building the matrix and
spawning the two processes happen before the timer starts.

```mermaid
sequenceDiagram
    participant M as main
    participant A as first relay
    participant B as second relay

    Note over M: timer starts
    M->>A: matrix, 4 hops left
    A->>B: matrix, 3 left
    B->>A: matrix, 2 left
    A->>B: matrix, 1 left
    B->>A: matrix, 0 left
    Note over A: sums every element
    A-->>M: done, total
    Note over M: timer stops
```

The reply is a `{:done, total}` message in Elixir and a promise in Inko. The
final sum is inside the timed section.

Erlang copies the structure on every send, while Inko moves a `uni` value without copying, so this case mostly shows that difference.

The 200 hops take only about 5 ms in Inko, so its throughput varies between runs (29k to 45k msg/s here).
