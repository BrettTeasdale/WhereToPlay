defmodule Wheretoplay.NavigatorTest do
  use Wheretoplay.DataCase, async: false

  import Wheretoplay.Fixtures

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Workspace

  defp assessment(opportunity, stage),
    do: Navigator.get_assessment!(opportunity.id, stage, load: [:potential, :challenge])

  defp project_with_opportunities(names) do
    {project, opportunities} = project_with_set(names)
    [application] = Navigator.get_workspace!(project.id).applications
    {project, application, opportunities}
  end

  describe "the opportunity set" do
    test "a segment takes the application of the customer it narrows" do
      {_project, application, _} = project_with_opportunities([])
      customer = Navigator.create_customer!(%{name: "Utilities", application_id: application.id})

      segment = Navigator.create_segment!(%{name: "Water utilities", parent_id: customer.id})

      assert segment.application_id == application.id
      assert segment.parent_id == customer.id
    end

    test "an opportunity takes its project from its customer" do
      {project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      assert opportunity.project_id == project.id
    end

    test "a customer goes into the set once" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      assert {:error, %Ash.Error.Invalid{}} = Navigator.add_to_set(opportunity.customer_id)
    end

    test "deleting a customer takes its segments and their opportunities with it" do
      {project, application, _} = project_with_opportunities([])
      customer = Navigator.create_customer!(%{name: "Utilities", application_id: application.id})
      segment = Navigator.create_segment!(%{name: "Water utilities", parent_id: customer.id})
      Navigator.add_to_set!(segment.id)

      Navigator.delete_customer!(customer)

      workspace = Navigator.get_workspace!(project.id)
      assert workspace.opportunities == []
      assert Enum.flat_map(workspace.applications, & &1.customers) == []
    end

    test "deleting a project takes everything in it" do
      {project, _application, [opportunity]} = project_with_opportunities(["Utilities"])
      Navigator.create_ability!(%{name: "Collision tolerance", project_id: project.id})

      Navigator.delete_project!(project)

      assert {:error, _} = Navigator.get_opportunity(opportunity.id)
    end
  end

  describe "overall ratings" do
    test "follow the three factors once all are rated" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      rate!(opportunity, %{compelling_reason: :high, market_volume: :high})
      assert %{potential: nil} = assessment(opportunity, :preliminary)

      rate!(opportunity, %{economic_viability: :mid})
      assert %{potential: :high, challenge: nil} = assessment(opportunity, :preliminary)
    end

    test "can be set by hand, against what the factors say" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      rate!(opportunity, %{
        implementation_obstacles: :low,
        time_to_revenue: :low,
        external_risks: :low,
        overall_challenge: :super_high
      })

      assert %{challenge: :super_high} = assessment(opportunity, :preliminary)
    end
  end

  describe "the two assessments" do
    test "an opportunity has both from the moment it enters the set" do
      {project, _application, [_opportunity]} = project_with_opportunities(["Utilities"])

      assert [%{assessments: assessments}] = Navigator.get_workspace!(project.id).opportunities
      assert Enum.sort(Enum.map(assessments, & &1.stage)) == [:preliminary, :researched]
    end

    test "are rated apart" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      rate!(opportunity, :preliminary, %{market_volume: :high, market_volume_notes: "Analysts"})
      rate!(opportunity, :researched, %{market_volume: :low})

      assert %{market_volume: :high, market_volume_notes: "Analysts"} =
               assessment(opportunity, :preliminary)

      assert %{market_volume: :low, market_volume_notes: nil} =
               assessment(opportunity, :researched)
    end

    test "the one after customer research can start from the preliminary ratings" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      rate!(opportunity, %{
        compelling_reason: :high,
        compelling_reason_notes: "Regulation is coming",
        overall_potential: :super_high
      })

      opportunity |> assessment(:researched) |> Navigator.start_from_preliminary!()

      assert %{
               compelling_reason: :high,
               compelling_reason_notes: nil,
               overall_potential: :super_high
             } = assessment(opportunity, :researched)
    end

    test "the preliminary one has nothing to start from" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      assert {:error, %Ash.Error.Invalid{}} =
               opportunity |> assessment(:preliminary) |> Navigator.start_from_preliminary()
    end

    test "an opportunity stands on the one after research once that is on the map" do
      {project, _application, [opportunity]} = project_with_opportunities(["Utilities"])
      entry = fn -> hd(Workspace.load!(project.id).entries) end

      rate!(opportunity, :preliminary, %{overall_potential: :high, overall_challenge: :low})
      rate!(opportunity, :researched, %{overall_potential: :low})
      assert %{quadrant: :gold_mine, current: %{stage: :preliminary}} = entry.()

      rate!(opportunity, :researched, %{overall_challenge: :high})
      assert %{quadrant: :questionable, current: %{stage: :researched}} = entry.()
    end

    test "leave the set with their opportunity" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])

      Navigator.remove_from_set!(opportunity)

      assert {:error, _} = Navigator.get_assessment(opportunity.id, :preliminary)
    end
  end

  describe "the primary market opportunity" do
    test "there is one at a time, and choosing another clears worksheet 3 for the rest" do
      {project, _application, [first, second, third]} =
        project_with_opportunities(["Utilities", "Mines", "Shipping"])

      Navigator.make_primary!(first)

      Navigator.assess_opportunity!(third, %{
        product_relatedness: :high,
        market_relatedness: :low,
        backup: true,
        decision: :keep_open
      })

      Navigator.make_primary!(second)

      by_id = Map.new(Navigator.get_workspace!(project.id).opportunities, &{&1.id, &1})
      refute by_id[first.id].primary
      assert by_id[second.id].primary

      assert %{product_relatedness: nil, market_relatedness: nil, backup: false, decision: nil} =
               by_id[third.id]
    end

    test "is not assessed against itself" do
      {_project, _application, [opportunity]} = project_with_opportunities(["Utilities"])
      primary = Navigator.make_primary!(opportunity)

      assert {:error, %Ash.Error.Invalid{}} =
               Navigator.assess_opportunity(primary, %{decision: :keep_open})
    end

    test "leaving the set clears worksheet 3 for the rest" do
      {project, _application, [first, second]} =
        project_with_opportunities(["Utilities", "Mines"])

      primary = Navigator.make_primary!(first)
      Navigator.assess_opportunity!(second, %{growth: true, decision: :pursue_now})

      Navigator.remove_from_set!(primary)

      assert [%{growth: false, decision: nil}] =
               Navigator.get_workspace!(project.id).opportunities
    end

    test "another opportunity leaving the set changes nothing" do
      {project, _application, [first, second, third]} =
        project_with_opportunities(["Utilities", "Mines", "Shipping"])

      Navigator.make_primary!(first)
      Navigator.assess_opportunity!(second, %{growth: true, decision: :pursue_now})

      Navigator.remove_from_set!(third)

      assert [%{primary: true}, %{growth: true, decision: :pursue_now}] =
               Navigator.get_workspace!(project.id).opportunities
    end
  end

  test "projects are listed newest first with their counts" do
    {older, _application, [opportunity, _]} = project_with_opportunities(["Utilities", "Mines"])
    Navigator.make_primary!(opportunity)
    newer = Navigator.create_project!(%{name: "Sensors"})

    assert [listed_newer, listed_older] = Navigator.list_projects!()
    assert listed_newer.id == newer.id
    assert %{opportunity_count: 0, primary_chosen: false} = listed_newer
    assert listed_older.id == older.id
    assert %{application_count: 1, opportunity_count: 2, primary_chosen: true} = listed_older
  end
end
