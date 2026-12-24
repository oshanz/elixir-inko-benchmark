defmodule Bench.Pipeline do
  def main do
    [count] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    aggregator = spawn(fn -> aggregate(count, 0, parent) end)
    transformer = spawn(fn -> transform(aggregator) end)
    start = System.monotonic_time(:nanosecond)
    spawn(fn -> generate(count, transformer) end)

    receive do
      {:done, sum} ->
        ns = System.monotonic_time(:nanosecond) - start
        IO.puts("#{sum} #{div(count * 1_000_000_000, ns)}")
    end

    :erlang.halt()
  end

  defp generate(0, _next), do: :ok

  defp generate(i, next) do
    send(next, {:record, i})
    generate(i - 1, next)
  end

  defp transform(next) do
    receive do
      {:record, i} -> send(next, {:record, rem(i * 31 + 7, 1009)})
    end

    transform(next)
  end

  defp aggregate(0, sum, parent), do: send(parent, {:done, sum})

  defp aggregate(left, sum, parent) do
    receive do
      {:record, v} -> aggregate(left - 1, sum + v, parent)
    end
  end
end
