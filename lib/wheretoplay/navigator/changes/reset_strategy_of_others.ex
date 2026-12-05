defmodule Wheretoplay.Navigator.Changes.ResetStrategyOfOthers do
  @moduledoc """
  Clears worksheet 3 for every other opportunity in the project.

  Relatedness, and whether an opportunity suits as a backup or growth option,
  are all judged against the primary market opportunity, so they stop meaning
  anything once the primary changes or leaves the set.

  With `only_when_primary?: true` nothing happens unless the record being
  changed is the primary one.
  """
  use Ash.Resource.Change

  require Ash.Query

  alias Wheretoplay.Navigator.Opportunity

  @impl true
  def change(changeset, opts, _context) do
    Ash.Changeset.before_action(changeset, fn changeset ->
      opportunity = changeset.data

      if opportunity.primary or not Keyword.get(opts, :only_when_primary?, false) do
        Opportunity
        |> Ash.Query.filter(project_id == ^opportunity.project_id and id != ^opportunity.id)
        |> Ash.bulk_update!(:reset_strategy, %{}, strategy: [:atomic, :stream])
      end

      changeset
    end)
  end
end
