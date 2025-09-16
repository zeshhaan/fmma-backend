defmodule Fmma.Facilities.Cluster do
  @moduledoc """
  Represents a cluster within a province.
  Each FM Manager oversees multiple clusters within a province.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "clusters"
    repo Fmma.Repo
  end
  
  graphql do
    type :cluster
    queries do
      list :clusters, :read
      get :cluster, :read
    end
    mutations do
      create :create_cluster, :create
      update :update_cluster, :update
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
    belongs_to :province, Fmma.Facilities.Province do
      public? true
      allow_nil? false
    end
    
    has_many :groups, Fmma.Facilities.Group do
      public? true
    end
  end
  
  identities do
    identity :unique_cluster_in_province, [:province_id, :code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:name, :code, :description, :province_id]
      primary? true
    end
    
    read :by_province do
      argument :province_id, :uuid, allow_nil?: false
      filter expr(province_id == ^arg(:province_id))
    end
  end
  
  validations do
    validate match(:code, ~r/^[A-Z0-9_]+$/)
  end
end