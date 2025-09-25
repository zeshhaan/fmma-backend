defmodule Fmma.Facilities.Room do
  @moduledoc """
  Represents a room within a zone. This is where most inspections happen.
  Rooms contain assets that need to be inspected.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "rooms"
    repo Fmma.Repo
  end
  
  graphql do
    type :room
    queries do
      list :rooms, :read
      get :room, :read
    end
    mutations do
      create :create_room, :create
      update :update_room, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :room_type, :string, allow_nil?: false, public?: true  # "classroom", "office", "lab", "bathroom", "storage", "corridor"
    attribute :capacity_persons, :integer, public?: true
    attribute :area_sqm, :decimal, public?: true
    attribute :has_windows, :boolean, default: true, public?: true
    attribute :has_air_conditioning, :boolean, default: false, public?: true
    attribute :description, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :zone, Fmma.Facilities.Zone do
      public? true
      allow_nil? false
    end
    
    has_many :assets, Fmma.Facilities.Asset do
      public? true
    end
  end
  
  identities do
    identity :unique_room_in_zone, [:zone_id, :code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [
        :name, :code, :room_type, :capacity_persons, :area_sqm,
        :has_windows, :has_air_conditioning, :description, :zone_id
      ]
      primary? true
    end
    
    read :by_zone do
      argument :zone_id, :uuid, allow_nil?: false
      filter expr(zone_id == ^arg(:zone_id))
    end
    
    read :by_building do
      argument :building_id, :uuid, allow_nil?: false
      filter expr(zone.building_id == ^arg(:building_id))
    end
    
    read :by_floor do
      argument :building_id, :uuid, allow_nil?: false
      argument :floor_number, :integer, allow_nil?: false
      filter expr(zone.building_id == ^arg(:building_id) and zone.floor_number == ^arg(:floor_number))
    end
    
    read :by_room_type do
      argument :room_type, :string, allow_nil?: false
      filter expr(room_type == ^arg(:room_type))
    end
    
    read :with_air_conditioning do
      filter expr(has_air_conditioning == true)
    end
    
    read :classrooms do
      filter expr(room_type == "classroom")
    end
  end
  
  validations do
    validate one_of(:room_type, [
      "classroom", "office", "laboratory", "library", "bathroom", "storage", 
      "corridor", "staircase", "entrance", "reception", "meeting_room", 
      "teacher_lounge", "cafeteria", "kitchen", "clinic", "prayer_room"
    ])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:capacity_persons, greater_than: 0)
    validate numericality(:area_sqm, greater_than: 0)
  end
end