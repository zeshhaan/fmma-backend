defmodule Fmma.Facilities.ExternalAsset do
  @moduledoc """
  Represents assets in external areas that require inspection.
  Based on SOP requirements for gates, fencing, CCTV, irrigation systems, etc.

  External assets are different from indoor assets as they face weather,
  security, and accessibility requirements.
  """

  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]

  postgres do
    table "external_assets"
    repo Fmma.Repo

    identity_wheres_to_sql [
      unique_serial_number: "serial_number IS NOT NULL"
    ]
  end

  graphql do
    type :external_asset
    queries do
      list :external_assets, :read
      get :external_asset, :read
    end
    mutations do
      create :create_external_asset, :create
      update :update_external_asset, :update
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :asset_type, :string, allow_nil?: false, public?: true
    attribute :asset_category, :string, allow_nil?: false, public?: true
    attribute :brand, :string, public?: true
    attribute :model, :string, public?: true
    attribute :serial_number, :string, public?: true
    attribute :installation_date, :date, public?: true
    attribute :warranty_expiry_date, :date, public?: true
    attribute :condition_status, :string, default: "good", public?: true
    attribute :maintenance_schedule, :string, public?: true
    attribute :weather_protection_rating, :string, public?: true  # "none", "basic", "weatherproof", "waterproof"
    attribute :security_level, :string, default: "standard", public?: true  # "standard", "high", "critical"
    attribute :is_safety_critical, :boolean, default: false, public?: true
    attribute :is_monitored, :boolean, default: false, public?: true  # Connected to monitoring systems
    attribute :inspection_notes, :string, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  relationships do
    belongs_to :external_section, Fmma.Facilities.ExternalSection do
      public? true
      allow_nil? false
    end
  end

  identities do
    identity :unique_external_asset_in_section, [:external_section_id, :code]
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
        :condition_status, :maintenance_schedule, :weather_protection_rating,
        :security_level, :is_safety_critical, :is_monitored,
        :inspection_notes, :external_section_id
      ]
      primary? true
    end

    read :by_external_section do
      argument :external_section_id, :uuid, allow_nil?: false
      filter expr(external_section_id == ^arg(:external_section_id))
    end

    read :by_asset_type do
      argument :asset_type, :string, allow_nil?: false
      filter expr(asset_type == ^arg(:asset_type))
    end

    read :by_category do
      argument :asset_category, :string, allow_nil?: false
      filter expr(asset_category == ^arg(:asset_category))
    end

    read :safety_critical_external do
      filter expr(is_safety_critical == true)
    end

    read :monitored_assets do
      filter expr(is_monitored == true)
    end

    read :by_security_level do
      argument :security_level, :string, allow_nil?: false
      filter expr(security_level == ^arg(:security_level))
    end

    read :weatherproof_assets do
      filter expr(weather_protection_rating in ["weatherproof", "waterproof"])
    end
  end

  # External asset types based on SOP requirements
  @security_assets [
    "main_gate", "pedestrian_gate", "fence_section", "boundary_wall",
    "cctv_camera_external", "access_control_panel", "intercom_gate",
    "security_lighting", "barrier_gate", "guard_booth"
  ]

  @landscape_assets [
    "irrigation_system", "sprinkler_head", "irrigation_controller", "drainage_grate",
    "landscape_lighting", "garden_bed", "tree", "lawn_area", "plant_container"
  ]

  @infrastructure_assets [
    "parking_surface", "walkway", "sidewalk", "road_marking", "signage_pole",
    "flag_pole", "utility_pole", "transformer", "electrical_box_external",
    "water_meter", "gas_meter"
  ]

  @sports_assets [
    "basketball_court", "football_field", "playground_equipment", "sports_lighting",
    "scoreboard", "bleachers", "goal_posts", "court_markings"
  ]

  @all_external_asset_types @security_assets ++ @landscape_assets ++ @infrastructure_assets ++ @sports_assets

  alias Fmma.Facilities.AssetTypes

  validations do
    validate one_of(:asset_type, @all_external_asset_types)
    validate one_of(:asset_category, ["security", "landscape", "infrastructure", "sports"])
    validate one_of(:condition_status, ["excellent", "good", "fair", "poor", "critical"])
    validate one_of(:maintenance_schedule, ["daily", "weekly", "monthly", "quarterly", "annually", "as_needed"])
    validate one_of(:weather_protection_rating, ["none", "basic", "weatherproof", "waterproof"])
    validate one_of(:security_level, ["standard", "high", "critical"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:area_sqm, greater_than: 0)
  end
end