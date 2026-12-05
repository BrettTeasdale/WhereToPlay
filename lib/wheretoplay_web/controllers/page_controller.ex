defmodule WheretoplayWeb.PageController do
  use WheretoplayWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
