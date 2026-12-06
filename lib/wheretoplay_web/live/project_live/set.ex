defmodule WheretoplayWeb.ProjectLive.Set do
  @moduledoc """
  Worksheet 1, "Generate your Market Opportunity Set": the venture's
  abilities, the applications they allow, the customers who may need them,
  and which application and customer pairs go into the set.
  """
  use WheretoplayWeb, :live_view

  import WheretoplayWeb.NavigatorComponents

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.AgileFocus
  alias Wheretoplay.Navigator.Attractiveness
  alias Wheretoplay.Navigator.Workspace
  alias WheretoplayWeb.ProjectLive.Shell

  on_mount Shell

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: socket.assigns.workspace.project.name,
       segmenting: nil
     )}
  end

  @impl true
  def handle_event("add_ability", %{"name" => name}, socket) do
    project = socket.assigns.workspace.project

    {:noreply,
     socket
     |> Shell.after_change(Navigator.create_ability(%{name: name, project_id: project.id}))
     |> Shell.reset_form("new-ability")}
  end

  def handle_event("save_ability", %{"ability_id" => id} = params, socket) do
    with_record(socket, find_ability(socket, id), fn ability ->
      Navigator.update_ability(ability, Map.take(params, ["name", "properties"]))
    end)
  end

  def handle_event("delete_ability", %{"id" => id}, socket) do
    with_record(socket, find_ability(socket, id), &Navigator.delete_ability/1)
  end

  def handle_event("add_application", %{"name" => name}, socket) do
    project = socket.assigns.workspace.project

    {:noreply,
     socket
     |> Shell.after_change(Navigator.create_application(%{name: name, project_id: project.id}))
     |> Shell.reset_form("new-application")}
  end

  def handle_event("save_application", %{"application_id" => id, "name" => name}, socket) do
    with_record(socket, find_application(socket, id), fn application ->
      Navigator.update_application(application, %{name: name})
    end)
  end

  def handle_event("delete_application", %{"id" => id}, socket) do
    with_record(socket, find_application(socket, id), &Navigator.delete_application/1)
  end

  def handle_event("add_customer", %{"application_id" => id, "name" => name}, socket) do
    case find_application(socket, id) do
      nil ->
        {:noreply, socket}

      application ->
        result = Navigator.create_customer(%{name: name, application_id: application.id})

        {:noreply,
         socket
         |> Shell.after_change(result)
         |> Shell.reset_form("new-customer-#{application.id}")}
    end
  end

  def handle_event("save_customer", %{"customer_id" => id, "name" => name}, socket) do
    with_record(socket, find_customer(socket, id), fn customer ->
      Navigator.update_customer(customer, %{name: name})
    end)
  end

  def handle_event("delete_customer", %{"id" => id}, socket) do
    with_record(socket, find_customer(socket, id), &Navigator.delete_customer/1)
  end

  def handle_event("start_segment", %{"id" => id}, socket) do
    {:noreply, assign(socket, :segmenting, id)}
  end

  # Closing is tied to the customer it was opened for: clicking another
  # customer's segment button sends this for the old one after the new one
  # has already opened.
  def handle_event("cancel_segment", %{"id" => id}, socket) do
    if socket.assigns.segmenting == id do
      {:noreply, assign(socket, :segmenting, nil)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("add_segment", %{"parent_id" => id, "name" => name}, socket) do
    case find_customer(socket, id) do
      nil ->
        {:noreply, socket}

      customer ->
        result = Navigator.create_segment(%{name: name, parent_id: customer.id})

        {:noreply,
         socket
         |> Shell.after_change(result)
         |> Shell.reset_form("new-segment")}
    end
  end

  def handle_event("toggle_set", %{"id" => id}, socket) do
    with_record(socket, find_customer(socket, id), fn customer ->
      case Workspace.entry_for_customer(socket.assigns.workspace, customer.id) do
        nil -> Navigator.add_to_set(customer.id)
        entry -> Navigator.remove_from_set(entry.opportunity)
      end
    end)
  end

  defp with_record(socket, nil, _change), do: {:noreply, socket}

  defp with_record(socket, record, change),
    do: {:noreply, Shell.after_change(socket, change.(record))}

  defp find_ability(socket, id), do: Enum.find(socket.assigns.workspace.abilities, &(&1.id == id))

  defp find_application(socket, id) do
    Enum.find_value(socket.assigns.workspace.applications, fn %{application: application} ->
      application.id == id && application
    end)
  end

  defp find_customer(socket, id) do
    socket.assigns.workspace.applications
    |> Enum.flat_map(& &1.rows)
    |> Enum.find_value(&(&1.customer.id == id && &1.customer))
  end

  # What the user is about to lose, said before it is lost. Nil where
  # nothing beyond the one name goes, so that fixing a slip takes one click.

  defp confirm_deleting_application(workspace, %{application: application, rows: rows}) do
    in_set = Enum.count(rows, &Workspace.entry_for_customer(workspace, &1.customer.id))

    case {length(rows), in_set} do
      {0, _} ->
        nil

      {customers, 0} ->
        "Delete “#{application.name}” with its #{customers_text(customers)}?"

      {customers, in_set} ->
        "Delete “#{application.name}” with its #{customers_text(customers)}? " <>
          "#{in_set} of them #{if in_set == 1, do: "is", else: "are"} in the Market Opportunity Set " <>
          "and will leave it, along with any ratings."
    end
  end

  defp customers_text(1), do: "1 customer"
  defp customers_text(count), do: "#{count} customers"

  defp confirm_deleting_customer(workspace, row) do
    segments = Workspace.segment_count(workspace, row.customer.id)
    entry = Workspace.entry_for_customer(workspace, row.customer.id)

    cond do
      segments > 0 ->
        "Delete “#{row.customer.name}” and the #{if segments == 1, do: "segment", else: "#{segments} segments"} beneath it? " <>
          "Any of them in the Market Opportunity Set leave it, along with their ratings."

      entry ->
        "Delete “#{row.customer.name}”? It leaves the Market Opportunity Set, along with any ratings."

      true ->
        nil
    end
  end

  defp confirm_leaving_set(entry) do
    opportunity = entry.opportunity

    cond do
      opportunity.primary ->
        "This is the primary market opportunity. Taking it out of the set also clears " <>
          "what worksheet 3 holds for the other opportunities. Take it out?"

      Enum.any?(Map.values(entry.assessments), &Attractiveness.rated?/1) or
          AgileFocus.assessed?(opportunity) ->
        "Take “#{opportunity_text(entry)}” out of the set? Its ratings will be lost."

      true ->
        nil
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.project_shell workspace={@workspace} step={:set} rev={@rev}>
        <div class="grid items-start gap-6 xl:grid-cols-[minmax(0,1fr)_21rem]">
          <div class="space-y-8">
            <section id="abilities">
              <.part_heading title="Core abilities" icon="hero-cog-6-tooth">
                List the venture's core abilities or technological elements. Characterize them
                by their functions and properties, in a general manner, independent from the
                product you have in mind.
              </.part_heading>

              <div class="grid grid-cols-[repeat(auto-fill,minmax(15rem,1fr))] items-start gap-3">
                <.panel
                  :for={ability <- @workspace.abilities}
                  id={"ability-#{ability.id}"}
                  class="p-2"
                >
                  <.form
                    for={%{}}
                    id={"ability-form-#{ability.id}-#{@rev}"}
                    phx-change="save_ability"
                    phx-submit="save_ability"
                  >
                    <input type="hidden" name="ability_id" value={ability.id} />
                    <div class="flex items-center gap-1">
                      <input
                        type="text"
                        name="name"
                        value={ability.name}
                        maxlength="120"
                        phx-debounce="blur"
                        aria-label="Ability"
                        class={[inline_input_class(), "text-sm font-semibold"]}
                      />
                      <button
                        type="button"
                        phx-click="delete_ability"
                        phx-value-id={ability.id}
                        data-confirm={
                          ability.properties && "Delete the ability “#{ability.name}” and its notes?"
                        }
                        class="shrink-0 rounded p-1 text-base-content/40 hover:bg-base-200 hover:text-error"
                      >
                        <.icon name="hero-x-mark-micro" class="size-4" />
                        <span class="sr-only">Delete {ability.name}</span>
                      </button>
                    </div>
                    <textarea
                      name="properties"
                      rows="3"
                      maxlength="4000"
                      phx-debounce="blur"
                      aria-label={"Functions and properties of #{ability.name}"}
                      placeholder="Functions and properties, one to a line"
                      class={[inline_input_class(), "grows mt-1 resize-none text-sm leading-relaxed"]}
                    >{Phoenix.HTML.Form.normalize_value("textarea", ability.properties)}</textarea>
                  </.form>
                </.panel>

                <.adder
                  id="new-ability"
                  event="add_ability"
                  placeholder="Add an ability"
                  class="rounded-lg border border-dashed border-base-300 p-2"
                />
              </div>
            </section>

            <section id="applications">
              <.part_heading title="Applications and customers" icon="hero-cube">
                Which applications can you offer with your core abilities? Which customers may
                need them? Zoom in to further segment each customer group. An application with
                a customer makes a market opportunity: use the bag beside a customer to place
                that opportunity in the set.
              </.part_heading>

              <div class="grid grid-cols-[repeat(auto-fill,minmax(19rem,1fr))] items-start gap-3">
                <.panel
                  :for={%{application: application, rows: rows} = column <- @workspace.applications}
                  id={"application-#{application.id}"}
                >
                  <div class="flex items-center gap-1 border-b border-base-300 p-2">
                    <.icon name="hero-cube" class="ml-1 size-4 shrink-0 text-base-content/50" />
                    <.form
                      for={%{}}
                      id={"application-form-#{application.id}-#{@rev}"}
                      phx-change="save_application"
                      phx-submit="save_application"
                      class="min-w-0 flex-1"
                    >
                      <input type="hidden" name="application_id" value={application.id} />
                      <input
                        type="text"
                        name="name"
                        value={application.name}
                        maxlength="120"
                        phx-debounce="blur"
                        aria-label="Application"
                        class={[inline_input_class(), "text-sm font-semibold"]}
                      />
                    </.form>
                    <button
                      type="button"
                      phx-click="delete_application"
                      phx-value-id={application.id}
                      data-confirm={confirm_deleting_application(@workspace, column)}
                      class="shrink-0 rounded p-1 text-base-content/40 hover:bg-base-200 hover:text-error"
                    >
                      <.icon name="hero-x-mark-micro" class="size-4" />
                      <span class="sr-only">Delete {application.name}</span>
                    </button>
                  </div>

                  <ul class="p-2 pb-0">
                    <li :for={row <- rows} id={"customer-#{row.customer.id}"}>
                      <.customer_row
                        row={row}
                        entry={Workspace.entry_for_customer(@workspace, row.customer.id)}
                        confirm_delete={confirm_deleting_customer(@workspace, row)}
                        rev={@rev}
                      />
                      <div
                        :if={@segmenting == row.customer.id}
                        style={"margin-left: #{(row.depth + 1) * 1.1}rem"}
                        phx-click-away="cancel_segment"
                        phx-window-keydown="cancel_segment"
                        phx-key="Escape"
                        phx-value-id={row.customer.id}
                      >
                        <.adder
                          id="new-segment"
                          event="add_segment"
                          placeholder={"Add a segment of #{row.customer.name}"}
                          hidden_name="parent_id"
                          hidden_value={row.customer.id}
                          autofocus
                        />
                      </div>
                    </li>
                  </ul>

                  <.adder
                    id={"new-customer-#{application.id}"}
                    event="add_customer"
                    placeholder="Add a customer"
                    hidden_name="application_id"
                    hidden_value={application.id}
                    class="p-2"
                  />
                </.panel>

                <.adder
                  id="new-application"
                  event="add_application"
                  placeholder="Add an application"
                  class="rounded-lg border border-dashed border-base-300 p-2"
                />
              </div>
            </section>
          </div>

          <.panel id="opportunity-set" class="p-4 xl:sticky xl:top-4">
            <h2 class="flex items-center gap-2 text-base font-semibold">
              <.icon name="hero-shopping-bag" class="size-5 text-base-content/60" />
              Market Opportunity Set
            </h2>
            <p class="mt-0.5 text-sm text-base-content/70">
              The market opportunities you would like to evaluate.
            </p>

            <p
              :if={@workspace.entries == []}
              id="empty-set"
              class="mt-4 rounded-md border border-dashed border-base-300 px-3 py-6 text-center text-sm text-base-content/60"
            >
              Nothing in the set yet. Add an application and a customer, then press the bag
              beside the customer.
            </p>

            <ol :if={@workspace.entries != []} class="mt-3 space-y-1.5">
              <li
                :for={entry <- @workspace.entries}
                id={"set-entry-#{entry.opportunity.id}"}
                class="flex items-start gap-2 text-sm"
              >
                <.marker number={entry.number} primary={entry.opportunity.primary} />
                <.opportunity_name entry={entry} class="flex-1 pt-0.5 leading-snug" />
                <button
                  type="button"
                  phx-click="toggle_set"
                  phx-value-id={entry.customer.id}
                  data-confirm={confirm_leaving_set(entry)}
                  class="shrink-0 rounded p-1 text-base-content/40 hover:bg-base-200 hover:text-error"
                >
                  <.icon name="hero-x-mark-micro" class="size-4" />
                  <span class="sr-only">Take {opportunity_text(entry)} out of the set</span>
                </button>
              </li>
            </ol>

            <.link
              :if={@workspace.entries != []}
              id="go-to-attractiveness"
              navigate={~p"/projects/#{@workspace.project.id}/attractiveness"}
              class="btn btn-primary btn-sm mt-4 w-full"
            >
              Evaluate attractiveness <.icon name="hero-arrow-right-micro" class="size-4" />
            </.link>
          </.panel>
        </div>
      </.project_shell>
    </Layouts.app>
    """
  end

  attr :row, :map, required: true
  attr :entry, :map, default: nil
  attr :confirm_delete, :string, default: nil
  attr :rev, :integer, required: true

  defp customer_row(assigns) do
    ~H"""
    <div class="flex items-center gap-0.5" style={"margin-left: #{@row.depth * 1.1}rem"}>
      <.icon
        name={
          if @row.depth == 0, do: "hero-user-group-micro", else: "hero-arrow-turn-down-right-micro"
        }
        class="size-3.5 shrink-0 text-base-content/40"
      />
      <.form
        for={%{}}
        id={"customer-form-#{@row.customer.id}-#{@rev}"}
        phx-change="save_customer"
        phx-submit="save_customer"
        class="min-w-0 flex-1"
      >
        <input type="hidden" name="customer_id" value={@row.customer.id} />
        <input
          type="text"
          name="name"
          value={@row.customer.name}
          maxlength="120"
          phx-debounce="blur"
          aria-label="Customer"
          class={[inline_input_class(), "px-1.5 text-sm"]}
        />
      </.form>
      <button
        type="button"
        id={"segment-#{@row.customer.id}"}
        phx-click="start_segment"
        phx-value-id={@row.customer.id}
        title={"Add a segment of #{@row.customer.name}"}
        class="shrink-0 rounded p-1 text-base-content/40 hover:bg-base-200 hover:text-base-content"
      >
        <.icon name="hero-plus-micro" class="size-4" />
        <span class="sr-only">Add a segment of {@row.customer.name}</span>
      </button>
      <button
        type="button"
        phx-click="delete_customer"
        phx-value-id={@row.customer.id}
        data-confirm={@confirm_delete}
        class="shrink-0 rounded p-1 text-base-content/40 hover:bg-base-200 hover:text-error"
      >
        <.icon name="hero-x-mark-micro" class="size-4" />
        <span class="sr-only">Delete {@row.customer.name}</span>
      </button>
      <button
        type="button"
        id={"set-toggle-#{@row.customer.id}"}
        phx-click="toggle_set"
        phx-value-id={@row.customer.id}
        aria-pressed={to_string(@entry != nil)}
        data-confirm={@entry && confirm_leaving_set(@entry)}
        title={
          if @entry,
            do: "In the Market Opportunity Set. Press to take it out.",
            else: "Place in the Market Opportunity Set"
        }
        class="ml-0.5 shrink-0 rounded"
      >
        <.marker :if={@entry} number={@entry.number} primary={@entry.opportunity.primary} />
        <span
          :if={!@entry}
          class="grid size-6 place-items-center rounded-[3px] border border-dashed border-base-content/30 text-base-content/50 hover:border-sky-400 hover:bg-sky-100 hover:text-sky-900"
        >
          <.icon name="hero-shopping-bag-micro" class="size-3.5" />
        </span>
        <span class="sr-only">
          {if @entry, do: "Take out of the set", else: "Place in the set"}
        </span>
      </button>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :event, :string, required: true
  attr :placeholder, :string, required: true
  attr :hidden_name, :string, default: nil
  attr :hidden_value, :string, default: nil
  attr :autofocus, :boolean, default: false
  attr :class, :any, default: nil

  # A one-line form that adds something by name and stays ready for the next.
  defp adder(assigns) do
    ~H"""
    <.form for={%{}} id={@id} phx-submit={@event} class={["flex items-center gap-1", @class]}>
      <input :if={@hidden_name} type="hidden" name={@hidden_name} value={@hidden_value} />
      <input
        type="text"
        name="name"
        required
        maxlength="120"
        autocomplete="off"
        placeholder={@placeholder}
        aria-label={@placeholder}
        phx-mounted={@autofocus && JS.focus()}
        class="block w-full min-w-0 rounded border border-base-300 bg-base-100 px-2 py-1 text-sm placeholder:text-base-content/50 focus:border-primary focus:outline-none"
      />
      <button
        type="submit"
        class="shrink-0 rounded bg-base-200 p-1.5 text-base-content/70 hover:bg-primary hover:text-primary-content"
      >
        <.icon name="hero-plus-micro" class="size-4" />
        <span class="sr-only">{@placeholder}</span>
      </button>
    </.form>
    """
  end
end
