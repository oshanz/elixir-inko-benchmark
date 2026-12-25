defmodule Bench.Scaling do
  def main do
    [tasks, iterations] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    start = System.monotonic_time(:nanosecond)

    for id <- 1..tasks, do: spawn(fn -> send(parent, {:result, run(id, iterations)}) end)

    sum = collect(tasks, 0)
    IO.puts("#{sum} #{System.monotonic_time(:nanosecond) - start}")
    :erlang.halt()
  end

  # Pure integer work: no allocation or messaging until the reply. x stays
  # within 32 bits.
  defp run(x, 0), do: x
  defp run(x, i), do: run(rem(x * 31 + 7, 4_294_967_296), i - 1)

  defp collect(0, sum), do: sum

  defp collect(n, sum) do
    receive do
      {:result, x} -> collect(n - 1, sum + x)
    end
  end
end
