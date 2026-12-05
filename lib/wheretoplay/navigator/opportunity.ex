defmodule Wheretoplay.Navigator.Opportunity do
  @moduledoc """
  A market opportunity placed in the project's Market Opportunity Set: one
  customer together with the application that customer belongs to.

  It carries the ratings of worksheet 2 and, for worksheet 3, either the mark
  of being the primary market opportunity or how it stands against the primary.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  alias Wheretoplay.Navigator.Calculations.Overall
  alias Wheretoplay.Navigator.Changes
  alias Wheretoplay.Navigator.Decision
  alias Wheretoplay.Navigator.Rating
  alias Wheretoplay.Navigator.Relatedness

  @potential_factors [:compelling_reason, :market_volume, :economic_viability]
  @challenge_factors [:implementation_obstacles, :time_to_revenue, :external_risks]
  @factors @potential_factors ++ @challenge_factors
  @notes Enum.map(@factors, &:"#{&1}_notes")
  @strategy [:product_relatedness, :market_relatedness, :backup, :growth, :decision]

  @doc "The three factors rated on a side of worksheet 2, `:potential` or `:challenge`."
  def factors(:potential), do: @potential_factors
  def factors(:challenge), do: @challenge_factors

  @doc "The attribute holding a side's overall rating when it is set by hand."
  def overall_attribute(:potential), do: :overall_potential
  def overall_attribute(:challenge), do: :overall_challenge

  @doc "The attribute holding the notes on a factor."
  def notes_attribute(factor) when factor in @factors, do: :"#{factor}_notes"

  sqlite do
    table "opportunities"
    repo Wheretoplay.Repo

    references do
      reference :project, on_delete: :delete
      reference :customer, on_delete: :delete
    end
  end

  actions do
    defaults [:read]

    create :add_to_set do
      description "Places a customer, with its application, in the Market Opportunity Set."
      accept [:customer_id]

      change Changes.TakeProjectFromCustomer
    end

    update :rate do
      description "Worksheet 2: rates factors, keeps notes on them, sets an overall rating."
      accept @factors ++ @notes ++ [:overall_potential, :overall_challenge]
    end

    update :assess do
      description "Worksheet 3: how the opportunity stands against the primary one."
      accept @strategy

      validate attribute_equals(:primary, false) do
        message "is the primary market opportunity"
      end
    end

    update :make_primary do
      description "Makes this the primary market opportunity, in place of any other."
      accept []
      require_atomic? false

      change Changes.ResetStrategyOfOthers
      change set_attribute(:primary, true)
      change set_attribute(:product_relatedness, nil)
      change set_attribute(:market_relatedness, nil)
      change set_attribute(:backup, false)
      change set_attribute(:growth, false)
      change set_attribute(:decision, nil)
    end

    update :reset_strategy do
      description "Clears worksheet 3 for the opportunity."
      accept []

      change set_attribute(:primary, false)
      change set_attribute(:product_relatedness, nil)
      change set_attribute(:market_relatedness, nil)
      change set_attribute(:backup, false)
      change set_attribute(:growth, false)
      change set_attribute(:decision, nil)
    end

    destroy :destroy do
      description "Takes the opportunity out of the Market Opportunity Set."
      primary? true
      require_atomic? false

      change {Changes.ResetStrategyOfOthers, only_when_primary?: true}
    end
  end

  attributes do
    uuid_v7_primary_key :id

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

    attribute :primary, :boolean do
      description "Whether this is the project's primary market opportunity."
      allow_nil? false
      default false
      public? true
    end

    attribute :product_relatedness, Relatedness, public?: true
    attribute :market_relatedness, Relatedness, public?: true

    attribute :backup, :boolean do
      allow_nil? false
      default false
      public? true
    end

    attribute :growth, :boolean do
      allow_nil? false
      default false
      public? true
    end

    attribute :decision, Decision, public?: true

    timestamps()
  end

  relationships do
    belongs_to :project, Wheretoplay.Navigator.Project do
      allow_nil? false
    end

    belongs_to :customer, Wheretoplay.Navigator.Customer do
      allow_nil? false
      attribute_writable? true
    end
  end

  calculations do
    calculate :potential, Rating, {Overall, side: :potential}
    calculate :challenge, Rating, {Overall, side: :challenge}
  end

  identities do
    identity :one_per_customer, [:customer_id]
  end
end
