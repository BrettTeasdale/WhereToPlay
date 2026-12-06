defmodule Wheretoplay.Navigator.Changes.TakePreliminaryRatings do
  @moduledoc """
  Copies every rating of an opportunity's preliminary assessment onto the
  assessment being changed.
  """
  use Ash.Resource.Change

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Assessment

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.before_action(changeset, fn changeset ->
      preliminary = Navigator.get_assessment!(changeset.data.opportunity_id, :preliminary)

      Ash.Changeset.force_change_attributes(
        changeset,
        Map.take(preliminary, Assessment.ratings())
      )
    end)
  end
end
