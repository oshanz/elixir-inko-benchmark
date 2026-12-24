defmodule Bench.Churn do
  @batch 1000

  def main do
    [live, iters] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    # Long-lived data that every collection of this process has to deal with.
    held = for i <- 1..live, do: {i, i + 1}
    {sum, lats} = loop(iters, 0, [])
    sorted = lats |> Enum.sort() |> List.to_tuple()
    n = tuple_size(sorted)
    p999 = elem(sorted, min(n - 1, div(n * 999, 1000)))
    max = elem(sorted, n - 1)
    IO.puts("#{sum + length(held)} #{p999} #{max}")
    :erlang.halt()
  end

  defp loop(0, sum, lats), do: {sum, lats}

  defp loop(i, sum, lats) do
    t = System.monotonic_time(:nanosecond)
    s = churn(@batch, [])
    ns = System.monotonic_time(:nanosecond) - t
    loop(i - 1, sum + s, [ns | lats])
  end

  # Allocate a batch of small short-lived tuples, add them up, and drop them.
  defp churn(0, acc), do: sum(acc, 0)
  defp churn(n, acc), do: churn(n - 1, [{n, n * 2} | acc])

  defp sum([], s), do: s
  defp sum([{a, b} | rest], s), do: sum(rest, s + a + b)
end
