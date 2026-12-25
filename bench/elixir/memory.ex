defmodule Bench.Memory do
  # Long enough for run.sh to read the resident size while everything is idle.
  @idle_ms 3000

  def main do
    [count, size] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    pids = for i <- 1..count, do: spawn(fn -> start(i, size, parent) end)
    Enum.each(pids, fn _ -> receive do: (:ready -> :ok) end)

    IO.puts("ready")
    Process.sleep(@idle_ms)

    Enum.each(pids, &send(&1, {:sum, parent}))
    sum = Enum.reduce(pids, 0, fn _, acc -> receive do: ({:sum, n} -> acc + n) end)
    IO.puts(sum)
    :erlang.halt()
  end

  defp start(i, size, parent) do
    state = :erlang.make_tuple(size, i)
    send(parent, :ready)

    receive do
      {:sum, from} -> send(from, {:sum, state |> Tuple.to_list() |> Enum.sum()})
    end
  end
end
