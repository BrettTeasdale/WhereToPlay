defmodule WheretoplayWeb.ProjectLive.Index do
  @moduledoc """
  The projects: one for each time the worksheets are worked through.
  """
  use WheretoplayWeb, :live_view

  import WheretoplayWeb.NavigatorComponents

  alias Wheretoplay.Navigator

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(page_title: "Projects", projects: Navigator.list_projects!())
     |> assign_form()}
  end

  @impl true
  def handle_event("validate", %{"project" => params}, socket) do
    {:noreply, assign(socket, :form, AshPhoenix.Form.validate(socket.assigns.form, params))}
  end

  def handle_event("create", %{"project" => params}, socket) do
    case AshPhoenix.Form.submit(socket.assigns.form, params: params) do
      {:ok, project} -> {:noreply, push_navigate(socket, to: ~p"/projects/#{project.id}")}
      {:error, form} -> {:noreply, assign(socket, :form, form)}
    end
  end

  def handle_event("delete", %{"id" => id}, socket) do
    case Enum.find(socket.assigns.projects, &(&1.id == id)) do
      nil -> :ok
      project -> Navigator.delete_project!(project)
    end

    {:noreply, assign(socket, :projects, Navigator.list_projects!())}
  end

  defp assign_form(socket),
    do: assign(socket, :form, to_form(Navigator.form_to_create_project(as: "project")))

  defp progress(project) do
    [
      count(project.ability_count, "ability", "abilities"),
      count(project.application_count, "application", "applications"),
      count(project.opportunity_count, "opportunity in the set", "opportunities in the set")
    ]
  end

  defp count(1, one, _many), do: "1 #{one}"
  defp count(number, _one, many), do: "#{number} #{many}"

  # The worksheet a project has reached, from what has been filled in.
  defp stage(%{primary_chosen: true}), do: "Primary market opportunity chosen"
  defp stage(%{opportunity_count: count}) when count > 0, do: "Evaluating market opportunities"
  defp stage(_project), do: "Gathering market opportunities"

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-5xl">
        <h1 class="text-2xl font-semibold tracking-tight">Projects</h1>
        <p class="mt-1 max-w-2xl text-sm text-base-content/70">
          Each project takes one venture or technology through the three worksheets:
          gather its market opportunities, weigh how attractive each one is, first from
          what you can find out at your desk and again after customer research, then
          choose where to focus and which options to keep open.
        </p>

        <.panel class="mt-5 p-4">
          <.form
            for={@form}
            id="new-project-form"
            phx-change="validate"
            phx-submit="create"
            class="grid gap-x-3 sm:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)_auto] sm:items-start"
          >
            <.input
              field={@form[:name]}
              label="New project"
              placeholder="Name of the venture or technology"
              maxlength="120"
              autocomplete="off"
            />
            <.input
              field={@form[:description]}
              label="Description (optional)"
              placeholder="A line about what it is"
              maxlength="2000"
              autocomplete="off"
            />
            <.button variant="primary" class="btn btn-primary sm:mt-[1.625rem]">Start project</.button>
          </.form>
        </.panel>

        <div
          :if={@projects == []}
          id="no-projects"
          class="mt-6 rounded-lg border border-dashed border-base-300 px-6 py-12 text-center text-sm text-base-content/60"
        >
          No projects yet. Name one above to begin with worksheet 1.
        </div>

        <ul id="projects" class="mt-6 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          <li
            :for={project <- @projects}
            id={"project-#{project.id}"}
            class="group relative rounded-lg border border-base-300 bg-base-100 transition-shadow hover:shadow-md"
          >
            <.link navigate={~p"/projects/#{project.id}"} class="block rounded-lg p-4 pr-12">
              <h2 class="font-semibold leading-snug">{project.name}</h2>
              <p :if={project.description} class="mt-0.5 line-clamp-2 text-sm text-base-content/70">
                {project.description}
              </p>
              <p class="mt-3 text-xs font-medium text-primary">{stage(project)}</p>
              <p class="mt-0.5 text-xs text-base-content/60">
                {Enum.join(progress(project), " · ")}
              </p>
            </.link>
            <button
              type="button"
              id={"delete-project-#{project.id}"}
              phx-click="delete"
              phx-value-id={project.id}
              data-confirm={"Delete the project “#{project.name}” and everything in it? This cannot be undone."}
              class="absolute right-2 top-2 rounded p-1.5 text-base-content/40 hover:bg-base-200 hover:text-error"
            >
              <.icon name="hero-trash" class="size-4" />
              <span class="sr-only">Delete {project.name}</span>
            </button>
          </li>
        </ul>
      </div>
    </Layouts.app>
    """
  end
end
