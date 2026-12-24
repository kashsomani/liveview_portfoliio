defmodule LiveviewPortfoliioWeb.HomeLive do
  use LiveviewPortfoliioWeb, :live_view
  alias LiveviewPortfoliio.{Blog, Window}

  # A person can't click faster than this; a script shouldn't make everyone's window flicker.
  @gap_ms 80

  @impl true
  def mount(_params, session, socket) do
    if connected?(socket), do: Window.subscribe()

    {:ok,
     assign(socket,
       glass: Window.glass(),
       last: nil,
       posts: Enum.take(Blog.posts(), 4),
       visitor: session["visitor"]
     )}
  end

  @impl true
  def handle_event("turn", %{"pane" => id} = event, socket) when is_binary(id) do
    now = System.monotonic_time(:millisecond)
    too_soon? = socket.assigns.last != nil and now - socket.assigns.last < @gap_ms

    if event["key"] in [nil, "Enter", " "] and not too_soon? do
      Window.turn(id)
      {:noreply, assign(socket, last: now)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("turn", _, socket), do: {:noreply, socket}

  @impl true
  def handle_info({:pane, id, color}, socket),
    do: {:noreply, update(socket, :glass, &Map.put(&1, id, color))}

  attr :glass, :map, required: true

  defp window(assigns) do
    assigns = assign(assigns, panes: Window.panes())

    ~H"""
    <svg
      id="window"
      class="window"
      viewBox="0 0 2073 2020"
      role="group"
      aria-label="My logo as a stained glass window"
    >
      <g :for={{id, name, shape, _} <- @panes}>
        <.pane id={id} name={name} shape={shape} color={@glass[id]} />
        <circle :if={id == "b6"} class="lead" cx="415" cy="1000" r="213" />
      </g>
      <circle class="ring" cx="1712" cy="998" r="201" />
    </svg>
    """
  end

  defp pane(%{shape: {:circle, x, y, r}} = assigns) do
    assigns = assign(assigns, x: x, y: y, r: r)

    ~H"""
    <circle
      id={"pane-#{@id}"}
      class={"glass #{@color}"}
      cx={@x}
      cy={@y}
      r={@r}
      role="button"
      tabindex="0"
      aria-label={"#{@name}, #{@color}"}
      phx-click="turn"
      phx-keydown="turn"
      phx-value-pane={@id}
    />
    """
  end

  defp pane(%{shape: {:path, d}} = assigns) do
    assigns = assign(assigns, d: d)

    ~H"""
    <path
      id={"pane-#{@id}"}
      class={"glass #{@color}"}
      d={@d}
      role="button"
      tabindex="0"
      aria-label={"#{@name}, #{@color}"}
      phx-click="turn"
      phx-keydown="turn"
      phx-value-pane={@id}
    />
    """
  end

  @jobs [
    {"2025 to now", "Snowflake", "Senior software engineer",
     "Moving a big app from Streamlit to React, finding what quietly runs up cloud bills, and building tools that help AI agents find the right context."},
    {"2020 to 2025", "Liberty Mutual", "Intern to senior software engineer",
     "Built a rewards platform used by more than 50,000 insurance agents, and led the rebuild of three products in React and Tailwind."},
    {"2023 to 2024", "Rush Labs", "Co-founder",
     "Three products on the Cardano blockchain. Zing watched 2,500 wallets and pinged you the moment one moved. FrenBot let you trade from a Discord chat. Pump Fren turned a token market into a game, and 1,000 people played on day one."},
    {"From 2019", "Learners' Academy", "Software for a school in Mumbai",
     "Made the school's website and the system it used to reach parents. Taught computer science there, too."}
  ]
  defp jobs, do: @jobs

  @versions [
    {"2020", "Plain HTML", "clear", nil},
    {"2020", "Vue", "green", "Never got past Hello World"},
    {"2021", "Svelte", "red", nil},
    {"2021", "Svelte and Express", "clear", nil},
    {"2022", "SvelteKit", "yellow", nil},
    {"2024", "Next.js", "sky", nil},
    {"2024", "Phoenix", "clear", nil},
    {"2026", "Phoenix LiveView", "blue", "You're looking at it"}
  ]
  defp versions, do: @versions

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.page>
      <section class="hero">
        <div class="hi">
          <h1>Kash Somani</h1>
          <p class="lead-in">
            I'm a software engineer in Seattle. I'm building <a href="#oonee">OONEE</a>, a cozy place for friends to talk, call and play.
          </p>
          <p class="links">
            <a class="go" href="mailto:kash@kashsomani.com">Email me</a>
            <a href="https://github.com/kashsomani">GitHub</a>
            <a href="https://www.linkedin.com/in/kashsomani">LinkedIn</a>
          </p>
          <p class="hint">
            Click a pane to change the glass. It changes for everyone on this page.
          </p>
        </div>
        <.window glass={@glass} />
      </section>

      <section class="oonee" id="oonee">
        <div class="text">
          <h2>OONEE</h2>
          <p>
            Group chats, voice and video calls, and a shelf of games, in one warm room.
            I design it, build it and run it.
          </p>
          <ul>
            <li>Private chats and calls are end-to-end encrypted, ready for quantum computers.</li>
            <li>Poker, chess, Liar's Dice, Ludo and more, played right in the chat.</li>
            <li>
              Runs in Virginia, Los Angeles, Amsterdam and Singapore, so it's quick wherever you are.
            </li>
          </ul>
          <p class="links">
            <a class="go" href="https://oonee.io">oonee.io</a>
            <span>Launching soon</span>
          </p>
        </div>
        <img
          src={~p"/images/oonee.webp"}
          width="1920"
          height="1200"
          alt="A circle in OONEE: friends planning a day of skating, with an event card and who's going"
          loading="lazy"
        />
      </section>

      <section class="arcade" id="play">
        <div class="text">
          <h2>Your move</h2>
          <p>
            I made two games out of this window. This one's called Takeover, and it's you against
            a bot I wrote. Pick a color: your glass turns that color, and takes every pane of it
            that it touches.
          </p>
          <p class="links">
            <.link class="go" navigate={~p"/play/takeover"}>Open the full game</.link>
            <.link navigate={~p"/play/four-colors"}>Or try Four Colors</.link>
          </p>
        </div>
        {live_render(@socket, LiveviewPortfoliioWeb.TakeoverLive,
          id: "takeover",
          session: %{"visitor" => @visitor}
        )}
      </section>

      <section class="work" id="work">
        <h2>Where I've worked</h2>
        <ol>
          <li :for={{years, place, role, what} <- jobs()}>
            <span class="years">{years}</span>
            <div>
              <h3>{place}</h3>
              <p class="role">{role}</p>
            </div>
            <p>{what}</p>
          </li>
        </ol>
      </section>

      <section :if={@posts != []} class="posts">
        <h2>From the blog</h2>
        <LiveviewPortfoliioWeb.BlogLive.list posts={@posts} />
        <.link class="more" navigate={~p"/blog"}>All posts</.link>
      </section>

      <section class="about" id="about">
        <div>
          <h2>About me</h2>
          <p>
            I like software where a lot is happening at once and it still feels calm: chats,
            calls, games, live numbers. These days that mostly means Elixir.
          </p>
          <p>
            I studied computer science and math at UMass Amherst, with a focus on AI and
            statistics. Away from the keyboard I'm playing chess, or shouting at Rocket League
            with lo-fi on.
          </p>
        </div>
      </section>

      <section class="versions" aria-labelledby="versions">
        <h2 id="versions">I keep rebuilding this site</h2>
        <ol>
          <li :for={{year, stack, color, note} <- versions()} class={color}>
            <strong>{year}</strong>
            <span>{stack}</span>
            <em :if={note}>{note}</em>
          </li>
        </ol>
      </section>
    </Layouts.page>
    """
  end
end
