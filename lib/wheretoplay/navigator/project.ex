defmodule Wheretoplay.Navigator.Project do
  @moduledoc """
  One run through the three worksheets.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  sqlite do
    table "projects"
    repo Wheretoplay.Repo
  end

  actions do
    defaults [:read, :destroy, create: [:name, :description], update: [:name, :description]]

    read :list do
      prepare build(
                sort: [inserted_at: :desc, id: :desc],
                load: [:ability_count, :application_count, :opportunity_count, :primary_chosen]
              )
    end

    read :workspace do
      description "A project with everything the worksheets show."

      prepare build(
                load: [
                  abilities: [],
                  applications: [:customers],
                  opportunities: [assessments: [:potential, :challenge]]
                ]
              )
    end
  end

  attributes do
    uuid_v7_primary_key :id

    attribute :name, :string do
      allow_nil? false
      public? true
      constraints max_length: 120
    end

    attribute :description, :string do
      public? true
      constraints max_length: 2000
    end

    timestamps()
  end

  relationships do
    has_many :abilities, Wheretoplay.Navigator.Ability do
      sort inserted_at: :asc, id: :asc
    end

    has_many :applications, Wheretoplay.Navigator.Application do
      sort inserted_at: :asc, id: :asc
    end

    has_many :opportunities, Wheretoplay.Navigator.Opportunity do
      sort inserted_at: :asc, id: :asc
    end
  end

  aggregates do
    count :ability_count, :abilities
    count :application_count, :applications
    count :opportunity_count, :opportunities

    exists :primary_chosen, :opportunities do
      filter expr(primary == true)
    end
  end
end
