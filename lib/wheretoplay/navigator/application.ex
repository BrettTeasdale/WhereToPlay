defmodule Wheretoplay.Navigator.Application do
  @moduledoc """
  Something the venture could offer with its abilities.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  sqlite do
    table "applications"
    repo Wheretoplay.Repo

    references do
      reference :project, on_delete: :delete
    end
  end

  actions do
    defaults [:read, :destroy, create: [:name, :project_id], update: [:name]]
  end

  attributes do
    uuid_v7_primary_key :id

    attribute :name, :string do
      allow_nil? false
      public? true
      constraints max_length: 120
    end

    timestamps()
  end

  relationships do
    belongs_to :project, Wheretoplay.Navigator.Project do
      allow_nil? false
      attribute_writable? true
    end

    has_many :customers, Wheretoplay.Navigator.Customer do
      sort inserted_at: :asc, id: :asc
    end
  end
end
