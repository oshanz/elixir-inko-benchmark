defmodule Bench.Binarytrees do
  def main do
    [n] = :init.get_plain_arguments()
    max = List.to_integer(n)
    long_lived = make(max)
    total = depths(4, max, 0)
    IO.puts("#{total + check(long_lived)}")
    :erlang.halt()
  end

  defp depths(d, max, acc) when d > max, do: acc

  defp depths(d, max, acc),
    do: depths(d + 2, max, acc + trees(Bitwise.bsl(1, max - d + 4), d, 0))

  defp trees(0, _, acc), do: acc
  defp trees(i, d, acc), do: trees(i - 1, d, acc + check(make(d)))

  defp make(0), do: nil
  defp make(d), do: {make(d - 1), make(d - 1)}

  defp check(nil), do: 1
  defp check({l, r}), do: 1 + check(l) + check(r)
end
