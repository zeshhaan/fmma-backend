defmodule Fmma.Facilities.Group do
  @moduledoc """
  Represents a group within a cluster.
  Each FM Engineer (Supervisor) oversees one or more groups.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "groups"
    repo Fmma.Repo
  end
  
  graphql do
    type :group
    queries do
      list :groups, :read
      get :group, :read
    end
    mutations do
      create :create_group, :create
      update :update_group, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :description, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :cluster, Fmma.Facilities.Cluster do
      public? true
      allow_nil? false
    end
    
    has_many :schools, Fmma.Facilities.School do
      public? true
    end
  end
  
  identities do
    identity :unique_group_in_cluster, [:cluster_id, :code]
  end
  
  actions do
    defaults [:update, :destroy]

    read :read do
      primary? true
      pagination do
        required? true
        offset? true
        keyset? true
        countable true
        default_limit 50
        max_page_size 200
      end
    end
    
    create :create do
      accept [:name, :code, :description, :cluster_id]
      primary? true
    end
    
    read :by_cluster do
      argument :cluster_id, :uuid, allow_nil?: false
      filter expr(cluster_id == ^arg(:cluster_id))
    end
    
    read :by_province do
      argument :province_id, :uuid, allow_nil?: false
      prepare build(load: [:cluster])
      filter expr(cluster.province_id == ^arg(:province_id))
    end
  end
  
  validations do
    validate match(:code, ~r/^[A-Z0-9_]+$/)
  end
end