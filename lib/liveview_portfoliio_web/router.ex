defmodule LiveviewPortfoliioWeb.Router do
  use LiveviewPortfoliioWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {LiveviewPortfoliioWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :remember_visitor
  end

  scope "/", LiveviewPortfoliioWeb do
    pipe_through :browser

    live_session :site do
      live "/", HomeLive
      live "/play", PlayLive
      live "/play/takeover", TakeoverLive
      live "/play/takeover/:code", TakeoverLive
      live "/play/four-colors", FourColorsLive
      live "/blog", BlogLive, :index
      live "/blog/:slug", BlogLive, :show
    end

    # the old pages
    get "/about-me", MovedController, :about
    get "/work", MovedController, :work
  end

  # A random name in the session, so a game knows you when your phone wakes up.
  defp remember_visitor(conn, _) do
    if get_session(conn, "visitor"),
      do: conn,
      else: put_session(conn, "visitor", Base.url_encode64(:crypto.strong_rand_bytes(12)))
  end
end
