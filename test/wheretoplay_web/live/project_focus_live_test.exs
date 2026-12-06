defmodule WheretoplayWeb.ProjectFocusLiveTest do
  use WheretoplayWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import Wheretoplay.Fixtures

  alias Wheretoplay.Navigator

  defp choose(view, control, opportunity, choice) do
    view
    |> element("##{control}-#{opportunity.id} button[phx-value-choice=#{choice}]")
    |> render_click()
  end

  test "with nothing in the set there is nothing to choose from", %{conn: conn} do
    {project, []} = project_with_set([])
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    assert has_element?(view, "#empty-focus")
  end

  test "the most attractive opportunity is offered first as the primary", %{conn: conn} do
    {project, [dull, bright]} = project_with_set(["Power plants", "Mines"])
    rate!(dull, %{overall_potential: :low, overall_challenge: :high})
    rate!(bright, %{overall_potential: :high, overall_challenge: :low})

    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    assert has_element?(view, "#primary-picker li:first-child #make-primary-#{bright.id}")
    refute has_element?(view, "#options")

    view |> element("#make-primary-#{bright.id}") |> render_click()

    assert has_element?(view, "#primary-chosen", "Mines")
    assert has_element?(view, "#pin-primary")
    assert has_element?(view, "#option-#{dull.id}")
    refute has_element?(view, "#option-#{bright.id}")
    assert has_element?(view, "#check-primary[data-done=true]")
    assert has_element?(view, "#step-focus", "Primary chosen")
  end

  test "customer research reorders what is offered as the primary", %{conn: conn} do
    {project, [first, second]} = project_with_set(["Power plants", "Mines"])
    rate!(first, %{overall_potential: :high, overall_challenge: :low})
    rate!(second, %{overall_potential: :mid, overall_challenge: :low})
    rate!(first, :researched, %{overall_potential: :low, overall_challenge: :high})

    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    assert has_element?(view, "#primary-picker li:first-child #make-primary-#{second.id}")
    assert has_element?(view, "#primary-picker li:last-child", "Questionable")
  end

  test "an option kept open as a backup is pinned on the backup side of the board", %{conn: conn} do
    {project, [primary, option]} = project_with_set(["Power plants", "Mines"])
    Navigator.make_primary!(primary)
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    choose(view, "product-relatedness", option, "high")
    choose(view, "market-relatedness", option, "low")
    choose(view, "decision", option, "keep_open")

    assert %{product_relatedness: :high, market_relatedness: :low, decision: :keep_open} =
             Navigator.get_opportunity!(option.id)

    refute has_element?(view, "#dartboard [id^=pin-left]")
    assert has_element?(view, "#check-backup[data-done=false]")

    view |> element("#backup-#{option.id}") |> render_click()

    assert has_element?(view, "#pin-left-#{option.id}[data-decision=keep_open]")
    refute has_element?(view, "#pin-right-#{option.id}")
    assert has_element?(view, "#check-backup[data-done=true]")
    assert has_element?(view, "#check-growth[data-done=false]")

    view |> element("#growth-#{option.id}") |> render_click()
    assert has_element?(view, "#pin-right-#{option.id}")
    assert has_element?(view, "#check-growth[data-done=true]")
  end

  test "an option placed in storage is listed beneath the board", %{conn: conn} do
    {project, [primary, option]} = project_with_set(["Power plants", "Mines"])
    Navigator.make_primary!(primary)
    Navigator.assess_opportunity!(option, %{growth: true})
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    choose(view, "decision", option, "storage")

    assert has_element?(view, "#storage")
    refute has_element?(view, "#pin-right-#{option.id}")
    assert has_element?(view, "#check-growth[data-done=false]")
  end

  test "choosing a different primary says what it clears, and clears it", %{conn: conn} do
    {project, [first, second, third]} = project_with_set(["Power plants", "Mines", "Ships"])
    Navigator.make_primary!(first)
    Navigator.assess_opportunity!(third, %{backup: true, decision: :keep_open})
    {:ok, view, _html} = live(conn, ~p"/projects/#{project.id}/focus")

    refute has_element?(view, "#primary-picker")
    view |> element("#choose-again") |> render_click()

    button = element(view, "#make-primary-#{second.id}")
    assert render(button) =~ "clears them"
    render_click(button)

    refute has_element?(view, "#primary-picker")
    assert has_element?(view, "#primary-chosen", "Mines")
    assert %{backup: false, decision: nil} = Navigator.get_opportunity!(third.id)
    assert %{primary: false} = Navigator.get_opportunity!(first.id)
  end
end
