defmodule LiveviewPortfoliioWeb.Layouts do
  @moduledoc "The page around every page, and the pieces they share."
  use LiveviewPortfoliioWeb, :html

  embed_templates "layouts/*"

  attr :class, :string, default: nil

  @doc "The logo in one color. The wide window on the front page is `HomeLive`'s."
  def mark(assigns) do
    ~H"""
    <svg class={["mark", @class]} viewBox="0 0 2073 2020" aria-hidden="true">
      <path
        fill="currentColor"
        fill-rule="evenodd"
        d="M0 0H2073V2020H0ZM163 131V1888H235V1100A213 213 0 0 1 235 888V131ZM308 131V815A213 213 0 0 1 377 789V131ZM453 131V789A213 213 0 0 1 518 813V131ZM593 131V881A213 213 0 0 1 593 1119V1888H662V131ZM308 1183V1888H377V1209A213 213 0 0 1 308 1183ZM453 1209V1888H518V1185A213 213 0 0 1 453 1209ZM792 131V827L1488 131ZM1660 131L792 1000L1682 1888H1904L1012 998L1878 131ZM1945 237L1185 997L1945 1757ZM792 1172V1888H1508ZM415 900A100 100 0 1 0 415 1100A100 100 0 1 0 415 900Z"
      />
      <circle cx="1712" cy="998" r="212" fill="currentColor" />
    </svg>
    """
  end

  slot :inner_block, required: true

  def page(assigns) do
    ~H"""
    <a class="skip" href="#main">Skip to the page</a>
    <header class="top">
      <.link navigate={~p"/"} class="home" aria-label="Kash Somani, front page"><.mark /></.link>
      <nav aria-label="Pages">
        <a href="/#oonee">OONEE</a>
        <a href="/#work">Work</a>
        <.link navigate={~p"/play"}>Play</.link>
        <.link navigate={~p"/blog"}>Blog</.link>
        <a href="/#about">About</a>
      </nav>
    </header>
    <main id="main">{render_slot(@inner_block)}</main>
    <footer class="end" id="contact">
      <h2>Say hello</h2>
      <a class="mail" href="mailto:kash@kashsomani.com">kash@kashsomani.com</a>
      <p>
        <a href="https://www.linkedin.com/in/kashsomani">LinkedIn</a>
        <a href="https://github.com/kashsomani">GitHub</a>
        <a href="https://oonee.io">OONEE</a>
      </p>
      <small>© {Date.utc_today().year} Kash Somani. Made with Elixir and Phoenix LiveView.</small>
    </footer>
    """
  end
end
