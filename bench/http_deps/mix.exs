# Dependencies of bench/elixir/http.ex, built by `build_http` in run.sh.
defmodule HttpDeps.MixProject do
  use Mix.Project

  def project do
    [
      app: :http_deps,
      version: "0.1.0",
      deps: [{:bandit, "1.16.0"}],
      # Keep downloads and build output out of the source tree.
      deps_path: "../../build/mix/deps"
    ]
  end
end
