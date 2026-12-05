defmodule Wheretoplay.Navigator.Changes.TakeApplicationFromParent do
  @moduledoc """
  Gives a new segment the application of the customer it narrows.
  """
  use Ash.Resource.Change

  alias Wheretoplay.Navigator

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.before_action(changeset, fn changeset ->
      parent_id = Ash.Changeset.get_attribute(changeset, :parent_id)

      case Navigator.get_customer(parent_id) do
        {:ok, parent} ->
          Ash.Changeset.force_change_attribute(changeset, :application_id, parent.application_id)

        {:error, _} ->
          Ash.Changeset.add_error(changeset, field: :parent_id, message: "does not exist")
      end
    end)
  end
end
