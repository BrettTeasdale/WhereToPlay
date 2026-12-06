defmodule WheretoplayWeb.ProjectLive.Focus do
  @moduledoc """
  Worksheet 3, "Design your Agile Focus Strategy": the primary market
  opportunity, how every other opportunity relates to it, which of them suit
  as backup or growth options, and what to do with each, drawn on the Agile
  Focus Dartboard.
  """
  use WheretoplayWeb, :live_view

  import WheretoplayWeb.NavigatorComponents

  alias Wheretoplay.Navigator
  alias Wheretoplay.Navigator.AgileFocus
  alias Wheretoplay.Navigator.Attractiveness
  alias Wheretoplay.Navigator.Decision
  alias Wheretoplay.Navigator.Relatedness
  alias Wheretoplay.Navigator.Workspace
  alias WheretoplayWeb.ProjectLive.Shell

  on_mount Shell

  # The attributes the buttons of an option may set, by the name they send.
  @choices %{
    "product_relatedness" => :product_relatedness,
    "market_relatedness" => :market_relatedness,
    "decision" => :decision
  }
  @switches %{"backup" => :backup, "growth" => :growth}

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "Agile focus · #{socket.assigns.workspace.project.name}",
       choosing: false,
       relatedness_options: Enum.map(Relatedness.values(), &{&1, Relatedness.label(&1)}),
       decision_options: Enum.map(Decision.values(), &{&1, Decision.label(&1)})
     )}
  end

  @impl true
  def handle_event("make_primary", %{"id" => id}, socket) do
    case Workspace.entry(socket.assigns.workspace, id) do
      nil ->
        {:noreply, socket}

      entry ->
        {:noreply,
         socket
         |> assign(:choosing, false)
         |> Shell.after_change(Navigator.make_primary(entry.opportunity))}
    end
  end

  def handle_event("choose_again", _params, socket) do
    {:noreply, assign(socket, :choosing, not socket.assigns.choosing)}
  end

  def handle_event("choose", %{"id" => id, "field" => field, "choice" => value}, socket) do
    with %{opportunity: opportunity} <- Workspace.entry(socket.assigns.workspace, id),
         {:ok, attribute} <- Map.fetch(@choices, field) do
      # Choosing what is already chosen takes it back.
      new = if to_string(Map.fetch!(opportunity, attribute)) == value, do: nil, else: value
      result = Navigator.assess_opportunity(opportunity, %{attribute => new})
      {:noreply, Shell.after_change(socket, result)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("switch", %{"id" => id, "field" => field}, socket) do
    with %{opportunity: opportunity} <- Workspace.entry(socket.assigns.workspace, id),
         {:ok, attribute} <- Map.fetch(@switches, field) do
      result =
        Navigator.assess_opportunity(opportunity, %{
          attribute => not Map.fetch!(opportunity, attribute)
        })

      {:noreply, Shell.after_change(socket, result)}
    else
      _ -> {:noreply, socket}
    end
  end

  defp ranked(entries),
    do: Enum.sort_by(entries, &{Attractiveness.rank(&1.current), &1.number})

  defp confirm_change_of_primary(workspace, entry) do
    others = Enum.reject(workspace.entries, &(&1.opportunity.id == entry.opportunity.id))

    if Enum.any?(others, &(not &1.opportunity.primary and AgileFocus.assessed?(&1.opportunity))) do
      "Relatedness, backup and growth are all judged against the primary market " <>
        "opportunity, so choosing a different one clears them, and the decisions, " <>
        "for the other opportunities. Make “#{opportunity_text(entry)}” the primary?"
    end
  end

  @impl true
  def render(assigns) do
    primary = Workspace.primary(assigns.workspace)
    ranked = ranked(assigns.workspace.entries)

    assigns =
      assign(assigns,
        primary: primary,
        ranked: ranked,
        options: Enum.reject(ranked, & &1.opportunity.primary),
        picking: primary == nil or assigns.choosing
      )

    ~H"""
    <Layouts.app flash={@flash}>
      <.project_shell workspace={@workspace} step={:focus} rev={@rev}>
        <.panel
          :if={@workspace.entries == []}
          id="empty-focus"
          class="px-6 py-12 text-center text-sm text-base-content/70"
        >
          <p>There is nothing to choose from yet: the Market Opportunity Set is empty.</p>
          <.link navigate={~p"/projects/#{@workspace.project.id}"} class="btn btn-primary btn-sm mt-4">
            <.icon name="hero-arrow-left-micro" class="size-4" /> Go to the opportunity set
          </.link>
        </.panel>

        <div
          :if={@workspace.entries != []}
          class="grid items-start gap-6 lg:grid-cols-[22rem_minmax(0,1fr)] xl:grid-cols-[26rem_minmax(0,1fr)]"
        >
          <div class="space-y-4 lg:sticky lg:top-4">
            <.panel class="p-4">
              <h2 class="text-base font-semibold">Agile Focus Dartboard</h2>
              <p class="mt-0.5 text-sm text-base-content/70">
                Your primary market opportunity at the centre, with the options you pursue
                now or keep open around it.
              </p>
              <.dartboard primary={@primary} options={@options} />
            </.panel>

            <.panel class="p-4">
              <ul id="strategy-checks" class="space-y-1.5 text-sm">
                <.check id="check-primary" done={@primary != nil}>
                  A primary market opportunity to focus on
                </.check>
                <.check
                  id="check-backup"
                  done={AgileFocus.backup_open?(Enum.map(@options, & &1.opportunity))}
                >
                  At least one backup option pursued now or kept open
                </.check>
                <.check
                  id="check-growth"
                  done={AgileFocus.growth_open?(Enum.map(@options, & &1.opportunity))}
                >
                  At least one growth option pursued now or kept open
                </.check>
              </ul>
            </.panel>
          </div>

          <div class="space-y-6">
            <section id="primary">
              <.part_heading title="Primary market opportunity" icon="hero-flag">
                Choose the market opportunity to focus on, based on the Attractiveness Map.
                Each opportunity is shown where its assessment after customer research
                places it, or where the preliminary one does until then.
              </.part_heading>

              <.panel :if={@primary} id="primary-chosen" class="flex flex-wrap items-center gap-3 p-3">
                <.marker number={@primary.number} primary />
                <.opportunity_name entry={@primary} class="flex-1 text-sm" />
                <.quadrant_badge quadrant={@primary.quadrant} />
                <button
                  :if={@options != []}
                  type="button"
                  id="choose-again"
                  phx-click="choose_again"
                  class="btn btn-ghost btn-xs"
                >
                  {if @choosing, do: "Keep this one", else: "Choose a different one"}
                </button>
              </.panel>

              <.panel :if={@picking} id="primary-picker" class={["p-2", @primary && "mt-2"]}>
                <p :if={@primary == nil} class="px-2 pb-1 pt-1 text-xs text-base-content/60">
                  Most attractive first: highest potential, then lowest challenge.
                </p>
                <ul>
                  <li
                    :for={entry <- if(@primary, do: @options, else: @ranked)}
                    class="flex flex-wrap items-center gap-2 rounded-md p-2 text-sm hover:bg-base-200"
                  >
                    <.marker number={entry.number} />
                    <.opportunity_name entry={entry} class="flex-1" />
                    <.quadrant_badge quadrant={entry.quadrant} />
                    <button
                      type="button"
                      id={"make-primary-#{entry.opportunity.id}"}
                      phx-click="make_primary"
                      phx-value-id={entry.opportunity.id}
                      data-confirm={confirm_change_of_primary(@workspace, entry)}
                      class="btn btn-primary btn-xs"
                    >
                      Make primary
                    </button>
                  </li>
                </ul>
              </.panel>
            </section>

            <section :if={@primary} id="options">
              <.part_heading title="Backup and growth options" icon="hero-arrows-pointing-out">
                Build a smart portfolio around your primary market opportunity to mitigate your
                risk and increase your value. Keep at least one backup and one growth option
                open, decide if any option is worth pursuing now, and place the rest in storage.
              </.part_heading>

              <p
                :if={@options == []}
                id="no-options"
                class="rounded-lg border border-dashed border-base-300 px-4 py-8 text-center text-sm text-base-content/60"
              >
                The primary market opportunity is the only one in the set, so there is
                nothing to hold beside it.
                <.link
                  navigate={~p"/projects/#{@workspace.project.id}"}
                  class="text-primary underline"
                >
                  Add more opportunities to the set
                </.link>
              </p>

              <dl
                :if={@options != []}
                class="mb-3 grid gap-x-6 gap-y-2 text-xs text-base-content/70 sm:grid-cols-2"
              >
                <div>
                  <dt class="font-semibold text-base-content">Product relatedness</dt>
                  <dd>
                    To what extent do the products share technological competences, required
                    resources and necessary networks?
                  </dd>
                </div>
                <div>
                  <dt class="font-semibold text-base-content">Market relatedness</dt>
                  <dd>
                    To what extent do the customers share values and benefits, sales channels
                    and word-of-mouth?
                  </dd>
                </div>
                <div>
                  <dt class="font-semibold text-base-content">Backup option</dt>
                  <dd>
                    An attractive market opportunity that does not share major risks with your
                    primary one, to allow for a change in direction.
                  </dd>
                </div>
                <div>
                  <dt class="font-semibold text-base-content">Growth option</dt>
                  <dd>
                    An attractive market opportunity that allows your business to create
                    additional value.
                  </dd>
                </div>
              </dl>

              <ul class="space-y-2">
                <li :for={entry <- @options} id={"option-#{entry.opportunity.id}"}>
                  <.option
                    entry={entry}
                    relatedness_options={@relatedness_options}
                    decision_options={@decision_options}
                  />
                </li>
              </ul>
            </section>
          </div>
        </div>
      </.project_shell>
    </Layouts.app>
    """
  end

  attr :entry, :map, required: true
  attr :relatedness_options, :list, required: true
  attr :decision_options, :list, required: true

  defp option(assigns) do
    assigns = assign(assigns, :opportunity, assigns.entry.opportunity)

    ~H"""
    <.panel class="@container p-3">
      <div class="flex flex-wrap items-center gap-2 text-sm">
        <.marker number={@entry.number} />
        <.opportunity_name entry={@entry} class="flex-1" />
        <.quadrant_badge quadrant={@entry.quadrant} />
      </div>

      <%!-- All four on one line wherever the card is wide enough to hold them. --%>
      <div class="mt-3 grid gap-x-4 gap-y-3 @md:grid-cols-2 @[52rem]:grid-cols-[auto_auto_auto_minmax(0,1fr)]">
        <.field label="Product relatedness">
          <.segmented
            id={"product-relatedness-#{@opportunity.id}"}
            label="Product relatedness"
            options={@relatedness_options}
            value={@opportunity.product_relatedness}
            event="choose"
            phx-value-id={@opportunity.id}
            phx-value-field="product_relatedness"
          />
        </.field>
        <.field label="Market relatedness">
          <.segmented
            id={"market-relatedness-#{@opportunity.id}"}
            label="Market relatedness"
            options={@relatedness_options}
            value={@opportunity.market_relatedness}
            event="choose"
            phx-value-id={@opportunity.id}
            phx-value-field="market_relatedness"
          />
        </.field>
        <.field label="Suitable as">
          <div class="flex gap-1.5">
            <.switch
              id={"backup-#{@opportunity.id}"}
              opportunity_id={@opportunity.id}
              field="backup"
              on={@opportunity.backup}
            >
              Backup
            </.switch>
            <.switch
              id={"growth-#{@opportunity.id}"}
              opportunity_id={@opportunity.id}
              field="growth"
              on={@opportunity.growth}
            >
              Growth
            </.switch>
          </div>
        </.field>
        <.field label="Decision">
          <.segmented
            id={"decision-#{@opportunity.id}"}
            label="Decision"
            options={@decision_options}
            value={@opportunity.decision}
            event="choose"
            equal={false}
            phx-value-id={@opportunity.id}
            phx-value-field="decision"
          />
        </.field>
      </div>

      <p
        :if={AgileFocus.open?(@opportunity) and not (@opportunity.backup or @opportunity.growth)}
        class="mt-2 text-xs text-base-content/60"
      >
        Mark it as a backup or a growth option to see it on the dartboard.
      </p>
    </.panel>
    """
  end

  attr :label, :string, required: true
  slot :inner_block, required: true

  defp field(assigns) do
    ~H"""
    <div>
      <div class="mb-1 text-xs font-medium text-base-content/60">{@label}</div>
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :id, :string, required: true
  attr :opportunity_id, :string, required: true
  attr :field, :string, required: true
  attr :on, :boolean, required: true
  slot :inner_block, required: true

  defp switch(assigns) do
    ~H"""
    <button
      type="button"
      id={@id}
      phx-click="switch"
      phx-value-id={@opportunity_id}
      phx-value-field={@field}
      aria-pressed={to_string(@on)}
      class={[
        "flex items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-medium transition-colors",
        if(@on,
          do: "border-primary bg-primary text-primary-content",
          else: "border-base-300 text-base-content/70 hover:bg-base-200"
        )
      ]}
    >
      <span class={[
        "grid size-3.5 place-items-center rounded-[3px] border",
        if(@on, do: "border-primary-content/60", else: "border-base-content/40")
      ]}>
        <.icon :if={@on} name="hero-check-micro" class="size-3" />
      </span>
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr :id, :string, required: true
  attr :done, :boolean, required: true
  slot :inner_block, required: true

  defp check(assigns) do
    ~H"""
    <li id={@id} data-done={to_string(@done)} class="flex items-start gap-2">
      <.icon
        name={if @done, do: "hero-check-circle-mini", else: "hero-minus-circle-mini"}
        class={["mt-0.5 size-4 shrink-0", if(@done, do: "text-success", else: "text-base-content/30")]}
      />
      <span class={!@done && "text-base-content/60"}>{render_slot(@inner_block)}</span>
      <span class="sr-only">{if @done, do: "(done)", else: "(not yet)"}</span>
    </li>
    """
  end

  # The board is 320 units square with its centre at 160. The primary sits in
  # the bullseye; "pursue now" is the ring around it and "keep open" the ring
  # outside that. Backup options go on the left half and growth options on the
  # right, so an option that is both shows once on each side. What is placed
  # in storage is off the board, listed beneath it.
  @centre 160
  @radii %{pursue_now: 70, keep_open: 123}

  attr :primary, :map, required: true
  attr :options, :list, required: true

  defp dartboard(assigns) do
    open = Enum.filter(assigns.options, &AgileFocus.open?(&1.opportunity))

    pins =
      for decision <- [:pursue_now, :keep_open],
          {side, flag} <- [left: :backup, right: :growth],
          on_ring =
            Enum.filter(
              open,
              &(&1.opportunity.decision == decision and Map.fetch!(&1.opportunity, flag))
            ),
          {entry, index} <- Enum.with_index(on_ring) do
        {x, y} = pin_position(side, Map.fetch!(@radii, decision), index, length(on_ring))
        %{entry: entry, side: side, x: x, y: y}
      end

    assigns =
      assign(assigns,
        pins: pins,
        stored: Enum.filter(assigns.options, &(&1.opportunity.decision == :storage))
      )

    ~H"""
    <svg
      id="dartboard"
      viewBox="0 0 320 320"
      role="img"
      aria-label="Agile Focus Dartboard"
      class="mx-auto mt-3 block w-full max-w-[24rem]"
    >
      <circle cx="160" cy="160" r="150" class="fill-base-200 stroke-base-300" stroke-width="1.5" />
      <circle cx="160" cy="160" r="97" class="fill-base-100 stroke-base-300" stroke-width="1.5" />
      <line
        x1="160"
        y1="10"
        x2="160"
        y2="310"
        class="stroke-base-300"
        stroke-width="1.5"
        stroke-dasharray="4 4"
      />
      <circle cx="160" cy="160" r="43" class="fill-base-100" />
      <circle cx="160" cy="160" r="43" class="fill-primary/15 stroke-primary" stroke-width="1.5" />

      <g class="fill-base-content/60 text-[9px] font-semibold uppercase tracking-wider">
        <text x="6" y="14">Backup options</text>
        <text x="314" y="14" text-anchor="end">Growth options</text>
      </g>
      <g
        text-anchor="middle"
        class="fill-base-content/60 text-[8.5px] font-semibold uppercase tracking-wider"
      >
        <text x="160" y="27" class="stroke-base-200 [paint-order:stroke]" stroke-width="5">
          Keep open
        </text>
        <text x="160" y="80" class="stroke-base-100 [paint-order:stroke]" stroke-width="5">
          Pursue now
        </text>
      </g>

      <g :if={@primary} id="pin-primary">
        <title>{opportunity_text(@primary)}</title>
        <rect x="147" y="141" width="26" height="26" rx="3" class="fill-primary" />
        <text x="160" y="159" text-anchor="middle" class="fill-primary-content text-[13px] font-bold">
          {@primary.number}
        </text>
        <text
          x="160"
          y="183"
          text-anchor="middle"
          class="fill-primary text-[8.5px] font-semibold uppercase tracking-wider"
        >
          Primary
        </text>
      </g>
      <text
        :if={!@primary}
        x="160"
        y="163"
        text-anchor="middle"
        class="fill-primary text-[8.5px] font-semibold uppercase tracking-wider"
      >
        Primary
      </text>

      <g
        :for={pin <- @pins}
        id={"pin-#{pin.side}-#{pin.entry.opportunity.id}"}
        data-decision={pin.entry.opportunity.decision}
      >
        <title>{opportunity_text(pin.entry)}</title>
        <rect
          x={pin.x - 11}
          y={pin.y - 11}
          width="22"
          height="22"
          rx="3"
          class="fill-sky-200 stroke-sky-400"
        />
        <text x={pin.x} y={pin.y + 4} text-anchor="middle" class="fill-sky-950 text-[11px] font-bold">
          {pin.entry.number}
        </text>
      </g>
    </svg>

    <div :if={@stored != []} id="storage" class="mt-3 flex flex-wrap items-center gap-1.5 text-xs">
      <span class="font-semibold uppercase tracking-wider text-base-content/60">In storage</span>
      <span :for={entry <- @stored} title={opportunity_text(entry)}>
        <.marker number={entry.number} />
        <span class="sr-only">{opportunity_text(entry)}</span>
      </span>
    </div>
    """
  end

  # Spreads the pins of one ring's half evenly about the horizontal, never
  # further than 65 degrees to either side so that they clear the ring labels.
  defp pin_position(side, radius, index, count) do
    step = min(if(radius < 100, do: 38, else: 24), 130 / max(count - 1, 1))
    offset = (index - (count - 1) / 2) * step
    degrees = if side == :left, do: 180 + offset, else: -offset
    radians = degrees * :math.pi() / 180

    {Float.round(@centre + radius * :math.cos(radians), 1),
     Float.round(@centre - radius * :math.sin(radians), 1)}
  end
end
