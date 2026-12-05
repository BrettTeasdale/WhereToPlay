defmodule Wheretoplay.Navigator.Changes.TakeProjectFromCustomer do
  @moduledoc """
  Gives a new market opportunity the project its customer belongs to.
  """
  use Ash.Resource.Change

  alias Wheretoplay.Navigator

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.before_action(changeset, fn changeset ->
      customer_id = Ash.Changeset.get_attribute(changeset, :customer_id)

      case Navigator.get_customer(customer_id, load: [:application]) do
        {:ok, customer} ->
          Ash.Changeset.force_change_attribute(
            changeset,
            :project_id,
            customer.application.project_id
          )

        {:error, _} ->
          Ash.Changeset.add_error(changeset, field: :customer_id, message: "does not exist")
      end
    end)
  end
end
