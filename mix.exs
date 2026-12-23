defmodule LiveviewPortfoliio.MixProject do
  use Mix.Project

  def project do
    [
      app: :liveview_portfoliio,
      version: "2.0.0",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      releases: releases()
    ]
  end

  def cli, do: [preferred_envs: [check: :test]]

  def releases do
    [
      liveview_portfoliio: [
        include_executables_for: [:unix],
        steps: [:assemble]
      ]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {LiveviewPortfoliio.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:phoenix, "~> 1.8"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_view, "~> 1.2"},
      {:phoenix_live_reload, "~> 1.7", only: :dev},
      {:lazy_html, "~> 0.1", only: :test},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:mdex, "~> 0.8"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.3"},
      {:bandit, "~> 1.16"}
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "esbuild.install --if-missing", "esbuild liveview_portfoliio"],
      "assets.deploy": ["esbuild liveview_portfoliio --minify", "phx.digest"],
      check: ["compile --warnings-as-errors", "format --check-formatted", "test"]
    ]
  end
end
