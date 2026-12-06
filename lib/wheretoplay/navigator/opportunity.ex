defmodule Wheretoplay.Navigator.Opportunity do
  @moduledoc """
  A market opportunity placed in the project's Market Opportunity Set: one
  customer together with the application that customer belongs to.

  Worksheet 2 is kept in its two assessments, the preliminary one and the one
  made after customer research. For worksheet 3 it carries either the mark of
  being the primary market opportunity or how it stands against the primary.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  alias Wheretoplay.Navigator.Changes
  alias Wheretoplay.Navigator.Decision
  alias Wheretoplay.Navigator.Relatedness

  @strategy [:product_relatedness, :market_relatedness, :backup, :growth, :decision]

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
      change Changes.StartAssessments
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

    has_many :assessments, Wheretoplay.Navigator.Assessment
  end

  identities do
    identity :one_per_customer, [:customer_id]
  end
end
