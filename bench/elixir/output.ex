defmodule Bench.Output do
  def main do
    [rows, responses] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    null = File.open!("/dev/null", [:write, :raw])
    start = System.monotonic_time(:nanosecond)

    send_all(null, rows, 0, responses)

    elapsed = System.monotonic_time(:nanosecond) - start
    IO.puts("#{check(rows, responses)} #{div(responses * 1_000_000_000, elapsed)}")
    :erlang.halt()
  end

  defp send_all(_null, _rows, responses, responses), do: :ok

  defp send_all(null, rows, response, responses) do
    # iodata: the pieces are never joined here; the file driver takes the list.
    :ok = :file.write(null, page(rows, response))
    send_all(null, rows, response + 1, responses)
  end

  defp page(rows, response) do
    ["<table>\n", table_rows(response * rows, rows - 1, []), "</table>\n"]
  end

  defp table_rows(_first, i, acc) when i < 0, do: acc

  defp table_rows(first, i, acc) do
    id = first + i

    row = [
      "<tr><td>",
      Integer.to_string(id),
      "</td><td>",
      "item",
      Integer.to_string(id),
      "</td><td>",
      Integer.to_string(rem(id * 7919, 10007)),
      "</td></tr>\n"
    ]

    table_rows(first, i - 1, [row | acc])
  end

  # Outside the timed section: total size of all responses and a hash of the first.
  defp check(rows, responses) do
    bytes = Enum.reduce(0..(responses - 1), 0, &(&2 + IO.iodata_length(page(rows, &1))))
    "#{bytes}-#{hash(IO.iodata_to_binary(page(rows, 0)), 0)}"
  end

  defp hash(<<byte, rest::binary>>, acc), do: hash(rest, rem(acc * 31 + byte, 1_000_003))
  defp hash(<<>>, acc), do: acc
end
