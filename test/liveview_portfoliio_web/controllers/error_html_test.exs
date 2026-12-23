defmodule LiveviewPortfoliioWeb.ErrorHTMLTest do
  use LiveviewPortfoliioWeb.ConnCase, async: true

  test "a page that isn't there", %{conn: conn} do
    assert conn |> get("/nope") |> html_response(404) =~ "nothing here"
  end
end
