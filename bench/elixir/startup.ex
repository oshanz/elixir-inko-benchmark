defmodule Bench.Startup do
  def main do
    IO.puts("hello")
    :erlang.halt()
  end
end
