defmodule Wheretoplay.Navigator.Customer do
  @moduledoc """
  A customer group that may need an application, or a narrower segment of
  another customer. Every customer carries its application, however deep it
  sits, so an application's whole tree is read in one go.
  """
  use Ash.Resource,
    otp_app: :wheretoplay,
    domain: Wheretoplay.Navigator,
    data_layer: AshSqlite.DataLayer

  sqlite do
    table "customers"
    repo Wheretoplay.Repo

    references do
      reference :application, on_delete: :delete
      reference :parent, on_delete: :delete
    end
  end

  actions do
    defaults [:read, :destroy, create: [:name, :application_id], update: [:name]]

    create :create_segment do
      description "Adds a narrower segment beneath another customer."
      accept [:name, :parent_id]

      validate present(:parent_id)
      change Wheretoplay.Navigator.Changes.TakeApplicationFromParent
    end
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
    belongs_to :application, Wheretoplay.Navigator.Application do
      allow_nil? false
      attribute_writable? true
    end

    belongs_to :parent, __MODULE__ do
      attribute_writable? true
    end

    has_many :segments, __MODULE__ do
      destination_attribute :parent_id
      sort inserted_at: :asc, id: :asc
    end

    has_one :opportunity, Wheretoplay.Navigator.Opportunity
  end
end
