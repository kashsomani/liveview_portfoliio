defmodule LiveviewPortfoliioWeb.FourColorsLive do
  @moduledoc """
  The daily window, the same one for everybody. Your painting lives in this
  page. A hidden form carries a copy, so if the connection drops LiveView sends
  it back and you carry on where you were.
  """
  use LiveviewPortfoliioWeb, :live_view
  alias LiveviewPortfoliio.FourColors
  alias LiveviewPortfoliioWeb.Pane

  @code "https://github.com/kashsomani/liveview_portfoliio/blob/main/lib/liveview_portfoliio/four_colors.ex"

  @impl true
  def mount(_, _, socket) do
    today = Date.utc_today()

    {:ok,
     socket
     |> assign(
       page_title: "Four Colors",
       description:
         "Fill today's window so no two touching panes match. Four colors are always enough.",
       today: today,
       brush: "red",
       source: @code
     )
     |> open(day_seed(today))}
  end

  defp day_seed(date), do: Date.to_gregorian_days(date)

  defp open(socket, seed) do
    puzzle = FourColors.new(seed)

    socket
    |> assign(seed: seed, daily: seed == day_seed(socket.assigns.today))
    |> assign(
      steps: Pane.steps(puzzle.glass, 0),
      pins: Enum.map(puzzle.given, fn {id, _} -> pin(puzzle.glass.panes, id) end),
      hints: 0,
      started: nil,
      took: nil,
      said: nil
    )
    |> show(puzzle)
  end

  defp show(socket, puzzle) do
    clashes = FourColors.clashes(puzzle)

    socket =
      assign(socket, puzzle: puzzle, look: FourColors.look(puzzle), clashes: MapSet.new(clashes))

    if FourColors.solved?(puzzle) and socket.assigns.took == nil,
      do: assign(socket, took: now() - (socket.assigns.started || now())),
      else: socket
  end

  @impl true
  def handle_event("brush", %{"color" => color}, socket) do
    if color in FourColors.colors(),
      do: {:noreply, assign(socket, brush: color)},
      else: {:noreply, socket}
  end

  def handle_event("paint", %{"pane" => id} = event, %{assigns: %{took: nil}} = socket)
      when is_binary(id) do
    with true <- event["key"] in [nil, "Enter", " "], {id, ""} <- Integer.parse(id) do
      {:noreply,
       socket
       |> start()
       |> assign(said: nil)
       |> show(FourColors.paint(socket.assigns.puzzle, id, socket.assigns.brush))}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("hint", _, %{assigns: %{took: nil}} = socket) do
    {puzzle, off} = FourColors.hint(socket.assigns.puzzle)

    said =
      case off do
        0 ->
          "There's one."

        1 ->
          "Your last pane made it impossible, so I took it off."

        n ->
          "There was no way to finish from there. I took off your last #{n} panes, back to where there was."
      end

    {:noreply,
     socket |> start() |> update(:hints, &(&1 + 1)) |> assign(said: said) |> show(puzzle)}
  end

  def handle_event("wipe", _, %{assigns: %{took: nil}} = socket),
    do: {:noreply, socket |> assign(said: nil) |> show(FourColors.wipe(socket.assigns.puzzle))}

  def handle_event("another", _, socket),
    do: {:noreply, open(socket, :rand.uniform(1_000_000_000))}

  # After a dropped connection. It comes from the browser, so nothing in it is
  # taken on trust: each pane is painted again by the same rules.
  def handle_event("back", %{"seed" => seed, "painted" => painted} = kept, socket)
      when is_binary(seed) and is_binary(painted) and byte_size(painted) < 2_000 do
    case Integer.parse(seed) do
      {seed, ""} when seed in 1..1_000_000_000 ->
        socket = open(socket, seed)

        puzzle =
          painted
          |> String.split(",", trim: true)
          |> Enum.reverse()
          |> Enum.reduce(socket.assigns.puzzle, fn pair, puzzle ->
            with [id, color] <- String.split(pair, ":"),
                 {id, ""} <- Integer.parse(id),
                 do: FourColors.paint(puzzle, id, color),
                 else: (_ -> puzzle)
          end)

        {:noreply,
         socket
         |> assign(hints: number(kept["hints"]) || 0, started: number(kept["started"]))
         |> show(puzzle)}

      _ ->
        {:noreply, socket}
    end
  end

  def handle_event(_, _, socket), do: {:noreply, socket}

  defp number(text) do
    case Integer.parse(text || "") do
      {n, ""} when n >= 0 -> n
      _ -> nil
    end
  end

  defp start(%{assigns: %{started: nil}} = socket), do: assign(socket, started: now())
  defp start(socket), do: socket
  defp now, do: System.system_time(:second)

  defp status(%{took: took, hints: hints}) when took != nil do
    time = "#{div(took, 60)}:#{String.pad_leading("#{rem(took, 60)}", 2, "0")}"

    case hints do
      0 -> "Done in #{time}, with no hints."
      1 -> "Done in #{time}, with one hint."
      n -> "Done in #{time}, with #{n} hints."
    end
  end

  defp status(%{said: said}) when said != nil, do: said

  defp status(%{clashes: clashes, look: look, puzzle: puzzle}) do
    left = map_size(puzzle.glass.panes) - map_size(look)

    case {MapSet.size(clashes), left} do
      {0, 1} -> "One pane to go."
      {0, n} -> "#{n} panes to go."
      {1, _} -> "Two touching panes match."
      {n, _} -> "#{n} pairs of touching panes match."
    end
  end

  defp pane_class(id, look, given, took, clashes) do
    [
      look[id] || "bare",
      is_map_key(given, id) && "given",
      took && "done",
      # a round pane has no lead lines of its own to mark, so its rim is marked
      id < 2 && Enum.any?(clashes, fn {i, _} -> i == id end) && "clash"
    ]
  end

  defp pane_attrs(id, look, given) do
    if not is_map_key(given, id) do
      %{
        "phx-click" => "paint",
        "phx-keydown" => "paint",
        "phx-value-pane" => id,
        "role" => "button",
        "tabindex" => "0",
        "aria-label" => "Pane #{id + 1}, #{look[id] || "empty"}"
      }
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.page>
      <section class="game">
        <Pane.window
          id="four-window"
          glass={@puzzle.glass}
          role="group"
          label="The window to fill"
          look={&pane_class(&1, @look, @puzzle.given, @took, @clashes)}
          lead={fn {i, j} -> if {i, j} in @clashes, do: "clash" end}
          order={fn id -> "--a:#{@steps[id]}" end}
          click={if @took == nil, do: &pane_attrs(&1, @look, @puzzle.given)}
        >
          <g class="pins">
            <circle :for={{x, y} <- @pins} cx={x} cy={y} r="7" />
          </g>
        </Pane.window>
        <div class="panel">
          <h1>Four Colors</h1>
          <p class="status" role="status">{status(assigns)}</p>
          <div :if={@took == nil} class="picks four" role="group" aria-label="Your brush">
            <button
              :for={color <- FourColors.colors()}
              type="button"
              class={["pick", color]}
              phx-click="brush"
              phx-value-color={color}
              aria-pressed={to_string(@brush == color)}
              aria-label={color}
            ></button>
          </div>
          <p class="links tools">
            <button :if={@took == nil} type="button" class="plain" phx-click="hint">Hint</button>
            <button
              :if={@took == nil and @puzzle.painted != []}
              type="button"
              class="plain"
              phx-click="wipe"
            >Start over</button>
            <button type="button" class={if @took, do: "go", else: "plain"} phx-click="another">Another window</button>
          </p>
          <p class="rule">
            Fill the window so no two touching panes match. Panes that only meet at a corner aren't touching.
            The ones with a pin are fixed.
          </p>
          <p class="thought">
            {if @daily,
              do:
                "This is the window for #{Calendar.strftime(@today, "%B %-d")}. Everybody gets the same one.",
              else: "This one's just for you."}
          </p>
          <p class="links"><.link navigate={~p"/play/takeover"}>Takeover</.link></p>
        </div>
        <form id="kept" phx-change="back" phx-auto-recover="back" hidden>
          <input type="hidden" name="seed" value={@seed} />
          <input
            type="hidden"
            name="painted"
            value={Enum.map_join(@puzzle.painted, ",", fn {id, c} -> "#{id}:#{c}" end)}
          />
          <input type="hidden" name="hints" value={@hints} />
          <input type="hidden" name="started" value={@started} />
        </form>
      </section>

      <section class="how">
        <h2>How it works</h2>
        <div>
          <p>
            <strong>It can always be done.</strong>
            Any flat map needs four colors at most. People suspected it for 124 years, and in 1976 it
            became the first big theorem proved with a computer.
          </p>
          <p>
            <strong>The hint knows if you're stuck.</strong>
            It solves the rest of your window each time. If there's no way to finish, it takes your
            panes off, newest first, until there is.
          </p>
          <p>
            <strong>Finding out is the hard part.</strong>
            There are 288 quadrillion ways to fill the empty panes. Always doing the one with the
            fewest colors left finds a right way in a few milliseconds.
          </p>
        </div>
        <a class="more" href={@source}>Read the code</a>
      </section>
    </Layouts.page>
    """
  end

  # The middle of a pane, or if a round pane covers that, somewhere it doesn't
  defp pin(panes, id) do
    case panes[id] do
      {:circle, x, y, _} ->
        {round(x), round(y)}

      {:polygon, points} ->
        n = length(points)
        {cx, cy} = {Enum.sum_by(points, &elem(&1, 0)) / n, Enum.sum_by(points, &elem(&1, 1)) / n}

        toward =
          for t <- [0, 0.3, 0.5, 0.65],
              {x, y} <- points,
              do: {cx + (x - cx) * t, cy + (y - cy) * t}

        {x, y} = Enum.find(toward, {cx, cy}, &clear_of_round?(&1, panes))
        {round(x), round(y)}
    end
  end

  defp clear_of_round?({x, y}, panes) do
    Enum.all?([0, 1], fn id ->
      {:circle, cx, cy, r} = panes[id]
      (x - cx) ** 2 + (y - cy) ** 2 > (r + 24) ** 2
    end)
  end
end
