defmodule LiveviewPortfoliioWeb.PlayTest do
  use LiveviewPortfoliioWeb.ConnCase
  import Phoenix.LiveViewTest
  alias LiveviewPortfoliio.{FourColors, Takeover}
  alias LiveviewPortfoliio.Takeover.Match

  defp person(name), do: Phoenix.ConnTest.init_test_session(build_conn(), %{"visitor" => name})
  defp new_person, do: person("v#{System.unique_integer([:positive])}")
  defp visitor(conn), do: Plug.Conn.get_session(conn, "visitor")

  defp until(check, tries \\ 100)
  defp until(_, 0), do: flunk("waited too long")

  defp until(check, tries) do
    if check.() do
      :ok
    else
      Process.sleep(10)
      until(check, tries - 1)
    end
  end

  defp pick(view, match) do
    {:ok, %{game: game}} = Match.peek(match)
    color = game |> Takeover.offers() |> Enum.max_by(fn {_, ids} -> length(ids) end) |> elem(0)
    view |> element(".picks button[phx-value-color=#{color}]") |> render_click()
    color
  end

  test "you move, and the bot answers" do
    conn = new_person()
    {:ok, view, _} = live(conn, "/play/takeover")
    match = Match.find_solo(visitor(conn))
    {:ok, before} = Match.peek(match)
    pick(view, match)

    until(fn ->
      {:ok, now} = Match.peek(match)
      now.thought != nil and now.game.turn == :a and now.game.b.color != before.game.b.color
    end)

    assert render(view) =~ "boards"
  end

  test "hard is a new game, and the bot goes first" do
    conn = new_person()
    {:ok, view, _} = live(conn, "/play/takeover")
    match = Match.find_solo(visitor(conn))
    pick(view, match)
    {:ok, before} = Match.peek(match)
    view |> element("button[phx-value-level=hard]") |> render_click()

    until(fn ->
      {:ok, now} = Match.peek(match)
      now.first == :b and now.game.turn == :a and now.thought != nil
    end)

    {:ok, now} = Match.peek(match)
    assert now.game.glass != before.game.glass
    # the same level again changes nothing
    view |> element("button[phx-value-level=hard]") |> render_click()
    assert {:ok, ^now} = Match.peek(match)
  end

  test "the front page has the same game, and it survives leaving" do
    conn = new_person()
    {:ok, home, _} = live(conn, "/")
    match = Match.find_solo(visitor(conn))
    home |> find_live_child("takeover") |> pick(match)
    {:ok, _, html} = live(conn, "/play/takeover")
    assert Match.find_solo(visitor(conn)) == match
    {:ok, now} = Match.peek(match)
    assert html =~ ~s(>#{now.game.a.size}</span>)
  end

  test "looking at a page without connecting starts no game" do
    conn = new_person()
    assert conn |> get("/play/takeover") |> html_response(200) =~ "Takeover"
    assert Match.find_solo(visitor(conn)) == nil
  end

  test "two friends and somebody watching" do
    {:ok, code} = Match.invite("ann")
    match = Match.find(code)
    {:ok, ann, html} = live(person("ann"), "/play/takeover/#{code}")
    assert html =~ "Waiting for your friend"
    refute has_element?(ann, ".picks button:not([disabled])")
    # no moving before the other side is here
    Match.play(match, "ann", hd(Takeover.choices(elem(Match.peek(match), 1).game)))
    assert {:ok, %{game: %{turn: :a}}} = Match.peek(match)

    {:ok, ben, _} = live(person("ben"), "/play/takeover/#{code}")
    {:ok, cat, _} = live(person("cat"), "/play/takeover/#{code}")
    assert render(cat) =~ "watching"
    refute has_element?(ben, ".picks button:not([disabled])")

    pick(ann, match)
    {:ok, %{game: game}} = Match.peek(match)
    assert game.turn == :b
    assert has_element?(ben, ".picks button:not([disabled])")
    refute has_element?(cat, ".picks button:not([disabled])")

    # neither the one who just moved nor the one watching can move for ben
    for who <- ["ann", "cat"], do: Match.play(match, who, hd(Takeover.choices(game)))
    assert {:ok, %{game: ^game}} = Match.peek(match)

    GenServer.stop(ben.pid)
    until(fn -> render(ann) =~ "Your friend has gone" end)
  end

  test "a link to a game that's over says so" do
    {:ok, view, html} = live(new_person(), "/play/takeover/nothere")
    assert html =~ "Finding your game"
    send(view.pid, {:sit, 0})
    assert render(view) =~ "over"
  end

  test "Four Colors: paint, clash, hint, finish" do
    {:ok, view, _} = live(new_person(), "/play/four-colors")
    puzzle = FourColors.new(Date.to_gregorian_days(Date.utc_today()))
    {given, color} = Enum.min(puzzle.given)
    next = Enum.find(puzzle.glass.touching[given], &(not is_map_key(puzzle.given, &1)))

    view |> element(".picks button[phx-value-color=#{color}]") |> render_click()
    view |> element("#four-window-#{next}") |> render_click()
    assert render(view) =~ "match"
    assert view |> element("button", "Hint") |> render_click() =~ "took it off"
    for _ <- 1..28, do: view |> element("button", "Hint") |> render_click()
    assert render(view) =~ "Done in"
  end

  test "Four Colors picks up after a dropped connection, and doesn't trust what it's sent" do
    {:ok, view, _} = live(new_person(), "/play/four-colors")
    puzzle = FourColors.new(7)
    fixed = puzzle.given |> Map.keys() |> hd()

    [one, two] =
      puzzle.glass.panes
      |> Map.keys()
      |> Enum.reject(&is_map_key(puzzle.given, &1))
      |> Enum.take(2)

    painted = "#{one}:red,#{two}:blue,#{fixed}:nope,999:red,x,#{one}:mauve"

    render_change(view, "back", %{
      "seed" => "7",
      "painted" => painted,
      "hints" => "2",
      "started" => "zz"
    })

    assert has_element?(view, "#four-window-#{one}.red")
    assert has_element?(view, "#four-window-#{two}.blue")
    assert has_element?(view, "#four-window-#{fixed}.#{puzzle.given[fixed]}")

    for junk <- [%{"seed" => "-1", "painted" => ""}, %{"seed" => %{}, "painted" => []}, %{}],
        do: render_change(view, "back", junk)

    render_click(view, "paint", %{"pane" => "abc"})
    assert has_element?(view, "#four-window-#{one}.red")
  end

  test "the list of games" do
    assert build_conn() |> get("/play") |> html_response(200) =~ "Four Colors"
  end
end
