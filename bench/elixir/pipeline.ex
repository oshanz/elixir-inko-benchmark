defmodule Bench.Pipeline do
  # Records pass through three stages, each in its own process:
  #
  #   generate -> transform -> aggregate
  def main do
    [record_count] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)

    main_pid = self()
    aggregator = spawn(fn -> aggregate(record_count, 0, main_pid) end)
    transformer = spawn(fn -> transform(aggregator) end)

    start = System.monotonic_time(:nanosecond)
    spawn(fn -> generate(record_count, transformer) end)

    receive do
      {:done, sum} ->
        elapsed_ns = System.monotonic_time(:nanosecond) - start
        IO.puts("#{sum} #{div(record_count * 1_000_000_000, elapsed_ns)}")
    end

    :erlang.halt()
  end

  defp generate(0, _transformer), do: :ok

  defp generate(record_id, transformer) do
    send(transformer, {:record, record_id})
    generate(record_id - 1, transformer)
  end

  defp transform(aggregator) do
    receive do
      {:record, record_id} ->
        value = rem(record_id * 31 + 7, 1009)
        send(aggregator, {:record, value})
    end

    transform(aggregator)
  end

  defp aggregate(0, sum, main_pid), do: send(main_pid, {:done, sum})

  defp aggregate(records_left, sum, main_pid) do
    receive do
      {:record, value} -> aggregate(records_left - 1, sum + value, main_pid)
    end
  end
end
