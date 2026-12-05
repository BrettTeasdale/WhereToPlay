defmodule WheretoplayWeb.ProjectSetLiveTest do
  use WheretoplayWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import Wheretoplay.Fixtures

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Workspace

  setup %{conn: conn} do
    project = Navigator.create_project!(%{name: "Drones"})
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}")
    %{project: project, view: view}
  end

  test "the project is renamed from the header", %{project: project, view: view} do
    view
    |> element("form[phx-change=save_project]")
    |> render_change(%{name: "Caged drones", description: "For tight places"})

    assert %{name: "Caged drones", description: "For tight places"} =
             Navigator.get_project!(project.id)
  end

  test "an emptied project name is turned down", %{project: project, view: view} do
    html =
      view
      |> element("form[phx-change=save_project]")
      |> render_change(%{name: "", description: ""})

    assert html =~ "Name cannot be left empty."
    assert Navigator.get_project!(project.id).name == "Drones"
  end

  test "abilities are added, described and deleted", %{project: project, view: view} do
    view |> form("#new-ability", name: "Collision tolerance") |> render_submit()
    [ability] = Workspace.load!(project.id).abilities
    assert has_element?(view, "#ability-#{ability.id}")

    view
    |> element("#ability-#{ability.id} form")
    |> render_change(%{
      ability_id: ability.id,
      name: "Collision tolerance",
      properties: "Bounces\nKeeps flying"
    })

    assert [%{properties: "Bounces\nKeeps flying"}] = Workspace.load!(project.id).abilities

    view |> element("#ability-#{ability.id} button[phx-click=delete_ability]") |> render_click()
    refute has_element?(view, "#ability-#{ability.id}")
  end

  test "a customer, narrowed to a segment, goes into the set and comes out again", %{
    project: project,
    view: view
  } do
    view |> form("#new-application", name: "Inspection") |> render_submit()
    [%{application: application}] = Workspace.load!(project.id).applications

    view |> form("#new-customer-#{application.id}", name: "Power plants") |> render_submit()
    [%{rows: [%{customer: customer}]}] = Workspace.load!(project.id).applications

    refute has_element?(view, "#new-segment")
    view |> element("#segment-#{customer.id}") |> render_click()
    view |> form("#new-segment", name: "Nuclear") |> render_submit()

    [%{rows: [_, %{customer: segment, depth: 1, path: ["Power plants", "Nuclear"]}]}] =
      Workspace.load!(project.id).applications

    assert has_element?(view, "#empty-set")
    view |> element("#set-toggle-#{segment.id}") |> render_click()

    [entry] = Workspace.load!(project.id).entries
    assert entry.customer.id == segment.id
    assert has_element?(view, "#set-entry-#{entry.opportunity.id}", "Nuclear")
    assert has_element?(view, "#set-toggle-#{segment.id}[aria-pressed=true]")
    assert has_element?(view, "#step-set", "1 opportunity in the set")

    view |> element("#set-toggle-#{segment.id}") |> render_click()
    assert Workspace.load!(project.id).entries == []
    assert has_element?(view, "#empty-set")
  end

  test "the segment field closes only for the customer it was opened for", %{conn: conn} do
    {project, [first, second]} = project_with_set(["Power plants", "Mines"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}")

    view |> element("#segment-#{first.customer_id}") |> render_click()
    render_hook(view, "cancel_segment", %{"id" => second.customer_id})
    assert has_element?(view, "#new-segment")

    render_hook(view, "cancel_segment", %{"id" => first.customer_id})
    refute has_element?(view, "#new-segment")
  end

  test "deleting an application says what goes with it", %{conn: conn} do
    {project, [_opportunity]} = project_with_set(["Power plants"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}")
    [%{application: application}] = Workspace.load!(project.id).applications

    button = element(view, "#application-#{application.id} button[phx-click=delete_application]")
    assert render(button) =~ "1 of them is in the Market Opportunity Set"

    render_click(button)
    assert %{applications: [], entries: []} = Workspace.load!(project.id)
  end
end
