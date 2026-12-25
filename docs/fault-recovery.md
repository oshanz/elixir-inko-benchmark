# Fault recovery (case 15): results by failure rate

Raw results: [faults.csv](../results/linux-amd-ryzen-5-4600h-31gb/faults.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H): 100 workers, 1,000,000 requests, mean of 5 runs, timed inside the program (no runtime startup). Memory in the README row is peak RSS at 10% failures.

| Requests that fail | Elixir req/s | Elixir compared with none | Inko req/s | Inko compared with none |
|---|---|---|---|---|
| none | **1.06M** | 100% | 345k | 100% |
| 0.1% | **1.11M** | 104% | 335k | 97% |
| 1% | **1.10M** | 104% | 338k | 98% |
| 10% | **905k** | 85% | 332k | 96% |

The two sides do not recover from the same thing. An Elixir worker crashes (`exit`) and its monitor reports it; an Inko worker returns an `Error`, an expected failure, because an Inko panic exits the whole program. In both, the failed request is not retried and the worker is replaced by a new one that rebuilds its 100 integers of state. Elixir values above 100% are run-to-run variation.

The Elixir workers use `exit`, which writes no log. `raise` would log an error for every crash, and real crashes usually do, so expect lower Elixir figures with logging on; this was not measured.
