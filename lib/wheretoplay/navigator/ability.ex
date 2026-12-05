defmodule Wheretoplay.Navigator.Ability do
  @moduledoc """
  A core ability or technological element of the venture, described apart
  from any product.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  sqlite do
    table "abilities"
    repo Wheretoplay.Repo

    references do
      reference :project, on_delete: :delete
    end
  end

  actions do
    defaults [
      :read,
      :destroy,
      create: [:name, :properties, :project_id],
      update: [:name, :properties]
    ]
  end

  attributes do
    uuid_v7_primary_key :id

    attribute :name, :string do
      allow_nil? false
      public? true
      constraints max_length: 120
    end

    attribute :properties, :string do
      description "The ability's functions and properties, one to a line."
      public? true
      constraints max_length: 4000, trim?: false
    end

    timestamps()
  end

  relationships do
    belongs_to :project, Wheretoplay.Navigator.Project do
      allow_nil? false
      attribute_writable? true
    end
  end
end
