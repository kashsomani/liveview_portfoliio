defmodule LiveviewPortfoliioWeb.MovedController do
  use LiveviewPortfoliioWeb, :controller

  def about(conn, _), do: conn |> put_status(301) |> redirect(to: "/#about")
  def work(conn, _), do: conn |> put_status(301) |> redirect(to: "/#work")
end
