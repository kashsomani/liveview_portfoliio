defmodule LiveviewPortfoliioWeb.BlogLive do
  use LiveviewPortfoliioWeb, :live_view
  alias LiveviewPortfoliio.Blog

  defmodule NotFound do
    defexception message: "no such post", plug_status: 404
  end

  @impl true
  def mount(params, _session, socket), do: {:ok, show(socket, socket.assigns.live_action, params)}

  defp show(socket, :index, _),
    do:
      assign(socket,
        page_title: "Blog",
        description: "Notes on building OONEE, and on work.",
        posts: Blog.posts()
      )

  defp show(socket, :show, %{"slug" => slug}) do
    post = Blog.get(slug) || raise NotFound
    assign(socket, page_title: post.title, description: post.summary, post: post)
  end

  attr :posts, :list, required: true

  def list(assigns) do
    ~H"""
    <ul class="post-list">
      <li :for={post <- @posts}>
        <.link navigate={~p"/blog/#{post.slug}"}>
          <h3>{post.title}</h3>
          <p>{post.summary}</p>
          <.when_ post={post} />
        </.link>
      </li>
    </ul>
    """
  end

  defp when_(assigns) do
    ~H"""
    <small>
      <time datetime={Date.to_iso8601(@post.date)}>{Calendar.strftime(@post.date, "%B %-d, %Y")}</time>, {@post.minutes} min read<b :if={
        @post.draft
      }>Draft</b>
    </small>
    """
  end

  @impl true
  def render(%{live_action: :index} = assigns) do
    ~H"""
    <Layouts.page>
      <section class="posts blog">
        <h1>Blog</h1>
        <.list :if={@posts != []} posts={@posts} />
        <p :if={@posts == []}>Nothing here yet. Soon.</p>
      </section>
    </Layouts.page>
    """
  end

  def render(assigns) do
    ~H"""
    <Layouts.page>
      <article class="post">
        <header>
          <h1>{@post.title}</h1>
          <.when_ post={@post} />
        </header>
        <div class="prose">{Phoenix.HTML.raw(@post.html)}</div>
        <.link class="more" navigate={~p"/blog"}>All posts</.link>
      </article>
    </Layouts.page>
    """
  end
end
