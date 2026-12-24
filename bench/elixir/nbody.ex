defmodule Bench.Nbody do
  @solar 4 * 3.141592653589793 * 3.141592653589793
  @year 365.24
  @dt 0.01

  def main do
    [n] = :init.get_plain_arguments()
    bodies = offset(bodies())
    bodies = run(bodies, List.to_integer(n))
    IO.puts("#{trunc(energy(bodies, 0.0) * 1.0e9)}")
    :erlang.halt()
  end

  defp bodies do
    [
      {0.0, 0.0, 0.0, 0.0, 0.0, 0.0, @solar},
      body(4.84143144246472090230e+00, -1.16032004402742838991e+00, -1.03622044471123109046e-01,
        1.66007664274403694446e-03, 7.69901118419740425324e-03, -6.90460016972063023101e-05,
        9.54791938424326608959e-04),
      body(8.34336671824457987110e+00, 4.12479856412430478147e+00, -4.03523417114321381049e-01,
        -2.76742510726862411077e-03, 4.99852801234917238300e-03, 2.30417297573763929095e-05,
        2.85885980666130812415e-04),
      body(1.28943695621391305769e+01, -1.51111514016986304379e+01, -2.23307578892655734378e-01,
        2.96460137564761618235e-03, 2.37847173959480950905e-03, -2.96589568540237561796e-05,
        4.36624404335156298000e-05),
      body(1.53796971148509165061e+01, -2.59193146099879641042e+01, 1.79258772950371181309e-01,
        2.68067772490389322440e-03, 1.62824170038242295273e-03, -9.51592254519715870471e-05,
        5.15138902046611451319e-05)
    ]
  end

  defp body(x, y, z, vx, vy, vz, m), do: {x, y, z, vx * @year, vy * @year, vz * @year, m * @solar}

  defp offset([{x, y, z, _, _, _, m} | rest]) do
    {px, py, pz} = momentum(rest, 0.0, 0.0, 0.0)
    [{x, y, z, -px / @solar, -py / @solar, -pz / @solar, m} | rest]
  end

  defp momentum([], px, py, pz), do: {px, py, pz}

  defp momentum([{_, _, _, vx, vy, vz, m} | t], px, py, pz),
    do: momentum(t, px + vx * m, py + vy * m, pz + vz * m)

  defp run(bodies, 0), do: bodies
  defp run(bodies, n), do: run(move(velocities(bodies)), n - 1)

  defp velocities([]), do: []

  defp velocities([b | rest]) do
    {b, rest} = pairs(b, rest, [])
    [b | velocities(rest)]
  end

  defp pairs(b, [], acc), do: {b, :lists.reverse(acc)}

  defp pairs({x, y, z, vx, vy, vz, m}, [{x2, y2, z2, vx2, vy2, vz2, m2} | t], acc) do
    dx = x - x2
    dy = y - y2
    dz = z - z2
    d2 = dx * dx + dy * dy + dz * dz
    mag = @dt / (d2 * :math.sqrt(d2))
    other = {x2, y2, z2, vx2 + dx * m * mag, vy2 + dy * m * mag, vz2 + dz * m * mag, m2}
    pairs({x, y, z, vx - dx * m2 * mag, vy - dy * m2 * mag, vz - dz * m2 * mag, m}, t, [other | acc])
  end

  defp move([]), do: []

  defp move([{x, y, z, vx, vy, vz, m} | t]),
    do: [{x + @dt * vx, y + @dt * vy, z + @dt * vz, vx, vy, vz, m} | move(t)]

  defp energy([], e), do: e

  defp energy([{x, y, z, vx, vy, vz, m} | t], e) do
    e = e + 0.5 * m * (vx * vx + vy * vy + vz * vz)
    e = potential(t, x, y, z, m, e)
    energy(t, e)
  end

  defp potential([], _, _, _, _, e), do: e

  defp potential([{x2, y2, z2, _, _, _, m2} | t], x, y, z, m, e) do
    dx = x - x2
    dy = y - y2
    dz = z - z2
    potential(t, x, y, z, m, e - m * m2 / :math.sqrt(dx * dx + dy * dy + dz * dz))
  end
end
