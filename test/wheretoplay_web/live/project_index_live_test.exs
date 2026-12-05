defmodule WheretoplayWeb.ProjectIndexLiveTest do
  use WheretoplayWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Wheretoplay.Navigator

  test "starting a project opens its first worksheet", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#no-projects")

    view
    |> form("#new-project-form", project: %{name: "Drones", description: "Caged ones"})
    |> render_submit()

    [project] = Navigator.list_projects!()
    assert project.description == "Caged ones"
    assert_redirect(view, ~p"/projects/#{project.id}")
  end

  test "a project needs a name", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html = view |> form("#new-project-form", project: %{name: ""}) |> render_submit()

    assert html =~ "is required"
    assert Navigator.list_projects!() == []
  end

  test "deleting a project takes it off the list", %{conn: conn} do
    project = Navigator.create_project!(%{name: "Drones"})
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#project-#{project.id}")

    view |> element("#delete-project-#{project.id}") |> render_click()

    refute has_element?(view, "#project-#{project.id}")
    assert Navigator.list_projects!() == []
  end

  test "an address for a project that is gone is not found", %{conn: conn} do
    assert_error_sent 404, fn -> get(conn, ~p"/projects/#{Ash.UUIDv7.generate()}") end
  end
end
