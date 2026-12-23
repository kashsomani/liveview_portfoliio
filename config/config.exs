import Config

config :liveview_portfoliio,
  generators: [timestamp_type: :utc_datetime]

config :liveview_portfoliio, LiveviewPortfoliioWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: LiveviewPortfoliioWeb.ErrorHTML],
    layout: false
  ],
  pubsub_server: LiveviewPortfoliio.PubSub,
  live_view: [signing_salt: "Svw+AHwQ"]

config :esbuild,
  version: "0.25.5",
  liveview_portfoliio: [
    args:
      ~w(js/app.js --bundle --target=es2022,safari17 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
