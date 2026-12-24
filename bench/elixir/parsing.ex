defmodule Bench.Parsing do
  def main do
    [n] = :init.get_plain_arguments()
    text = generate(List.to_integer(n) - 1, [])
    {count, sum} = parse(:binary.split(text, "\n", [:global, :trim]), 0, 0)
    IO.puts("#{count} #{sum}")
    :erlang.halt()
  end

  defp generate(i, acc) when i < 0, do: IO.iodata_to_binary(acc)

  defp generate(i, acc) do
    line = [Integer.to_string(i), ",item", Integer.to_string(i), ",", Integer.to_string(rem(i * 7919, 10007)), "\n"]
    generate(i - 1, [line | acc])
  end

  defp parse([], count, sum), do: {count, sum}

  defp parse([line | t], count, sum) do
    [_id, _name, value] = :binary.split(line, ",", [:global])
    parse(t, count + 1, sum + String.to_integer(value))
  end
end
