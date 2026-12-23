defmodule LiveviewPortfoliioWeb.Router do
  use LiveviewPortfoliioWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {LiveviewPortfoliioWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", LiveviewPortfoliioWeb do
    pipe_through :browser

    live_session :site do
      live "/", HomeLive
      live "/blog", BlogLive, :index
      live "/blog/:slug", BlogLive, :show
    end

    # the old pages
    get "/about-me", MovedController, :about
    get "/work", MovedController, :work
  end
end
