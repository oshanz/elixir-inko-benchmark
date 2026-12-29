# Ring (case 2)

Raw results: [ring.csv](../results/linux-amd-ryzen-5-4600h-31gb/ring.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-24 on Linux 6.18 (AMD Ryzen 5 4600H).

1,000 processes and 5,000,000 hops.

## Message flow

Both programs do the same thing, shown here with 3 nodes and 4 hops. Spawning
and linking the ring happen before the timer starts.

```mermaid
sequenceDiagram
    participant M as main
    participant N0 as node 0
    participant N1 as node 1
    participant N2 as node 2

    M->>N0: link to node 1
    Note over M: timer starts
    M->>N0: token, 4 hops left
    N0->>N1: token, 3 left
    N1->>N2: token, 2 left
    N2->>N0: token, 1 left
    N0->>N1: token, 0 left
    N1-->>M: done, node 1
    Note over M: timer stops
```

The link message is `{:close_ring, node}` in Elixir and `link` in Inko. The
reply is a `{:done, id}` message in Elixir and a promise in Inko.
