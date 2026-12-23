defmodule LiveviewPortfoliioWeb.ErrorHTML do
  @moduledoc "Pages for errors: a whole page each, as no layout is around them."
  use LiveviewPortfoliioWeb, :html

  def render("404.html", assigns), do: page(assign(assigns, :say, "There's nothing here."))
  def render(_, assigns), do: page(assign(assigns, :say, "Something broke. That one's on me."))

  defp page(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>{@say}</title>
        <link rel="stylesheet" href={~p"/assets/app.css"} />
      </head>
      <body>
        <main class="lost">
          <Layouts.mark />
          <h1>{@say}</h1>
          <a class="go" href="/">Back to the front page</a>
        </main>
      </body>
    </html>
    """
  end
end
