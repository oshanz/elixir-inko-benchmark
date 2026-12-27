# The Elixir benchmarks and their dependencies, built by `build` in run.sh.
defmodule HttpDeps.MixProject do
  use Mix.Project

  def project do
    [
      app: :http_deps,
      version: "0.1.0",
      elixirc_paths: [Path.expand("../elixir", __DIR__)],
      deps: [{:bandit, "1.16.0"}],
      # Keep downloads and build output out of the source tree.
      deps_path: "../../build/mix/deps"
    ]
  end
end
