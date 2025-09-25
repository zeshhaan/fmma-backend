defmodule Fmma.Inspections.DefectCode do
  @moduledoc """
  Represents predefined defect codes used for inspection reporting.
  Based on the SOP requirement for standardized defect classification.
  
  Examples from SOP:
  - AC not cooling – HVAC001
  - Door lock missing – DR003
  """
  
  use Ash.Resource,
    domain: Fmma.Inspections,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "defect_codes"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  graphql do
    type :defect_code
    queries do
      list :defect_codes, :read
      get :defect_code, :read
    end
    mutations do
      create :create_defect_code, :create
      update :update_defect_code, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :code, :string, allow_nil?: false, public?: true  # e.g., "HVAC001", "DR003"
    attribute :name, :string, allow_nil?: false, public?: true  # e.g., "AC not cooling", "Door lock missing"
    attribute :description, :string, public?: true
    attribute :category, :string, allow_nil?: false, public?: true  # "civil", "mep", "ffe", "soft_services"
    attribute :asset_type, :string, allow_nil?: false, public?: true  # Specific asset this applies to
    attribute :severity_level, :string, allow_nil?: false, public?: true  # "low", "medium", "high"
    attribute :repair_urgency, :string, allow_nil?: false, public?: true  # "immediate", "within_cycle", "next_cycle"
    attribute :estimated_cost_range, :string, public?: true  # "low", "medium", "high", "critical"
    attribute :common_causes, :string, public?: true  # Text field for common causes
    attribute :recommended_action, :string, public?: true  # Standard repair procedure
    attribute :is_safety_critical, :boolean, default: false, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  identities do
    identity :unique_code, [:code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:code, :name, :description, :category, :asset_type, :severity_level, 
              :repair_urgency, :estimated_cost_range, :common_causes, :recommended_action,
              :is_safety_critical, :is_active]
      primary? true
    end
    
    read :by_category do
      argument :category, :string, allow_nil?: false
      filter expr(category == ^arg(:category))
    end
    
    read :by_asset_type do
      argument :asset_type, :string, allow_nil?: false
      filter expr(asset_type == ^arg(:asset_type))
    end
    
    read :safety_critical do
      filter expr(is_safety_critical == true)
    end
    
    read :by_severity do
      argument :severity_level, :string, allow_nil?: false
      filter expr(severity_level == ^arg(:severity_level))
    end
    
    read :active_codes do
      filter expr(is_active == true)
    end
    
    read :search_by_name do
      argument :search_term, :string, allow_nil?: false
      filter expr(ilike(name, ^arg(:search_term)))
    end
  end
  
  alias Fmma.Facilities.AssetTypes

  validations do
    validate one_of(:category, ["civil", "mep", "ffe", "soft_services"])
    validate one_of(:asset_type, AssetTypes.all_asset_types())
    validate one_of(:severity_level, ["low", "medium", "high"])
    validate one_of(:repair_urgency, ["immediate", "within_cycle", "next_cycle"])
    validate one_of(:estimated_cost_range, ["low", "medium", "high", "critical"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
  end
end