defmodule WheretoplayWeb.ProjectLive.Attractiveness do
  @moduledoc """
  Worksheet 2, "Evaluate Market Opportunity Attractiveness": the potential
  and the challenge of one opportunity at a time, beside the Attractiveness
  Map that the overall ratings place every opportunity on.
  """
  use WheretoplayWeb, :live_view

  import WheretoplayWeb.NavigatorComponents

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.Attractiveness
  alias Wheretoplay.Navigator.Opportunity
  alias Wheretoplay.Navigator.Rating
  alias Wheretoplay.Navigator.Workspace
  alias WheretoplayWeb.ProjectLive.Shell

  on_mount Shell

  @sides [
    %{
      key: :potential,
      title: "Potential",
      overall: "Overall potential",
      factors: [
        %{
          key: :compelling_reason,
          title: "Compelling reason to buy",
          icon: "hero-sparkles",
          criteria: ["Unmet need", "Effective solution", "Better than current solutions"]
        },
        %{
          key: :market_volume,
          title: "Market volume",
          icon: "hero-globe-alt",
          criteria: ["Current market size", "Expected growth"]
        },
        %{
          key: :economic_viability,
          title: "Economic viability",
          icon: "hero-presentation-chart-line",
          criteria: [
            "Margins (value vs. cost)",
            "Customers’ ability to pay",
            "Customer stickiness"
          ]
        }
      ]
    },
    %{
      key: :challenge,
      title: "Challenge",
      overall: "Overall challenge",
      factors: [
        %{
          key: :implementation_obstacles,
          title: "Implementation obstacles",
          icon: "hero-cube-transparent",
          criteria: [
            "Product development difficulties",
            "Sales and distribution difficulties",
            "Funding challenges"
          ]
        },
        %{
          key: :time_to_revenue,
          title: "Time to revenue",
          icon: "hero-clock",
          criteria: [
            "Development time",
            "Time between product and market readiness",
            "Length of sale cycle"
          ]
        },
        %{
          key: :external_risks,
          title: "External risks",
          icon: "hero-exclamation-triangle",
          criteria: ["Competitive threat", "3rd party dependencies", "Barriers to adoption"]
        }
      ]
    }
  ]

  # Every attribute a rating button may set, by the name the button sends.
  @rateable Map.new(
              Opportunity.factors(:potential) ++
                Opportunity.factors(:challenge) ++ [:overall_potential, :overall_challenge],
              &{Atom.to_string(&1), &1}
            )

  @factor_names Map.new(
                  Opportunity.factors(:potential) ++ Opportunity.factors(:challenge),
                  &{Atom.to_string(&1), &1}
                )

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "Attractiveness · #{socket.assigns.workspace.project.name}",
       sides: @sides,
       rating_options: Enum.map(Rating.values(), &{&1, Rating.label(&1)})
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, assign(socket, :selected_id, params["o"])}
  end

  @impl true
  def handle_event("rate", %{"field" => field, "choice" => value}, socket) do
    with %{opportunity: opportunity} <- selected(socket.assigns),
         {:ok, attribute} <- Map.fetch(@rateable, field) do
      # Choosing the rating that is already set takes it back.
      new = if to_string(Map.fetch!(opportunity, attribute)) == value, do: nil, else: value
      result = Navigator.rate_opportunity(opportunity, %{attribute => new})
      {:noreply, Shell.after_change(socket, result)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("follow", %{"side" => side}, socket) when side in ["potential", "challenge"] do
    case selected(socket.assigns) do
      %{opportunity: opportunity} ->
        attribute = Opportunity.overall_attribute(String.to_existing_atom(side))
        result = Navigator.rate_opportunity(opportunity, %{attribute => nil})
        {:noreply, Shell.after_change(socket, result)}

      nil ->
        {:noreply, socket}
    end
  end

  def handle_event("save_notes", %{"field" => field, "notes" => notes}, socket) do
    with %{opportunity: opportunity} <- selected(socket.assigns),
         {:ok, factor} <- Map.fetch(@factor_names, field) do
      result =
        Navigator.rate_opportunity(opportunity, %{Opportunity.notes_attribute(factor) => notes})

      {:noreply, Shell.after_change(socket, result)}
    else
      _ -> {:noreply, socket}
    end
  end

  # The opportunity the address names, or the first in the set.
  defp selected(%{workspace: workspace, selected_id: id}),
    do: (id && Workspace.entry(workspace, id)) || List.first(workspace.entries)

  defp neighbour(entries, entry, step) do
    index = Enum.find_index(entries, &(&1.opportunity.id == entry.opportunity.id))
    Enum.at(entries, rem(index + step + length(entries), length(entries)))
  end

  defp opportunity_path(workspace, entry),
    do: ~p"/projects/#{workspace.project.id}/attractiveness?#{[o: entry.opportunity.id]}"

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :selected, selected(assigns))

    ~H"""
    <Layouts.app flash={@flash}>
      <.project_shell workspace={@workspace} step={:attractiveness} rev={@rev}>
        <.panel
          :if={@workspace.entries == []}
          id="empty-attractiveness"
          class="px-6 py-12 text-center text-sm text-base-content/70"
        >
          <p>There is nothing to evaluate yet: the Market Opportunity Set is empty.</p>
          <.link navigate={~p"/projects/#{@workspace.project.id}"} class="btn btn-primary btn-sm mt-4">
            <.icon name="hero-arrow-left-micro" class="size-4" /> Go to the opportunity set
          </.link>
        </.panel>

        <div
          :if={@selected}
          class="grid items-start gap-6 lg:grid-cols-[22rem_minmax(0,1fr)] xl:grid-cols-[26rem_minmax(0,1fr)]"
        >
          <div class="space-y-4 lg:sticky lg:top-4">
            <.panel class="p-4">
              <h2 class="text-base font-semibold">Attractiveness Map</h2>
              <p class="mt-0.5 text-sm text-base-content/70">
                The overall ratings place each market opportunity on the map.
              </p>
              <.attractiveness_map workspace={@workspace} selected={@selected} />
            </.panel>

            <.panel class="p-2">
              <ul id="opportunities">
                <li :for={entry <- @workspace.entries}>
                  <.link
                    id={"pick-#{entry.opportunity.id}"}
                    patch={opportunity_path(@workspace, entry)}
                    aria-current={entry.opportunity.id == @selected.opportunity.id && "true"}
                    class={[
                      "flex items-start gap-2 rounded-md p-2 text-sm",
                      if(entry.opportunity.id == @selected.opportunity.id,
                        do: "bg-primary/10",
                        else: "hover:bg-base-200"
                      )
                    ]}
                  >
                    <.marker number={entry.number} primary={entry.opportunity.primary} />
                    <.opportunity_name entry={entry} class="flex-1 pt-0.5 leading-snug" />
                    <.quadrant_badge :if={entry.quadrant} quadrant={entry.quadrant} class="mt-0.5" />
                    <span
                      :if={!entry.quadrant}
                      class="mt-0.5 shrink-0 whitespace-nowrap text-xs text-base-content/60"
                    >
                      {Attractiveness.rated_count(entry.opportunity)} of 6 rated
                    </span>
                  </.link>
                </li>
              </ul>
            </.panel>
          </div>

          <div>
            <%!-- The id carries the opportunity, so that moving to another one
                  replaces every field instead of patching the one being typed in. --%>
            <.panel id={"evaluation-#{@selected.opportunity.id}"} class="p-4">
              <div class="flex flex-wrap items-center gap-x-3 gap-y-2">
                <.marker number={@selected.number} primary={@selected.opportunity.primary} />
                <h2 class="min-w-0 flex-1 text-base">
                  <.opportunity_name entry={@selected} />
                </h2>
                <.quadrant_badge quadrant={@selected.quadrant} />
                <div :if={length(@workspace.entries) > 1} class="flex gap-1">
                  <.link
                    id="previous-opportunity"
                    patch={opportunity_path(@workspace, neighbour(@workspace.entries, @selected, -1))}
                    class="rounded border border-base-300 p-1 text-base-content/70 hover:bg-base-200"
                  >
                    <.icon name="hero-chevron-left-micro" class="size-4" />
                    <span class="sr-only">Previous opportunity</span>
                  </.link>
                  <.link
                    id="next-opportunity"
                    patch={opportunity_path(@workspace, neighbour(@workspace.entries, @selected, 1))}
                    class="rounded border border-base-300 p-1 text-base-content/70 hover:bg-base-200"
                  >
                    <.icon name="hero-chevron-right-micro" class="size-4" />
                    <span class="sr-only">Next opportunity</span>
                  </.link>
                </div>
              </div>

              <div class="mt-4 grid gap-x-8 gap-y-6 md:grid-cols-2">
                <.side
                  :for={side <- @sides}
                  side={side}
                  opportunity={@selected.opportunity}
                  rating_options={@rating_options}
                />
              </div>
            </.panel>

            <div class="mt-4 flex justify-end">
              <.link
                id="go-to-focus"
                navigate={~p"/projects/#{@workspace.project.id}/focus"}
                class="btn btn-primary btn-sm"
              >
                Design the Agile Focus Strategy <.icon name="hero-arrow-right-micro" class="size-4" />
              </.link>
            </div>
          </div>
        </div>
      </.project_shell>
    </Layouts.app>
    """
  end

  attr :side, :map, required: true
  attr :opportunity, Opportunity, required: true
  attr :rating_options, :list, required: true

  defp side(assigns) do
    by_hand = Map.fetch!(assigns.opportunity, Opportunity.overall_attribute(assigns.side.key))

    from_factors =
      assigns.side.key
      |> Opportunity.factors()
      |> Enum.map(&Map.fetch!(assigns.opportunity, &1))
      |> Rating.mean()

    assigns =
      assign(assigns,
        by_hand: by_hand,
        from_factors: from_factors,
        overall: Map.fetch!(assigns.opportunity, assigns.side.key)
      )

    ~H"""
    <section id={"side-#{@side.key}"}>
      <h3 class="text-xs font-semibold uppercase tracking-wider text-base-content/60">
        {@side.title}
      </h3>

      <div
        :for={factor <- @side.factors}
        id={"factor-#{factor.key}"}
        class="border-b border-base-300 py-3"
      >
        <div class="flex items-start gap-2">
          <.icon name={factor.icon} class="mt-0.5 size-5 shrink-0 text-base-content/50" />
          <div class="min-w-0">
            <h4 class="text-sm font-semibold leading-snug">{factor.title}</h4>
            <p class="text-xs text-base-content/60">{Enum.join(factor.criteria, " · ")}</p>
          </div>
        </div>
        <.segmented
          id={"rating-#{factor.key}"}
          label={factor.title}
          options={@rating_options}
          value={Map.fetch!(@opportunity, factor.key)}
          event="rate"
          phx-value-field={factor.key}
          class="mt-2"
        />
        <.form
          for={%{}}
          id={"notes-form-#{factor.key}-#{@opportunity.id}"}
          phx-change="save_notes"
          class="mt-1.5"
        >
          <input type="hidden" name="field" value={factor.key} />
          <textarea
            name="notes"
            rows="1"
            maxlength="4000"
            phx-debounce="blur"
            aria-label={"Notes on #{factor.title}"}
            placeholder="What makes you say so?"
            class={[inline_input_class(), "grows resize-none px-1.5 text-sm leading-relaxed"]}
          >{Phoenix.HTML.Form.normalize_value("textarea", Map.fetch!(@opportunity, Opportunity.notes_attribute(factor.key)))}</textarea>
        </.form>
      </div>

      <div id={"overall-#{@side.key}"} class="mt-3 rounded-md bg-base-200 p-3">
        <h4 class="text-sm font-semibold">{@side.overall}</h4>
        <.segmented
          id={"rating-overall-#{@side.key}"}
          label={@side.overall}
          options={@rating_options}
          value={@overall}
          event="rate"
          phx-value-field={Opportunity.overall_attribute(@side.key)}
          class="mt-2 !bg-base-300/60"
        />
        <p class="mt-2 text-xs text-base-content/70">
          <%= cond do %>
            <% @by_hand && @from_factors -> %>
              Set by hand. The three ratings above come to {Rating.label(@from_factors)}.
              <button
                type="button"
                id={"follow-#{@side.key}"}
                phx-click="follow"
                phx-value-side={@side.key}
                class="font-medium text-primary underline"
              >
                Follow them instead
              </button>
            <% @by_hand -> %>
              Set by hand.
              <button
                type="button"
                id={"follow-#{@side.key}"}
                phx-click="follow"
                phx-value-side={@side.key}
                class="font-medium text-primary underline"
              >
                Clear it
              </button>
            <% @from_factors -> %>
              Follows the three ratings above. Choose another here to set it by hand.
            <% true -> %>
              Rate all three above and this follows them, or set it by hand here.
          <% end %>
        </p>
      </div>
    </section>
    """
  end

  attr :workspace, Workspace, required: true
  attr :selected, :map, required: true

  # Potential runs up the map and challenge runs across it, so the most
  # attractive corner, high potential at low challenge, is the top left.
  defp attractiveness_map(assigns) do
    assigns =
      assign(assigns,
        potentials: Enum.reverse(Rating.values()),
        challenges: Rating.values(),
        placed:
          Enum.group_by(
            assigns.workspace.entries,
            &{&1.opportunity.potential, &1.opportunity.challenge}
          )
      )

    ~H"""
    <div
      id="attractiveness-map"
      class="mt-3 grid grid-cols-[auto_auto_repeat(4,minmax(0,1fr))] gap-px text-[0.6875rem] leading-tight"
    >
      <div
        class="row-span-4 flex items-center justify-center pr-1 font-semibold uppercase tracking-wider text-base-content/60 [writing-mode:vertical-rl] rotate-180"
        aria-hidden="true"
      >
        Potential
      </div>
      <%= for {potential, row} <- Enum.with_index(@potentials) do %>
        <div class="flex items-center justify-end pr-1.5 text-right text-base-content/60">
          {Rating.label(potential)}
        </div>
        <div
          :for={{challenge, column} <- Enum.with_index(@challenges)}
          id={"cell-#{potential}-#{challenge}"}
          class={[
            "relative flex aspect-square flex-wrap content-center items-center justify-center gap-1 p-1",
            quadrant_background(Attractiveness.quadrant(potential, challenge)),
            row == 0 && column == 0 && "rounded-tl-md",
            row == 0 && column == 3 && "rounded-tr-md",
            row == 3 && column == 0 && "rounded-bl-md",
            row == 3 && column == 3 && "rounded-br-md"
          ]}
        >
          <span
            :if={corner_label(row, column)}
            class={[
              "pointer-events-none absolute whitespace-nowrap font-semibold uppercase tracking-wide opacity-70",
              corner_position(row, column),
              quadrant_text(Attractiveness.quadrant(potential, challenge))
            ]}
          >
            {corner_label(row, column)}
          </span>
          <.link
            :for={entry <- Map.get(@placed, {potential, challenge}, [])}
            id={"map-marker-#{entry.opportunity.id}"}
            patch={opportunity_path(@workspace, entry)}
            title={opportunity_text(entry)}
            class={[
              "relative rounded-[3px] transition-transform hover:scale-110",
              entry.opportunity.id == @selected.opportunity.id &&
                "z-10 scale-110 outline-2 outline-offset-2 outline-base-content"
            ]}
          >
            <.marker number={entry.number} primary={entry.opportunity.primary} />
            <span class="sr-only">{opportunity_text(entry)}</span>
          </.link>
        </div>
      <% end %>
      <div class="col-span-2"></div>
      <div :for={challenge <- @challenges} class="pt-1 text-center text-base-content/60">
        {Rating.label(challenge)}
      </div>
      <div class="col-span-2"></div>
      <div
        class="col-span-4 pt-1 text-center font-semibold uppercase tracking-wider text-base-content/60"
        aria-hidden="true"
      >
        Challenge
      </div>
    </div>
    """
  end

  defp corner_label(0, 0), do: quadrant_name(:gold_mine)
  defp corner_label(0, 3), do: quadrant_name(:moon_shot)
  defp corner_label(3, 0), do: quadrant_name(:quick_win)
  defp corner_label(3, 3), do: quadrant_name(:questionable)
  defp corner_label(_row, _column), do: nil

  defp corner_position(0, 0), do: "left-1.5 top-1"
  defp corner_position(0, 3), do: "right-1.5 top-1"
  defp corner_position(3, 0), do: "bottom-1 left-1.5"
  defp corner_position(3, 3), do: "bottom-1 right-1.5"
end
