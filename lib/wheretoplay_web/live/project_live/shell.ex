defmodule WheretoplayWeb.ProjectLive.Shell do
  @moduledoc """
  What the three project pages have in common: reading the project when the
  page opens, renaming it from the header, and telling the user when a change
  was turned down.
  """
  use WheretoplayWeb, :verified_routes

  import Phoenix.Component, only: [assign: 2, assign: 3, update: 3]
  import Phoenix.LiveView

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Workspace

  @doc """
  Reads the project named in the address into `workspace`, and takes care of
  the name and description fields in the header.
  """
  def on_mount(:default, %{"id" => id}, _session, socket) do
    socket =
      socket
      |> assign(workspace: Workspace.load!(id), rev: 0)
      |> attach_hook(:project_header, :handle_event, &handle_header_event/3)

    {:cont, socket}
  end

  defp handle_header_event("save_project", params, socket) do
    project = socket.assigns.workspace.project

    result =
      Navigator.update_project(project, %{
        name: params["name"],
        description: params["description"]
      })

    {:halt, after_change(socket, result)}
  end

  defp handle_header_event(_event, _params, socket), do: {:cont, socket}

  @doc "Reads the project again."
  def reload(socket),
    do: assign(socket, :workspace, Workspace.load!(socket.assigns.workspace.project.id))

  @doc """
  Shows the outcome of a change: the project as it now stands, or the reason
  the change was turned down with every field put back to what is stored.
  """
  def after_change(socket, :ok), do: reload(socket)
  def after_change(socket, {:ok, _record}), do: reload(socket)

  def after_change(socket, {:error, error}) do
    socket
    |> put_flash(:error, error_text(error))
    |> update(:rev, &(&1 + 1))
    |> reload()
  end

  @doc "Asks the browser to empty a form, keeping the cursor where it is."
  def reset_form(socket, form_id), do: push_event(socket, "reset-form", %{id: form_id})

  defp error_text(error) do
    error
    |> Ash.Error.to_error_class()
    |> Map.get(:errors, [])
    |> Enum.map_join(" ", fn
      %Ash.Error.Changes.Required{field: field} ->
        "#{field_name(field)} cannot be left empty."

      %{field: field, message: message} = error when is_atom(field) and not is_nil(field) ->
        "#{field_name(field)} #{interpolate(message, error)}."

      error ->
        Exception.message(error)
    end)
    |> case do
      "" -> "That change could not be saved."
      text -> text
    end
  end

  defp field_name(field),
    do: field |> to_string() |> String.replace("_", " ") |> String.capitalize()

  defp interpolate(message, error) do
    vars = Map.get(error, :vars, [])

    Enum.reduce(vars, message, fn {key, value}, message ->
      String.replace(message, "%{#{key}}", to_string(value))
    end)
  end
end
