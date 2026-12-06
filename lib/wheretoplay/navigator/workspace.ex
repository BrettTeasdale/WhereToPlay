defmodule Wheretoplay.Navigator.Workspace do
  @moduledoc """
  A project laid out the way the worksheets show it.

  `applications` holds each application with its customers as rows in reading
  order, segments following the customer they narrow. `entries` holds the
  Market Opportunity Set: each opportunity with the application and customer
  that make it up, a number that stays the same on every page, and its
  assessments by stage. `current` is the assessment the opportunity stands on
  and `quadrant` where that one places it on the Attractiveness Map.
  """

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Attractiveness

  defstruct [:project, :abilities, :applications, :entries]

  @doc "Reads the project and lays it out. Raises when there is no such project."
  def load!(project_id) do
    project = Navigator.get_workspace!(project_id)
    opportunities = Map.new(project.opportunities, &{&1.customer_id, &1})

    applications =
      for application <- project.applications do
        %{application: application, rows: rows(application.customers)}
      end

    entries =
      for %{application: application, rows: rows} <- applications,
          row <- rows,
          opportunity = opportunities[row.customer.id] do
        assessments = Map.new(opportunity.assessments, &{&1.stage, &1})
        current = Attractiveness.current(assessments)

        %{
          opportunity: opportunity,
          application: application,
          customer: row.customer,
          customer_path: row.path,
          assessments: assessments,
          current: current,
          quadrant: Attractiveness.quadrant(current)
        }
      end
      |> Enum.sort_by(&{&1.opportunity.inserted_at, &1.opportunity.id}, fn {at_a, id_a},
                                                                           {at_b, id_b} ->
        case DateTime.compare(at_a, at_b) do
          :eq -> id_a <= id_b
          order -> order == :lt
        end
      end)
      |> Enum.with_index(1)
      |> Enum.map(fn {entry, number} -> Map.put(entry, :number, number) end)

    %__MODULE__{
      project: project,
      abilities: project.abilities,
      applications: applications,
      entries: entries
    }
  end

  @doc "The entry for a customer, or nil when the customer is not in the set."
  def entry_for_customer(%__MODULE__{entries: entries}, customer_id),
    do: Enum.find(entries, &(&1.customer.id == customer_id))

  @doc "The entry for an opportunity id, or nil."
  def entry(%__MODULE__{entries: entries}, opportunity_id),
    do: Enum.find(entries, &(&1.opportunity.id == opportunity_id))

  @doc "The entry of the primary market opportunity, or nil while none is chosen."
  def primary(%__MODULE__{entries: entries}), do: Enum.find(entries, & &1.opportunity.primary)

  @doc "How many customers sit beneath the given one, at any depth."
  def segment_count(%__MODULE__{applications: applications}, customer_id) do
    applications
    |> Enum.flat_map(& &1.rows)
    |> Enum.count(&(customer_id in &1.ancestor_ids))
  end

  # Customers depth first, each with its depth, the names leading down to it
  # and the ids above it.
  defp rows(customers) do
    by_parent = Enum.group_by(customers, & &1.parent_id)
    descend(by_parent, nil, 0, [], [])
  end

  defp descend(by_parent, parent_id, depth, names, ancestor_ids) do
    Enum.flat_map(Map.get(by_parent, parent_id, []), fn customer ->
      path = names ++ [customer.name]

      [%{customer: customer, depth: depth, path: path, ancestor_ids: ancestor_ids}] ++
        descend(by_parent, customer.id, depth + 1, path, [customer.id | ancestor_ids])
    end)
  end
end
