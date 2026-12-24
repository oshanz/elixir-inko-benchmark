defmodule Bench.Spawn do
  def main do
    [count] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    start = System.monotonic_time(:nanosecond)
    spawn_all(count, parent)
    sum = collect(count, 0)
    ns = System.monotonic_time(:nanosecond) - start
    IO.puts("#{sum} #{div(count * 1_000_000_000, ns)}")
    :erlang.halt()
  end

  defp spawn_all(0, _parent), do: :ok

  defp spawn_all(i, parent) do
    spawn(fn -> send(parent, {:reply, i}) end)
    spawn_all(i - 1, parent)
  end

  defp collect(0, sum), do: sum

  defp collect(n, sum) do
    receive do
      {:reply, i} -> collect(n - 1, sum + i)
    end
  end
end
