# CPU-bound (case 5)

Raw results: [nbody.csv](../results/linux-amd-ryzen-5-4600h-31gb/nbody.csv), [spectralnorm.csv](../results/linux-amd-ryzen-5-4600h-31gb/spectralnorm.csv), [binarytrees.csv](../results/linux-amd-ryzen-5-4600h-31gb/binarytrees.csv), [parsing.csv](../results/linux-amd-ryzen-5-4600h-31gb/parsing.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-24 on Linux 6.18 (AMD Ryzen 5 4600H); binary-trees again on 2026-12-27, on the same machine, with the Elixir production build.

n-body 5,000,000 steps; spectral-norm n = 1,500; binary-trees depth 19; parsing 1,000,000 lines.

## Parsing

Both programs generate the lines `i,item<i>,(i * 7919) mod 10007` in memory, split them and add up the third column. Shown here is the Elixir program with 3 lines. It runs in one process, so the arrows are function calls, not messages.

```mermaid
sequenceDiagram
    participant M as main
    participant G as generate
    participant B as :binary
    participant P as parse

    M->>G: index 2, empty list
    loop i = 2, 1, 0
        G->>G: put line i at the front of the list
    end
    G-->>M: one binary:<br/>0,item0,0<br/>1,item1,7919<br/>2,item2,5831
    M->>B: split on newline
    B-->>M: list of 3 lines
    M->>P: lines, count 0, sum 0
    loop each line
        P->>B: split on comma
        B-->>P: id, name, value
        P->>P: add 1 to count, value to sum
    end
    P-->>M: {3, 13750}
    Note over M: prints "3 13750"
```

Elixir builds the whole list of lines before parsing the first one. The Inko program loops over `text.split('\n')` instead.
