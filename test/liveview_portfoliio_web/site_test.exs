defmodule LiveviewPortfoliioWeb.SiteTest do
  use LiveviewPortfoliioWeb.ConnCase
  import Phoenix.LiveViewTest
  alias LiveviewPortfoliio.{Blog, Window}

  test "the front page", %{conn: conn} do
    html = conn |> get("/") |> html_response(200)
    assert html =~ "Kash Somani"
    assert html =~ "OONEE"
  end

  test "a click changes a pane for everyone", %{conn: conn} do
    {:ok, one, _} = live(conn, "/")
    {:ok, two, _} = live(conn, "/")
    before = Window.glass()["sun"]
    assert has_element?(two, "#pane-sun.#{before}")

    one |> element("#pane-sun") |> render_click()
    later = Window.glass()["sun"]
    assert later != before
    assert has_element?(one, "#pane-sun.#{later}")
    assert has_element?(two, "#pane-sun.#{later}")
  end

  test "only Enter and Space turn a pane from the keyboard", %{conn: conn} do
    {:ok, view, _} = live(conn, "/")
    before = Window.glass()["top"]
    view |> element("#pane-top") |> render_keydown(%{"key" => "Tab"})
    assert Window.glass()["top"] == before
    view |> element("#pane-top") |> render_keydown(%{"key" => "Enter"})
    assert Window.glass()["top"] != before
  end

  test "a made-up pane does nothing", %{conn: conn} do
    {:ok, view, _} = live(conn, "/")
    before = Window.glass()
    render_click(view, "turn", %{"pane" => "nope"})
    render_click(view, "turn", %{"pane" => %{"a" => 1}})
    assert Window.glass() == before
  end

  test "the newest change wins when servers disagree" do
    now = System.system_time(:microsecond) + 1_000_000
    send(Window, {:changed, %{"low" => {"red", now}}})
    send(Window, {:changed, %{"low" => {"green", now - 1}}})
    assert Window.glass()["low"] == "red"
  end

  test "drafts stay out, published posts open", %{conn: conn} do
    assert Enum.all?(Blog.posts(), &(not &1.draft))
    assert conn |> get("/blog") |> html_response(200) =~ "Blog"
    for post <- Blog.posts(), do: assert(conn |> get("/blog/#{post.slug}") |> html_response(200))
    assert_error_sent 404, fn -> get(conn, "/blog/nope") end

    Application.put_env(:liveview_portfoliio, :show_drafts, true)
    on_exit(fn -> Application.delete_env(:liveview_portfoliio, :show_drafts) end)
    assert Blog.posts() != []

    for post <- Blog.posts(),
        do: assert(conn |> get("/blog/#{post.slug}") |> html_response(200) =~ post.title)
  end

  test "old addresses still lead somewhere", %{conn: conn} do
    assert conn |> get("/about-me") |> redirected_to(301) == "/#about"
    assert conn |> get("/work") |> redirected_to(301) == "/#work"
  end
end
