defmodule Bench.Spectralnorm do
  def main do
    [n] = :init.get_plain_arguments()
    n = List.to_integer(n)
    u = :lists.duplicate(n, 1.0)
    {u, v} = iterate(u, u, n, 10)
    IO.puts("#{trunc(:math.sqrt(dot(u, v, 0.0) / dot(v, v, 0.0)) * 1.0e9)}")
    :erlang.halt()
  end

  defp iterate(u, v, _, 0), do: {u, v}

  defp iterate(u, _, n, k) do
    v = atav(u, n)
    iterate(atav(v, n), v, n, k - 1)
  end

  defp atav(u, n), do: atv(av(u, n, 0), n, 0)

  defp a(i, j), do: 1.0 / (div((i + j) * (i + j + 1), 2) + i + 1)

  defp av(_, n, n), do: []
  defp av(u, n, i), do: [row(u, i, 0, 0.0) | av(u, n, i + 1)]

  defp row([], _, _, s), do: s
  defp row([x | t], i, j, s), do: row(t, i, j + 1, s + a(i, j) * x)

  defp atv(_, n, n), do: []
  defp atv(u, n, i), do: [col(u, i, 0, 0.0) | atv(u, n, i + 1)]

  defp col([], _, _, s), do: s
  defp col([x | t], i, j, s), do: col(t, i, j + 1, s + a(j, i) * x)

  defp dot([], [], s), do: s
  defp dot([x | a], [y | b], s), do: dot(a, b, s + x * y)
end
