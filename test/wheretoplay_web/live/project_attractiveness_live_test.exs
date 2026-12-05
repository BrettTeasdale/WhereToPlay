defmodule WheretoplayWeb.ProjectAttractivenessLiveTest do
  use WheretoplayWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import Wheretoplay.Fixtures

  alias Wheretoplay.Navigator

  defp rate(view, factor, rating) do
    view |> element("#rating-#{factor} button[phx-value-choice=#{rating}]") |> render_click()
  end

  test "with nothing in the set there is nothing to evaluate", %{conn: conn} do
    {project, []} = project_with_set([])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")

    assert has_element?(view, "#empty-attractiveness")
  end

  test "rating all six factors places the opportunity on the map", %{conn: conn} do
    {project, [opportunity]} = project_with_set(["Power plants"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")

    refute has_element?(view, "#map-marker-#{opportunity.id}")
    assert has_element?(view, "#pick-#{opportunity.id}", "0 of 6 rated")

    for factor <- ~w(compelling_reason market_volume economic_viability) do
      rate(view, factor, "super_high")
    end

    refute has_element?(view, "#map-marker-#{opportunity.id}")

    rate(view, "implementation_obstacles", "low")
    rate(view, "time_to_revenue", "mid")
    rate(view, "external_risks", "low")

    assert has_element?(view, "#cell-super_high-low #map-marker-#{opportunity.id}")
    assert has_element?(view, "#pick-#{opportunity.id}", "Gold mine")
    assert has_element?(view, "#step-attractiveness", "1 of 1 on the map")
  end

  test "choosing a rating again takes it back", %{conn: conn} do
    {project, [opportunity]} = project_with_set(["Power plants"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")

    rate(view, "market_volume", "high")
    assert Navigator.get_opportunity!(opportunity.id).market_volume == :high
    assert has_element?(view, "#rating-market_volume button[aria-pressed=true]", "High")

    rate(view, "market_volume", "high")
    assert Navigator.get_opportunity!(opportunity.id).market_volume == nil
  end

  test "an overall rating set by hand moves the opportunity until it follows the factors again",
       %{conn: conn} do
    {project, [opportunity]} = project_with_set(["Power plants"])

    Navigator.rate_opportunity!(opportunity, %{
      compelling_reason: :high,
      market_volume: :high,
      economic_viability: :high,
      implementation_obstacles: :low,
      time_to_revenue: :low,
      external_risks: :low
    })

    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")
    assert has_element?(view, "#cell-high-low #map-marker-#{opportunity.id}")

    view
    |> element("#rating-overall-challenge button[phx-value-choice=super_high]")
    |> render_click()

    assert has_element?(view, "#cell-high-super_high #map-marker-#{opportunity.id}")
    assert has_element?(view, "#pick-#{opportunity.id}", "Moon shot")

    view |> element("#follow-challenge") |> render_click()
    assert has_element?(view, "#cell-high-low #map-marker-#{opportunity.id}")
    refute has_element?(view, "#follow-challenge")
  end

  test "notes are kept with the factor of the opportunity being evaluated", %{conn: conn} do
    {project, [_first, second]} = project_with_set(["Power plants", "Mines"])

    {:ok, view, _html} =
      live(conn, ~p"/projects/#{project.id}/attractiveness?#{[o: second.id]}")

    assert has_element?(view, "#evaluation-#{second.id}")

    view
    |> element("#notes-form-time_to_revenue-#{second.id}")
    |> render_change(%{field: "time_to_revenue", notes: "Two-year sales cycles"})

    assert Navigator.get_opportunity!(second.id).time_to_revenue_notes == "Two-year sales cycles"
  end

  test "the list moves from one opportunity to another", %{conn: conn} do
    {project, [first, second]} = project_with_set(["Power plants", "Mines"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")
    assert has_element?(view, "#evaluation-#{first.id}")

    view |> element("#pick-#{second.id}") |> render_click()

    assert has_element?(view, "#evaluation-#{second.id}")
    assert_patched(view, ~p"/projects/#{project.id}/attractiveness?#{[o: second.id]}")
  end
end
