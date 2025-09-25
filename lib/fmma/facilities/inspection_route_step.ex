defmodule Fmma.Facilities.InspectionRouteStep do
  @moduledoc """
  Individual steps in an inspection route providing detailed guidance for agents.
  
  Each step represents a specific location/area to inspect with:
  - Clear instructions for what to check
  - Expected assets and their conditions
  - Estimated time for completion
  - Photo requirements
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "inspection_route_steps"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # Step identification and order
    attribute :step_order, :integer, allow_nil?: false, public?: true
    attribute :step_name, :string, allow_nil?: false, public?: true
    attribute :step_code, :string, allow_nil?: false, public?: true
    attribute :step_type, :string, allow_nil?: false, public?: true  # "plot_overview", "building", "zone", "room", "external_grounds"
    
    # Location context (flexible - can link to any level)
    attribute :building_id, :uuid, public?: true
    attribute :zone_id, :uuid, public?: true  
    attribute :room_id, :uuid, public?: true
    attribute :location_description, :string, public?: true  # For external areas not in building hierarchy
    
    # Step guidance
    attribute :instructions, :string, allow_nil?: false, public?: true
    attribute :estimated_minutes, :integer, allow_nil?: false, public?: true
    attribute :priority_level, :string, default: "standard", public?: true  # "low", "standard", "high", "critical"
    
    # Asset expectations
    attribute :expected_asset_count, :integer, default: 0, public?: true
    attribute :expected_asset_types, {:array, :string}, public?: true
    attribute :mandatory_checks, {:array, :string}, public?: true  # ["hvac_functionality", "safety_equipment", "cleanliness"]
    
    # Photo requirements
    attribute :photo_required, :boolean, default: false, public?: true
    attribute :photo_types_required, {:array, :string}, public?: true  # ["overview", "defect", "general"]
    attribute :min_photos_required, :integer, default: 0, public?: true
    
    # Navigation assistance
    attribute :gps_waypoint_lat, :decimal, public?: true
    attribute :gps_waypoint_lng, :decimal, public?: true
    attribute :navigation_notes, :string, public?: true  # "Turn left after main staircase"
    
    # Completion criteria
    attribute :completion_criteria, :string, public?: true
    attribute :is_optional, :boolean, default: false, public?: true
    attribute :skip_conditions, :string, public?: true  # "Skip if building under renovation"
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :inspection_route, Fmma.Facilities.InspectionRoute do
      public? true
      allow_nil? false
    end
    
    belongs_to :building, Fmma.Facilities.Building do
      public? true
      allow_nil? true
    end
    
    belongs_to :zone, Fmma.Facilities.Zone do
      public? true
      allow_nil? true
    end
    
    belongs_to :room, Fmma.Facilities.Room do
      public? true
      allow_nil? true
    end
  end
  
  identities do
    identity :unique_step_in_route, [:inspection_route_id, :step_order]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:step_order, :step_name, :step_code, :step_type, :building_id,
              :zone_id, :room_id, :location_description, :instructions,
              :estimated_minutes, :priority_level, :expected_asset_count,
              :expected_asset_types, :mandatory_checks, :photo_required,
              :photo_types_required, :min_photos_required, :gps_waypoint_lat,
              :gps_waypoint_lng, :navigation_notes, :completion_criteria,
              :is_optional, :skip_conditions, :inspection_route_id]
      primary? true
    end
    
    read :by_route do
      argument :inspection_route_id, :uuid, allow_nil?: false
      filter expr(inspection_route_id == ^arg(:inspection_route_id))
      prepare build(sort: [step_order: :asc])
    end
    
    read :by_step_type do
      argument :step_type, :string, allow_nil?: false
      filter expr(step_type == ^arg(:step_type))
    end
    
    read :mandatory_steps do
      filter expr(is_optional == false)
    end
    
    read :photo_required_steps do
      filter expr(photo_required == true)
    end
    
    read :high_priority_steps do
      filter expr(priority_level in ["high", "critical"])
    end
  end
  
  # Calculate total route time - will be implemented when needed
  
  validations do
    validate one_of(:step_type, ["plot_overview", "building", "zone", "room", "external_grounds", "specialty_area"])
    validate one_of(:priority_level, ["low", "standard", "high", "critical"])
    validate numericality(:step_order, greater_than: 0)
    validate numericality(:estimated_minutes, greater_than: 0, less_than: 120)  # Max 2 hours per step
    validate numericality(:expected_asset_count, greater_than_or_equal_to: 0)
    validate numericality(:min_photos_required, greater_than_or_equal_to: 0, less_than: 20)
    validate numericality(:gps_waypoint_lat, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:gps_waypoint_lng, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate match(:step_code, ~r/^[A-Z0-9_]+$/)
  end
end