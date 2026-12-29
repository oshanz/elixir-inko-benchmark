defmodule Bench.Memory do
  # Long enough for run.sh to read the resident size while everything is idle.
  @idle_ms 3000

  def main do
    [worker_count, state_size] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    workers = for id <- 1..worker_count, do: spawn(fn -> run_worker(id, state_size, parent) end)
    Enum.each(workers, fn _ -> receive do: (:ready -> :ok) end)

    IO.puts("ready")
    Process.sleep(@idle_ms)

    Enum.each(workers, &send(&1, {:sum, parent}))

    total =
      Enum.reduce(workers, 0, fn _, total ->
        receive do: ({:sum, worker_sum} -> total + worker_sum)
      end)

    IO.puts(total)
    :erlang.halt()
  end

  defp run_worker(id, state_size, parent) do
    state = :erlang.make_tuple(state_size, id)
    send(parent, :ready)

    receive do
      {:sum, from} -> send(from, {:sum, state |> Tuple.to_list() |> Enum.sum()})
    end
  end
end
