defmodule LiveviewPortfoliioWeb.TakeoverLive do
  @moduledoc """
  Shows a `Takeover.Match`. The front page uses it too, with only the window and
  the colors, and it's the same game you'd find on the full page.
  """
  use LiveviewPortfoliioWeb, :live_view
  alias LiveviewPortfoliio.Takeover
  alias LiveviewPortfoliio.Takeover.{Bot, Match}
  alias LiveviewPortfoliioWeb.Pane

  @code "https://github.com/kashsomani/liveview_portfoliio/tree/main/lib/liveview_portfoliio/takeover"
  # a server that has just woken up needs a few seconds to find the others
  @tries 10

  @impl true
  def mount(params, session, socket) do
    socket =
      assign(socket,
        page_title: "Takeover",
        description:
          "Take the window, one color at a time. Play my bot, or send a friend a link.",
        visitor: session["visitor"],
        code: is_map(params) && params["code"],
        small: params == :not_mounted_at_router,
        full: false,
        pid: nil,
        source: @code
      )

    {:ok, if(connected?(socket), do: sit(socket, @tries), else: preview(socket))}
  end

  # Before the page is live: show the game if there is one, but don't start any.
  # Search engines and link previews come through here.
  defp preview(%{assigns: %{code: code, visitor: visitor}} = socket) do
    pid = if code, do: Match.find(code), else: Match.find_solo(visitor)

    with true <- is_pid(pid), {:ok, match} <- Match.peek(pid) do
      show(socket, match)
    else
      _ when is_binary(code) ->
        assign(socket, state: :looking)

      _ ->
        show(socket, %Match{a: visitor, b: :bot, game: Takeover.new(Match.first_seed(visitor))})
    end
  end

  defp sit(%{assigns: %{code: code, visitor: visitor}} = socket, tries) do
    pid =
      if code do
        Match.find(code)
      else
        case Match.solo(visitor) do
          {:ok, pid} -> pid
          _ -> nil
        end
      end

    with true <- is_pid(pid), {:ok, match} <- Match.join(pid, visitor) do
      Process.monitor(pid)
      socket |> assign(pid: pid) |> show(match)
    else
      _ when tries > 0 ->
        Process.send_after(self(), {:sit, tries - 1}, 800)
        assign(socket, state: :looking)

      _ ->
        assign(socket, state: :gone)
    end
  end

  defp show(socket, %{game: game} = match) do
    me = Match.seat(match, socket.assigns.visitor)
    # somebody watching sees it from the first player's side
    near = me || :a
    offers = if me == game.turn and match.b != nil, do: Takeover.offers(game), else: %{}

    socket
    |> assign(
      state: :on,
      match: match,
      game: game,
      me: me,
      near: near,
      look: Takeover.look(game),
      offers: offers,
      offered:
        Enum.reduce(offers, MapSet.new(), fn {_, ids}, acc ->
          MapSet.union(acc, MapSet.new(ids))
        end)
    )
    |> steps(game.glass)
  end

  defp steps(%{assigns: %{glass: glass}} = socket, glass), do: socket

  defp steps(socket, glass),
    do: assign(socket, glass: glass, steps: {Pane.steps(glass, 0), Pane.steps(glass, 1)})

  @impl true
  def handle_info({:sit, tries}, socket), do: {:noreply, sit(socket, tries)}
  def handle_info({:match, match}, socket), do: {:noreply, show(socket, match)}

  def handle_info({:DOWN, _, _, pid, _}, %{assigns: %{pid: pid}} = socket),
    do: {:noreply, sit(assign(socket, pid: nil), if(socket.assigns.code, do: 2, else: @tries))}

  def handle_info(_, socket), do: {:noreply, socket}

  @impl true
  def handle_event("invite", _, socket) do
    case Match.invite(socket.assigns.visitor) do
      {:ok, code} -> {:noreply, push_navigate(socket, to: ~p"/play/takeover/#{code}")}
      _ -> {:noreply, assign(socket, full: true)}
    end
  end

  def handle_event(_, _, %{assigns: %{pid: nil}} = socket), do: {:noreply, socket}

  def handle_event("pick", %{"color" => color}, %{assigns: a} = socket) do
    Match.play(a.pid, a.visitor, color)
    {:noreply, socket}
  end

  def handle_event("again", _, %{assigns: a} = socket) do
    Match.again(a.pid, a.visitor)
    {:noreply, socket}
  end

  def handle_event("level", %{"level" => level}, %{assigns: a} = socket) do
    Match.level(a.pid, a.visitor, level)
    {:noreply, socket}
  end

  def handle_event(_, _, socket), do: {:noreply, socket}

  # What the page says

  defp them(%{b: :bot}, _), do: "The bot"
  defp them(_, nil), do: "The other side"
  defp them(_, _), do: "Your friend"

  defp status(%{match: %{b: nil}}), do: "Waiting for your friend to open the link."

  defp status(%{game: %{winner: nil, turn: turn}, me: me} = a) when turn == me do
    if untouched?(a.game),
      do: "You're the circle at the #{corner(me)}. Pick a color to spread.",
      else: "Your turn."
  end

  defp status(%{game: %{winner: nil}, me: nil}), do: "You're watching this one."

  defp status(%{game: %{winner: nil}, match: match, near: near} = a) do
    if Match.here?(match, Takeover.other(near)),
      do: "#{them(match, a.me)} is thinking.",
      else: "Your friend has gone. The game will wait."
  end

  defp status(%{game: %{winner: :draw}}), do: "Dead even. Nobody planned that."
  defp status(%{game: %{winner: _}, me: nil}), do: "That's the window."

  defp status(%{game: %{winner: me}, me: me, match: %{b: :bot, level: "hard"}}),
    do: "You beat it on hard. We should talk."

  defp status(%{game: %{winner: me}, me: me}), do: "The window's yours."
  defp status(%{match: match, me: me}), do: "#{them(match, me)} takes the window."

  defp untouched?(game), do: game.a.size + game.b.size < 12
  defp corner(:a), do: "bottom left"
  defp corner(:b), do: "top right"

  defp thought(%{match: %{thought: %{boards: boards} = t}}) when boards > 0,
    do:
      "It just looked at #{comma(boards)} boards, #{t.depth} #{if t.depth == 1, do: "move", else: "moves"} ahead, in #{t.ms} ms."

  defp thought(%{match: %{thought: %{}}}), do: "That last one was a guess."
  defp thought(_), do: nil

  defp comma(n) when n < 1000, do: "#{n}"
  defp comma(n), do: "#{div(n, 1000)},#{String.pad_leading("#{rem(n, 1000)}", 3, "0")}"

  # Pieces

  defp board(assigns) do
    ~H"""
    <Pane.window
      id="takeover-window"
      glass={@glass}
      label={"The window. You hold #{Map.fetch!(@game, @near).size} panes, they hold #{Map.fetch!(@game, Takeover.other(@near)).size}, of #{@game.total}."}
      look={fn id -> pane_class(@look[id], @near, id in @offered) end}
      lead={
        fn {i, j} ->
          if match?({{_, owner}, {_, owner}} when owner != nil, {@look[i], @look[j]}), do: "thin"
        end
      }
      order={fn id -> "--a:#{elem(@steps, 0)[id]};--b:#{elem(@steps, 1)[id]}" end}
      click={
        fn id ->
          if id in @offered, do: %{"phx-click" => "pick", "phx-value-color" => elem(@look[id], 0)}
        end
      }
    >
      <text class={["name", @game.a.color]} x="112" y="889">{name(@match, @near, :a)}</text>
      <text class={["name", @game.b.color]} x="888" y="113">{name(@match, @near, :b)}</text>
    </Pane.window>
    """
  end

  defp pane_class({color, owner}, near, offered?),
    do: [color, owner && "held-#{owner}", owner == near && "mine", offered? && "offer"]

  defp name(%{b: :bot}, _, :b), do: "Bot"
  defp name(_, side, side), do: "You"
  defp name(_, _, _), do: "Them"

  defp score(assigns) do
    far = Takeover.other(assigns.near)

    assigns =
      assign(assigns,
        far: far,
        mine: Map.fetch!(assigns.game, assigns.near),
        theirs: Map.fetch!(assigns.game, far)
      )

    ~H"""
    <div class="score" aria-hidden="true">
      <span class={@mine.color} style={"flex-grow:#{@mine.size}"}>{@mine.size}</span>
      <span class="left" style={"flex-grow:#{@game.total - @mine.size - @theirs.size}"}></span>
      <span class={@theirs.color} style={"flex-grow:#{@theirs.size}"}>{@theirs.size}</span>
    </div>
    """
  end

  defp picks(assigns) do
    ~H"""
    <div class="picks" role="group" aria-label="Pick a color">
      <button
        :for={color <- Takeover.colors()}
        type="button"
        class={["pick", color, "pick-#{color}"]}
        phx-click="pick"
        phx-value-color={color}
        disabled={not is_map_key(@offers, color)}
        aria-label={pick_label(color, @offers, @game, @near)}
      >
        <span :if={is_map_key(@offers, color)}>+{length(@offers[color])}</span>
      </button>
    </div>
    """
  end

  defp pick_label(color, offers, game, near) do
    cond do
      offers[color] -> "#{color}, takes #{length(offers[color])}"
      Map.fetch!(game, near).color == color -> "#{color}, the color you are"
      Map.fetch!(game, Takeover.other(near)).color == color -> "#{color}, the color they are"
      true -> color
    end
  end

  defp controls(assigns) do
    ~H"""
    <.score game={@game} near={@near} />
    <p class="status" role="status">{status(assigns)}</p>
    <.picks :if={@game.winner == nil} offers={@offers} game={@game} near={@near} />
    <p :if={@game.winner != nil and @me != nil} class="after">
      <button type="button" class="go" phx-click="again">Play again</button>
      <a
        :if={@match.b == :bot and @match.level == "hard" and @game.winner == @me}
        class="go"
        href="mailto:kash@kashsomani.com"
      >
        Email me
      </a>
      <span :if={@match.wins != %{a: 0, b: 0}}>
        You {Map.fetch!(@match.wins, @near)}, {String.downcase(them(@match, @me))} {Map.fetch!(
          @match.wins,
          Takeover.other(@near)
        )}
      </span>
    </p>
    """
  end

  @impl true
  def render(%{small: true} = assigns) do
    ~H"""
    <div class="game small">
      <.board :if={@state == :on} {assigns} />
      <div :if={@state == :on} class="panel"><.controls {assigns} /></div>
      <p :if={@state != :on} class="status">Too many games on at once. Try again in a bit.</p>
    </div>
    """
  end

  def render(%{state: :on} = assigns) do
    ~H"""
    <Layouts.page>
      <section class="game">
        <.board {assigns} />
        <div class="panel">
          <h1>Takeover</h1>
          <.controls {assigns} />

          <div :if={@match.b == nil} class="link">
            <input
              id="link"
              type="text"
              readonly
              value={url(~p"/play/takeover/#{@code}")}
              aria-label="The link to send"
            />
            <button type="button" class="go" data-share="#link">Send the link</button>
          </div>

          <p class="rule">
            All your glass turns the color you pick, and takes every pane of that color it touches.
            You can't pick your own color or theirs. Most of the window wins.
          </p>

          <div :if={@match.b == :bot} class="bot">
            <div class="levels" role="group" aria-label="How good the bot is">
              <button
                :for={level <- Bot.levels()}
                type="button"
                phx-click="level"
                phx-value-level={level}
                aria-pressed={to_string(level == @match.level)}
              >
                {String.capitalize(level)}
              </button>
            </div>
            <p class="thought">
              {thought(assigns) || "On hard the bot looks a long way ahead, and goes first."}
            </p>
          </div>

          <p class="links">
            <button type="button" class="plain" phx-click="invite">
              {if @match.b == :bot, do: "Play a friend", else: "New link"}
            </button>
            <.link :if={@match.b != :bot} navigate={~p"/play/takeover"}>Play the bot</.link>
            <.link navigate={~p"/play/four-colors"}>Four Colors</.link>
          </p>
          <p :if={@full} role="alert">Too many games on at once. Try again in a bit.</p>
        </div>
      </section>

      <section class="how">
        <h2>How it works</h2>
        <div>
          <p>
            <strong>Every window is new.</strong>
            A sheet of glass is cut along the angles in my logo until there are 84 panes, then
            half of it is turned upside down to make the other half. Neither side gets a better one.
          </p>
          <p>
            <strong>The bot reads ahead.</strong>
            It tries each color, then your best answer, then its best answer to that. The window is
            stored as a few whole numbers, one bit per pane, so it gets through thousands of boards
            before you've noticed.
          </p>
          <p>
            <strong>Friends share one game.</strong>
            The game is a small process on one of my servers, and both of you are talking to it, even
            if you're connected to different ones. Close the tab, come back, and it's still there.
          </p>
        </div>
        <a class="more" href={@source}>Read the code</a>
      </section>
    </Layouts.page>
    """
  end

  def render(assigns) do
    ~H"""
    <Layouts.page>
      <section class="lost-game">
        <h1>{if @state == :looking, do: "Finding your game", else: "That game's over"}</h1>
        <p :if={@state == :gone}>Games last until half an hour after everyone leaves.</p>
        <.link :if={@state == :gone} class="go" navigate={~p"/play/takeover"}>Start a new one</.link>
      </section>
    </Layouts.page>
    """
  end
end
