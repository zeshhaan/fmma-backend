defmodule Fmma.Facilities.Asset do
  @moduledoc """
  Represents an individual asset within a room that needs to be inspected.
  This is the most granular level in the facility hierarchy.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "assets"
    repo Fmma.Repo
    
    identity_wheres_to_sql [
      unique_serial_number: "serial_number IS NOT NULL"
    ]
  end
  
  graphql do
    type :asset
    queries do
      list :assets, :read
      get :asset, :read
    end
    mutations do
      create :create_asset, :create
      update :update_asset, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :asset_type, :string, allow_nil?: false, public?: true
    attribute :asset_category, :string, allow_nil?: false, public?: true  # "civil", "mep", "ffe", "soft_services"
    attribute :brand, :string, public?: true
    attribute :model, :string, public?: true
    attribute :serial_number, :string, public?: true
    attribute :installation_date, :date, public?: true
    attribute :warranty_expiry_date, :date, public?: true
    attribute :condition_status, :string, default: "good", public?: true  # "excellent", "good", "fair", "poor", "critical"
    attribute :maintenance_schedule, :string, public?: true  # "daily", "weekly", "monthly", "quarterly", "annually"
    attribute :is_critical, :boolean, default: false, public?: true  # Critical for safety/operations
    attribute :inspection_notes, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :room, Fmma.Facilities.Room do
      public? true
      allow_nil? false
    end
  end
  
  identities do
    identity :unique_asset_in_room, [:room_id, :code]
    identity :unique_serial_number, [:serial_number] do
      where expr(not is_nil(serial_number))
    end
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [
        :name, :code, :asset_type, :asset_category, :brand, :model,
        :serial_number, :installation_date, :warranty_expiry_date,
        :condition_status, :maintenance_schedule, :is_critical,
        :inspection_notes, :room_id
      ]
      primary? true
    end
    
    read :by_room do
      argument :room_id, :uuid, allow_nil?: false
      filter expr(room_id == ^arg(:room_id))
    end
    
    read :by_asset_type do
      argument :asset_type, :string, allow_nil?: false
      filter expr(asset_type == ^arg(:asset_type))
    end
    
    read :by_category do
      argument :asset_category, :string, allow_nil?: false
      filter expr(asset_category == ^arg(:asset_category))
    end
    
    read :critical_assets do
      filter expr(is_critical == true)
    end
    
    read :by_condition do
      argument :condition_status, :string, allow_nil?: false
      filter expr(condition_status == ^arg(:condition_status))
    end
    
    read :warranty_expiring_soon do
      argument :days_ahead, :integer, default: 30
      # This would need proper date arithmetic in a real implementation
      filter expr(warranty_expiry_date <= fragment("CURRENT_DATE + INTERVAL '? days'", ^arg(:days_ahead)))
    end
  end
  
  # Define asset types based on FMMA specification
  @civil_assets [
    "wall", "ceiling", "floor", "door", "window", "roof", "plaster", 
    "paint", "tile", "stairs", "handrail"
  ]
  
  @mep_assets [
    "air_conditioner", "hvac_unit", "duct", "fan", "light_fixture", 
    "switch", "socket", "electrical_panel", "wiring", "faucet", 
    "toilet", "sink", "pipe", "drain", "water_heater", "pump"
  ]
  
  @ffe_assets [
    "desk", "chair", "board", "shelf", "cabinet", "wardrobe", 
    "projector", "computer", "printer", "tv", "speaker"
  ]
  
  @soft_service_assets [
    "fire_extinguisher", "emergency_light", "exit_sign", "cctv_camera", 
    "access_control", "alarm", "intercom"
  ]
  
  @all_asset_types @civil_assets ++ @mep_assets ++ @ffe_assets ++ @soft_service_assets
  
  validations do
    validate one_of(:asset_type, @all_asset_types)
    validate one_of(:asset_category, ["civil", "mep", "ffe", "soft_services"])
    validate one_of(:condition_status, ["excellent", "good", "fair", "poor", "critical"])
    validate one_of(:maintenance_schedule, ["daily", "weekly", "monthly", "quarterly", "annually", "as_needed"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    
    # Note: Custom validation for asset category/type matching would need proper implementation
    # For now, this constraint is handled at the application level
  end
end