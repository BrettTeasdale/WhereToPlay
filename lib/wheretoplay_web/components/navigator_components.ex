defmodule WheretoplayWeb.NavigatorComponents do
  @moduledoc """
  The pieces the project pages share: the project header with its steps,
  the numbered note that stands for a market opportunity, and the segmented
  control used for every rating.
  """
  use Phoenix.Component

  use Phoenix.VerifiedRoutes,
    endpoint: WheretoplayWeb.Endpoint,
    router: WheretoplayWeb.Router,
    statics: WheretoplayWeb.static_paths()

  import WheretoplayWeb.CoreComponents, only: [icon: 1]

  alias Wheretoplay.Navigator.Attractiveness
  alias Wheretoplay.Navigator.Workspace

  @doc """
  The frame of a project page: the way back to the projects, the project's
  name and description, both edited in place, and the worksheets as steps.
  Worksheet 2 is two of them, 2a and 2b: the preliminary assessment and the
  one after customer research.

  `rev` goes into the ids of the name and description forms, so that raising
  it puts the stored values back after an edit was turned down.
  """
  attr :workspace, Workspace, required: true
  attr :step, :atom, values: [:set, :preliminary, :researched, :focus], required: true
  attr :rev, :integer, default: 0
  slot :inner_block, required: true

  def project_shell(assigns) do
    entries = assigns.workspace.entries
    project = assigns.workspace.project

    on_the_map = fn stage ->
      placed = Enum.count(entries, &Attractiveness.cell(Map.fetch!(&1.assessments, stage)))
      "#{placed} of #{length(entries)} on the map"
    end

    assigns =
      assign(assigns,
        steps: [
          %{
            key: :set,
            number: 1,
            title: "Opportunity set",
            status: in_the_set(length(entries)),
            path: ~p"/projects/#{assigns.workspace.project.id}"
          },
          %{
            key: :preliminary,
            number: "2a",
            title: "Preliminary attractiveness",
            status: on_the_map.(:preliminary),
            path: attractiveness_path(project, :preliminary)
          },
          %{
            key: :researched,
            number: "2b",
            title: "Attractiveness after research",
            status: on_the_map.(:researched),
            path: attractiveness_path(project, :researched)
          },
          %{
            key: :focus,
            number: 3,
            title: "Agile focus",
            status:
              if(Workspace.primary(assigns.workspace),
                do: "Primary chosen",
                else: "No primary yet"
              ),
            path: ~p"/projects/#{assigns.workspace.project.id}/focus"
          }
        ]
      )

    ~H"""
    <div class="mb-5">
      <.link
        navigate={~p"/"}
        class="inline-flex items-center gap-1 text-xs text-base-content/60 hover:text-base-content"
      >
        <.icon name="hero-arrow-left-micro" class="size-3.5" /> All projects
      </.link>

      <.form
        for={%{}}
        id={"project-form-#{@rev}"}
        phx-change="save_project"
        phx-submit="save_project"
        class="-ml-2 mt-1"
      >
        <input
          type="text"
          name="name"
          value={@workspace.project.name}
          maxlength="120"
          phx-debounce="blur"
          aria-label="Project name"
          class={[inline_input_class(), "text-2xl font-semibold tracking-tight"]}
        />
        <input
          type="text"
          name="description"
          value={@workspace.project.description}
          maxlength="2000"
          phx-debounce="blur"
          aria-label="Project description"
          placeholder="Add a line about the venture or the technology"
          class={[inline_input_class(), "text-sm text-base-content/70"]}
        />
      </.form>

      <nav
        aria-label="Worksheets"
        class="mt-3 grid gap-1 rounded-lg border border-base-300 bg-base-100 p-1 sm:grid-cols-2 lg:grid-cols-4"
      >
        <.link
          :for={step <- @steps}
          id={"step-#{step.key}"}
          navigate={step.path}
          aria-current={step.key == @step && "step"}
          class={[
            "flex items-center gap-3 rounded-md px-3 py-2 transition-colors",
            if(step.key == @step,
              do: "bg-primary text-primary-content",
              else: "hover:bg-base-200"
            )
          ]}
        >
          <span class={[
            "grid size-7 shrink-0 place-items-center rounded-full text-xs font-semibold",
            if(step.key == @step,
              do: "bg-primary-content/20",
              else: "bg-base-200 text-base-content/70"
            )
          ]}>
            {step.number}
          </span>
          <span class="min-w-0">
            <span class="block text-sm font-semibold leading-tight">{step.title}</span>
            <span class={[
              "block truncate text-xs",
              if(step.key == @step, do: "text-primary-content/80", else: "text-base-content/60")
            ]}>
              {step.status}
            </span>
          </span>
        </.link>
      </nav>
    </div>

    {render_slot(@inner_block)}
    """
  end

  @doc """
  The address of the page that takes worksheet 2 through a stage, with any
  query given.
  """
  def attractiveness_path(project, stage, query \\ [])

  def attractiveness_path(project, :preliminary, query),
    do: ~p"/projects/#{project.id}/attractiveness?#{query}"

  def attractiveness_path(project, :researched, query),
    do: ~p"/projects/#{project.id}/attractiveness/after-research?#{query}"

  defp in_the_set(1), do: "1 opportunity in the set"
  defp in_the_set(count), do: "#{count} opportunities in the set"

  @doc """
  The classes of a text field that looks like plain text until it is pointed
  at or typed in.
  """
  def inline_input_class do
    "block w-full min-w-0 rounded border border-transparent bg-transparent px-2 py-0.5 " <>
      "placeholder:text-base-content/40 hover:border-base-300 " <>
      "focus:border-primary focus:bg-base-100 focus:outline-none"
  end

  @doc """
  A heading for a part of a worksheet, with the worksheet's own instruction
  beneath it.
  """
  attr :title, :string, required: true
  attr :icon, :string, default: nil
  slot :inner_block

  def part_heading(assigns) do
    ~H"""
    <div class="mb-3">
      <h2 class="flex items-center gap-2 text-base font-semibold">
        <.icon :if={@icon} name={@icon} class="size-5 text-base-content/60" />
        {@title}
      </h2>
      <p :if={@inner_block != []} class="mt-0.5 max-w-3xl text-sm text-base-content/70">
        {render_slot(@inner_block)}
      </p>
    </div>
    """
  end

  @doc """
  The numbered note standing for a market opportunity. An opportunity keeps
  its number on every page of the project.
  """
  attr :number, :integer, required: true
  attr :primary, :boolean, default: false

  attr :ghost, :boolean,
    default: false,
    doc: "drawn in outline, for a place the opportunity no longer holds"

  attr :class, :any, default: nil

  def marker(assigns) do
    ~H"""
    <span class={[
      "grid size-6 shrink-0 place-items-center rounded-[3px] text-xs font-bold",
      cond do
        @ghost ->
          "border border-dashed border-base-content/60 bg-base-100/60 text-base-content/70"

        @primary ->
          "bg-primary text-primary-content shadow-sm"

        true ->
          "bg-sky-200 text-sky-950 shadow-sm ring-1 ring-sky-300 dark:bg-sky-300 dark:ring-sky-200"
      end,
      @class
    ]}>
      {@number}
    </span>
    """
  end

  @doc """
  A market opportunity by name: the application, and the customer it is for,
  with the customers above it when it is a segment.
  """
  attr :entry, :map, required: true
  attr :class, :any, default: nil

  def opportunity_name(assigns) do
    ~H"""
    <span class={["min-w-0", @class]}>
      <span class="font-medium">{@entry.application.name}</span>
      <span class="text-base-content/60">for</span>
      <span class="font-medium">{Enum.join(@entry.customer_path, " › ")}</span>
    </span>
    """
  end

  @doc "The plain name of a market opportunity, for confirmations and tooltips."
  def opportunity_text(entry),
    do: "#{entry.application.name} for #{Enum.join(entry.customer_path, " › ")}"

  @quadrants %{
    gold_mine: "Gold mine",
    moon_shot: "Moon shot",
    quick_win: "Quick win",
    questionable: "Questionable"
  }

  @doc "The name of a quadrant of the Attractiveness Map."
  def quadrant_name(quadrant), do: Map.fetch!(@quadrants, quadrant)

  @doc "The background of a quadrant of the Attractiveness Map."
  def quadrant_background(:gold_mine), do: "bg-amber-100 dark:bg-amber-400/20"
  def quadrant_background(:moon_shot), do: "bg-indigo-100 dark:bg-indigo-400/20"
  def quadrant_background(:quick_win), do: "bg-emerald-100 dark:bg-emerald-400/20"
  def quadrant_background(:questionable), do: "bg-zinc-200 dark:bg-zinc-400/20"

  @doc "The text colour that goes with a quadrant's background."
  def quadrant_text(:gold_mine), do: "text-amber-900 dark:text-amber-200"
  def quadrant_text(:moon_shot), do: "text-indigo-900 dark:text-indigo-200"
  def quadrant_text(:quick_win), do: "text-emerald-900 dark:text-emerald-200"
  def quadrant_text(:questionable), do: "text-zinc-700 dark:text-zinc-300"

  @doc """
  Where an opportunity sits on the Attractiveness Map, or that it is not on
  the map yet.
  """
  attr :quadrant, :atom, required: true
  attr :class, :any, default: nil

  def quadrant_badge(assigns) do
    ~H"""
    <span
      :if={@quadrant}
      class={[
        "shrink-0 whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium",
        quadrant_background(@quadrant),
        quadrant_text(@quadrant),
        @class
      ]}
    >
      {quadrant_name(@quadrant)}
    </span>
    <span
      :if={!@quadrant}
      class={[
        "shrink-0 whitespace-nowrap rounded-full border border-dashed border-base-300 px-2 py-0.5 text-xs text-base-content/60",
        @class
      ]}
    >
      Not on the map
    </span>
    """
  end

  @doc """
  A row of choices of which one, or none, is picked. Each choice is a button
  sending `event` with the choice as `choice`, along with any `phx-value-*`
  given. Choosing the picked one again is how a choice is taken back; the
  page handling the event decides that.
  """
  attr :id, :string, required: true
  attr :label, :string, required: true, doc: "names the control for screen readers"
  attr :options, :list, required: true, doc: "`{value, label}` pairs"
  attr :value, :any, required: true
  attr :event, :string, required: true
  attr :disabled, :boolean, default: false

  attr :equal, :boolean,
    default: true,
    doc: "give every choice the same width; when false each is as wide as its label needs"

  attr :class, :any, default: nil
  attr :rest, :global

  def segmented(assigns) do
    ~H"""
    <div
      id={@id}
      role="group"
      aria-label={@label}
      class={[
        "grid grid-flow-col gap-0.5 rounded-md bg-base-200 p-0.5",
        if(@equal, do: "auto-cols-fr", else: "auto-cols-auto whitespace-nowrap"),
        @class
      ]}
    >
      <button
        :for={{value, label} <- @options}
        type="button"
        phx-click={@event}
        phx-value-choice={value}
        aria-pressed={to_string(@value == value)}
        disabled={@disabled}
        class={[
          "min-w-[3.25rem] rounded px-2 py-1 text-xs font-medium leading-tight transition-colors",
          "disabled:cursor-not-allowed disabled:opacity-50",
          if(@value == value,
            do: "bg-primary text-primary-content shadow-sm",
            else: "text-base-content/70 enabled:hover:bg-base-100 enabled:hover:text-base-content"
          )
        ]}
        {@rest}
      >
        {label}
      </button>
    </div>
    """
  end

  @doc "A white panel."
  attr :id, :string, default: nil
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def panel(assigns) do
    ~H"""
    <div id={@id} class={["rounded-lg border border-base-300 bg-base-100", @class]} {@rest}>
      {render_slot(@inner_block)}
    </div>
    """
  end
end
