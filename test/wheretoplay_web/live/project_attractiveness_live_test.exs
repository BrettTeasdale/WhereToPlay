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
    assert has_element?(view, "#step-preliminary", "1 of 1 on the map")
    assert has_element?(view, "#step-researched", "0 of 1 on the map")
  end

  test "choosing a rating again takes it back", %{conn: conn} do
    {project, [opportunity]} = project_with_set(["Power plants"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")

    rate(view, "market_volume", "high")
    assert Navigator.get_assessment!(opportunity.id, :preliminary).market_volume == :high
    assert has_element?(view, "#rating-market_volume button[aria-pressed=true]", "High")

    rate(view, "market_volume", "high")
    assert Navigator.get_assessment!(opportunity.id, :preliminary).market_volume == nil
  end

  test "an overall rating set by hand moves the opportunity until it follows the factors again",
       %{conn: conn} do
    {project, [opportunity]} = project_with_set(["Power plants"])

    rate!(opportunity, %{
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

    assert Navigator.get_assessment!(second.id, :preliminary).time_to_revenue_notes ==
             "Two-year sales cycles"
  end

  test "the list moves from one opportunity to another", %{conn: conn} do
    {project, [first, second]} = project_with_set(["Power plants", "Mines"])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")
    assert has_element?(view, "#evaluation-#{first.id}")

    view |> element("#pick-#{second.id}") |> render_click()

    assert has_element?(view, "#evaluation-#{second.id}")
    assert_patched(view, ~p"/projects/#{project.id}/attractiveness?#{[o: second.id]}")
  end

  describe "after customer research" do
    defp after_research(conn, project, query \\ []) do
      live(conn, ~p"/projects/#{project.id}/attractiveness/after-research?#{query}")
    end

    test "ratings are kept apart from the preliminary ones", %{conn: conn} do
      {project, [opportunity]} = project_with_set(["Power plants"])
      rate!(opportunity, %{market_volume: :high, market_volume_notes: "Analyst reports"})
      {:ok, view, _html} = after_research(conn, project)

      refute has_element?(view, "#rating-market_volume button[aria-pressed=true]")
      assert has_element?(view, "#earlier-market_volume", "Preliminary: High")
      assert has_element?(view, "#earlier-market_volume", "Analyst reports")
      assert has_element?(view, "#earlier-time_to_revenue", "Preliminary: not rated")

      rate(view, "market_volume", "low")

      assert has_element?(view, "#earlier-market_volume", "now lower")
      assert Navigator.get_assessment!(opportunity.id, :researched).market_volume == :low
      assert Navigator.get_assessment!(opportunity.id, :preliminary).market_volume == :high
    end

    test "notes go to the assessment after research", %{conn: conn} do
      {project, [opportunity]} = project_with_set(["Power plants"])
      {:ok, view, _html} = after_research(conn, project)

      view
      |> element("#notes-form-external_risks-#{opportunity.id}")
      |> render_change(%{field: "external_risks", notes: "Three of five named a rival"})

      assert Navigator.get_assessment!(opportunity.id, :researched).external_risks_notes ==
               "Three of five named a rival"

      assert Navigator.get_assessment!(opportunity.id, :preliminary).external_risks_notes == nil
    end

    test "an unrated assessment can start from the preliminary ratings", %{conn: conn} do
      {project, [opportunity, unrated]} = project_with_set(["Power plants", "Mines"])
      rate!(opportunity, %{overall_potential: :high, overall_challenge: :low})

      {:ok, view, _html} = after_research(conn, project, o: unrated.id)
      refute has_element?(view, "#start-from-preliminary")

      {:ok, view, _html} = after_research(conn, project, o: opportunity.id)
      view |> element("#start-from-preliminary-button") |> render_click()

      assert has_element?(view, "#cell-high-low #map-marker-#{opportunity.id}")
      refute has_element?(view, "#start-from-preliminary")
      assert has_element?(view, "#step-researched", "1 of 2 on the map")
    end

    test "the map shows where the preliminary assessment had placed an opportunity",
         %{conn: conn} do
      {project, [opportunity]} = project_with_set(["Power plants"])
      rate!(opportunity, %{overall_potential: :high, overall_challenge: :low})
      {:ok, view, _html} = after_research(conn, project)

      assert has_element?(view, "#cell-high-low #map-preliminary-#{opportunity.id}")
      refute has_element?(view, "#map-marker-#{opportunity.id}")

      rate(view, "overall-potential", "high")
      rate(view, "overall-challenge", "super_high")

      assert has_element?(view, "#cell-high-super_high #map-marker-#{opportunity.id}")
      assert has_element?(view, "#cell-high-low #map-preliminary-#{opportunity.id}")

      rate(view, "overall-challenge", "low")

      assert has_element?(view, "#cell-high-low #map-marker-#{opportunity.id}")
      refute has_element?(view, "#map-preliminary-#{opportunity.id}")
      refute has_element?(view, "#map-legend")
    end

    test "the preliminary page shows nothing of it", %{conn: conn} do
      {project, [opportunity]} = project_with_set(["Power plants"])
      rate!(opportunity, :researched, %{overall_potential: :high, overall_challenge: :low})

      {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/attractiveness")

      refute has_element?(view, "#map-marker-#{opportunity.id}")
      refute has_element?(view, "#earlier-market_volume")
      refute has_element?(view, "#start-from-preliminary")
      assert has_element?(view, "#go-to-researched")
    end
  end
end
