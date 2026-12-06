defmodule Wheretoplay.Navigator.Changes.StartAssessments do
  @moduledoc """
  Gives a new market opportunity its two assessments, one for each stage.
  """
  use Ash.Resource.Change

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Stage

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn _changeset, opportunity ->
      for stage <- Stage.values() do
        Navigator.start_assessment!(%{opportunity_id: opportunity.id, stage: stage})
      end

      {:ok, opportunity}
    end)
  end
end
