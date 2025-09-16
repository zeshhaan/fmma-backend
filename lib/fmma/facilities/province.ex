defmodule Fmma.Facilities.Province do
  @moduledoc """
  Represents a province in the geographical hierarchy (Makkah, Madinah).
  Top level of the facility management structure.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "provinces"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  # GraphQL configuration removed - using RPC as primary API
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :description, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    has_many :clusters, Fmma.Facilities.Cluster do
      public? true
    end
  end
  
  identities do
    identity :unique_name, [:name]
    identity :unique_code, [:code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:name, :code, :description]
      primary? true
    end
    
    read :by_name do
      argument :name, :string, allow_nil?: false
      filter expr(name == ^arg(:name))
      get? true
    end
  end
  
  validations do
    validate match(:code, ~r/^[A-Z0-9_]+$/)
  end
end