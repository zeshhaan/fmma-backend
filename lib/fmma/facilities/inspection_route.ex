defmodule Fmma.Facilities.InspectionRoute do
  @moduledoc """
  Defines the optimal inspection sequence for a layout template.
  
  Provides step-by-step guidance for agents to ensure:
  - Complete coverage of all areas
  - Consistent inspection quality across schools
  - Optimized time management
  - Standardized route for similar school layouts
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "inspection_routes"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # Route identification
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :version, :string, default: "1.0", public?: true
    attribute :description, :string, public?: true
    
    # Route metadata
    attribute :total_estimated_minutes, :integer, allow_nil?: false, public?: true
    attribute :total_checkpoints, :integer, allow_nil?: false, public?: true
    attribute :route_difficulty, :string, default: "standard", public?: true  # "easy", "standard", "complex"
    
    # Route optimization
    attribute :start_location_type, :string, default: "main_entrance", public?: true
    attribute :end_location_type, :string, default: "exit_gate", public?: true
    attribute :optimization_strategy, :string, default: "shortest_path", public?: true
    
    # Status and validation
    attribute :is_approved, :boolean, default: false, public?: true
    attribute :approved_by_user_id, :uuid, public?: true
    attribute :approved_at, :utc_datetime, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :layout_template, Fmma.Facilities.LayoutTemplate do
      public? true
      allow_nil? false
    end
    
    belongs_to :approved_by, Fmma.Accounts.User do
      public? true
      allow_nil? true
    end
    
    has_many :route_steps, Fmma.Facilities.InspectionRouteStep do
      public? true
    end
  end
  
  identities do
    identity :unique_route_per_template, [:layout_template_id, :code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:name, :code, :version, :description, :total_estimated_minutes,
              :total_checkpoints, :route_difficulty, :start_location_type,
              :end_location_type, :optimization_strategy, :layout_template_id]
      primary? true
    end
    
    read :by_template do
      argument :layout_template_id, :uuid, allow_nil?: false
      filter expr(layout_template_id == ^arg(:layout_template_id))
    end
    
    read :approved_routes do
      filter expr(is_approved == true and is_active == true)
    end
    
    read :by_difficulty do
      argument :difficulty, :string, allow_nil?: false
      filter expr(route_difficulty == ^arg(:difficulty))
    end
    
    update :approve_route do
      argument :approved_by_user_id, :uuid, allow_nil?: false
      require_atomic? false
      
      change set_attribute(:is_approved, true)
      change set_attribute(:approved_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        user_id = Ash.Changeset.get_argument(changeset, :approved_by_user_id)
        if user_id do
          Ash.Changeset.change_attribute(changeset, :approved_by_user_id, user_id)
        else
          changeset
        end
      end
    end
    
    update :activate_route do
      change set_attribute(:is_active, true)
    end
    
    update :deactivate_route do
      change set_attribute(:is_active, false)
    end
  end
  
  validations do
    validate one_of(:route_difficulty, ["easy", "standard", "complex"])
    validate one_of(:start_location_type, ["main_entrance", "side_entrance", "parking_area", "admin_building"])
    validate one_of(:end_location_type, ["exit_gate", "main_entrance", "parking_area"])
    validate one_of(:optimization_strategy, ["shortest_path", "time_optimal", "energy_efficient", "coverage_first"])
    validate numericality(:total_estimated_minutes, greater_than: 0, less_than: 480)  # Max 8 hours
    validate numericality(:total_checkpoints, greater_than: 0, less_than: 200)  # Reasonable limit
    validate match(:code, ~r/^[A-Z0-9_]+$/)
  end
end