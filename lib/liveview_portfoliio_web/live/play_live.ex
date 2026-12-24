defmodule LiveviewPortfoliioWeb.PlayLive do
  use LiveviewPortfoliioWeb, :live_view
  alias LiveviewPortfoliio.{FourColors, Takeover}
  alias LiveviewPortfoliioWeb.Pane

  @impl true
  def mount(_, _, socket) do
    takeover = Takeover.new(2)
    puzzle = FourColors.new(Date.to_gregorian_days(Date.utc_today()))

    {:ok,
     assign(socket,
       page_title: "Play",
       description: "Two games made of stained glass.",
       takeover: takeover.glass,
       colors: Takeover.look(takeover),
       puzzle: puzzle.glass,
       given: puzzle.given
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.page>
      <section class="play">
        <h1>Play</h1>
        <div class="two">
          <.link navigate={~p"/play/takeover"}>
            <Pane.window
              id="pick-takeover"
              glass={@takeover}
              label="A Takeover window"
              look={&[elem(@colors[&1], 0)]}
            />
            <h2>Takeover</h2>
            <p>Take the window, one color at a time. Play my bot, or send a friend a link.</p>
          </.link>
          <.link navigate={~p"/play/four-colors"}>
            <Pane.window
              id="pick-four"
              glass={@puzzle}
              label="Today's Four Colors window"
              look={&[@given[&1] || "bare"]}
            />
            <h2>Four Colors</h2>
            <p>Fill today's window so no two touching panes match. Harder than it sounds.</p>
          </.link>
        </div>
      </section>
    </Layouts.page>
    """
  end
end
