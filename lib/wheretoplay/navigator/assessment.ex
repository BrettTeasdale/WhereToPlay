defmodule Wheretoplay.Navigator.Assessment do
  @moduledoc """
  One pass through worksheet 2 for a market opportunity: a rating and notes
  for each of the six factors, and the overall potential and challenge.

  Every opportunity has two from the moment it enters the set, one for each
  `Wheretoplay.Navigator.Stage`: the preliminary assessment and the one made
  after customer research.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  alias Wheretoplay.Navigator.Calculations.Overall
  alias Wheretoplay.Navigator.Changes
  alias Wheretoplay.Navigator.Rating
  alias Wheretoplay.Navigator.Stage

  @potential_factors [:compelling_reason, :market_volume, :economic_viability]
  @challenge_factors [:implementation_obstacles, :time_to_revenue, :external_risks]
  @factors @potential_factors ++ @challenge_factors
  @notes Enum.map(@factors, &:"#{&1}_notes")
  @overall [:overall_potential, :overall_challenge]

  @doc "The three factors rated on a side of worksheet 2, `:potential` or `:challenge`."
  def factors(:potential), do: @potential_factors
  def factors(:challenge), do: @challenge_factors

  @doc "All six factors, potential first."
  def factors, do: @factors

  @doc "The attribute holding a side's overall rating when it is set by hand."
  def overall_attribute(:potential), do: :overall_potential
  def overall_attribute(:challenge), do: :overall_challenge

  @doc "Every attribute that holds a rating: the six factors and the two set by hand."
  def ratings, do: @factors ++ @overall

  @doc "The attribute holding the notes on a factor."
  def notes_attribute(factor) when factor in @factors, do: :"#{factor}_notes"

  sqlite do
    table "assessments"
    repo Wheretoplay.Repo

    references do
      reference :opportunity, on_delete: :delete
    end
  end

  actions do
    defaults [:read]

    create :start do
      description "An empty assessment, made with the opportunity it belongs to."
      accept [:opportunity_id, :stage]
    end

    update :rate do
      description "Rates factors, keeps notes on them, sets an overall rating."
      accept @factors ++ @notes ++ @overall
    end

    update :start_from_preliminary do
      description """
      Gives the assessment after customer research the ratings of the
      preliminary one, to be changed where the research says otherwise. Notes
      are not taken over: they say what each rating rests on.
      """

      accept []
      require_atomic? false

      validate attribute_equals(:stage, :researched) do
        message "is the preliminary assessment itself"
      end

      change Changes.TakePreliminaryRatings
    end
  end

  attributes do
    uuid_v7_primary_key :id

    attribute :stage, Stage do
      allow_nil? false
      public? true
    end

    for factor <- @factors do
      attribute factor, Rating, public?: true
    end

    for notes <- @notes do
      attribute notes, :string, public?: true, constraints: [max_length: 4000]
    end

    attribute :overall_potential, Rating do
      description "Set by hand; while nil the overall potential follows the three factors."
      public? true
    end

    attribute :overall_challenge, Rating do
      description "Set by hand; while nil the overall challenge follows the three factors."
      public? true
    end

    timestamps()
  end

  relationships do
    belongs_to :opportunity, Wheretoplay.Navigator.Opportunity do
      allow_nil? false
      attribute_writable? true
    end
  end

  calculations do
    calculate :potential, Rating, {Overall, side: :potential}
    calculate :challenge, Rating, {Overall, side: :challenge}
  end

  identities do
    identity :one_per_stage, [:opportunity_id, :stage]
  end
end
