defmodule Bench.Largemsg do
  def main do
    [rows, cols, hops] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    data = for r <- 1..rows, do: for(c <- 1..cols, do: r * c)
    a = spawn(fn -> bounce() end)
    b = spawn(fn -> bounce() end)
    start = System.monotonic_time(:nanosecond)
    send(a, {:data, data, hops, b, self()})

    receive do
      {:done, sum} ->
        ns = System.monotonic_time(:nanosecond) - start
        IO.puts("#{sum} #{div(hops * 1_000_000_000, ns)}")
    end

    :erlang.halt()
  end

  # Two processes pass the structure back and forth. Each send copies it.
  defp bounce do
    receive do
      {:data, data, 0, _other, done} -> send(done, {:done, data |> Enum.map(&Enum.sum/1) |> Enum.sum()})
      {:data, data, n, other, done} -> send(other, {:data, data, n - 1, self(), done})
    end

    bounce()
  end
end
