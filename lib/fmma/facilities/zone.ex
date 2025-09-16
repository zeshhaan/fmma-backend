defmodule Fmma.Facilities.Zone do
  @moduledoc """
  Represents a zone within a building (e.g., admin area, classroom block, laboratory wing).
  Zones help organize rooms logically within a building.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "zones"
    repo Fmma.Repo
  end
  
  graphql do
    type :zone
    queries do
      list :zones, :read
      get :zone, :read
    end
    mutations do
      create :create_zone, :create
      update :update_zone, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :zone_type, :string, allow_nil?: false, public?: true  # "administration", "classroom", "laboratory", "common", "service"
    attribute :floor_number, :integer, allow_nil?: false, public?: true
    attribute :description, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :building, Fmma.Facilities.Building do
      public? true
      allow_nil? false
    end
    
    has_many :rooms, Fmma.Facilities.Room do
      public? true
    end
  end
  
  identities do
    identity :unique_zone_in_building, [:building_id, :code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:name, :code, :zone_type, :floor_number, :description, :building_id]
      primary? true
    end
    
    read :by_building do
      argument :building_id, :uuid, allow_nil?: false
      filter expr(building_id == ^arg(:building_id))
    end
    
    read :by_floor do
      argument :building_id, :uuid, allow_nil?: false
      argument :floor_number, :integer, allow_nil?: false
      filter expr(building_id == ^arg(:building_id) and floor_number == ^arg(:floor_number))
    end
    
    read :by_zone_type do
      argument :zone_type, :string, allow_nil?: false
      filter expr(zone_type == ^arg(:zone_type))
    end
  end
  
  validations do
    validate one_of(:zone_type, ["administration", "classroom", "laboratory", "library", "common", "service", "storage", "cafeteria"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:floor_number, greater_than_or_equal_to: 0)
  end
end