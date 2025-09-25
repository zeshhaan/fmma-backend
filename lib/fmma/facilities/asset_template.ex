defmodule Fmma.Facilities.AssetTemplate do
  @moduledoc """
  Standardized asset templates for government school facilities.
  
  Provides reusable asset specifications that can be applied across
  multiple schools with the same layout, ensuring:
  - Consistent asset standards
  - Standardized maintenance requirements  
  - Uniform inspection criteria
  - Government compliance specifications
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "asset_templates"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # Template identification
    attribute :template_name, :string, allow_nil?: false, public?: true
    attribute :template_code, :string, allow_nil?: false, public?: true
    attribute :version, :string, default: "1.0", public?: true
    
    # Asset specifications
    attribute :asset_type, :string, allow_nil?: false, public?: true
    attribute :asset_category, :string, allow_nil?: false, public?: true
    attribute :manufacturer_specs, :string, public?: true
    attribute :model_number, :string, public?: true
    attribute :standard_brand, :string, public?: true
    
    # Government compliance
    attribute :compliance_standards, {:array, :string}, public?: true  # ["MOE_2024", "SAFETY_001"]
    attribute :mandatory_certifications, {:array, :string}, public?: true
    attribute :safety_requirements, :string, public?: true
    
    # Maintenance and lifecycle
    attribute :expected_lifespan_years, :integer, public?: true
    attribute :maintenance_schedule, :string, allow_nil?: false, public?: true
    attribute :maintenance_instructions, :string, public?: true
    attribute :replacement_criteria, :string, public?: true
    
    # Inspection guidelines
    attribute :inspection_frequency, :string, allow_nil?: false, public?: true  # "daily", "weekly", "monthly", "quarterly"
    attribute :inspection_checklist, {:array, :string}, public?: true
    attribute :common_defect_codes, {:array, :string}, public?: true  # Pre-populate expected defects
    attribute :critical_failure_signs, {:array, :string}, public?: true
    
    # Cost and procurement
    attribute :estimated_unit_cost, :decimal, public?: true
    attribute :procurement_category, :string, public?: true
    attribute :supplier_specifications, :string, public?: true
    
    # Usage tracking
    attribute :schools_using_count, :integer, default: 0, public?: true
    attribute :total_assets_deployed, :integer, default: 0, public?: true
    attribute :is_approved, :boolean, default: false, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    # Templates can be created for specific room types or general use
    belongs_to :target_room_type, Fmma.Facilities.Room do
      public? true
      allow_nil? true
    end
    
    # Will add relationship to actual deployed assets when Asset model is enhanced
  end
  
  identities do
    identity :unique_template_code, [:template_code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:template_name, :template_code, :version, :asset_type, :asset_category,
              :manufacturer_specs, :model_number, :standard_brand, :compliance_standards,
              :mandatory_certifications, :safety_requirements, :expected_lifespan_years,
              :maintenance_schedule, :maintenance_instructions, :replacement_criteria,
              :inspection_frequency, :inspection_checklist, :common_defect_codes,
              :critical_failure_signs, :estimated_unit_cost, :procurement_category,
              :supplier_specifications, :target_room_type_id]
      primary? true
    end
    
    read :by_asset_type do
      argument :asset_type, :string, allow_nil?: false
      filter expr(asset_type == ^arg(:asset_type))
    end
    
    read :by_category do
      argument :category, :string, allow_nil?: false
      filter expr(asset_category == ^arg(:category))
    end
    
    read :approved_templates do
      filter expr(is_approved == true and is_active == true)
    end
    
    read :by_room_type do
      argument :room_type, :string, allow_nil?: false
      prepare build(load: [:target_room_type])
      filter expr(target_room_type.room_type == ^arg(:room_type))
    end
    
    read :high_usage_templates do
      filter expr(schools_using_count > 10)
      prepare build(sort: [schools_using_count: :desc])
    end
    
    update :approve_template do
      change set_attribute(:is_approved, true)
    end
    
    update :increment_usage do
      require_atomic? false
      
      change fn changeset, _context ->
        current_count = Ash.Changeset.get_attribute(changeset, :schools_using_count) || 0
        Ash.Changeset.change_attribute(changeset, :schools_using_count, current_count + 1)
      end
    end
  end
  
  # Deployment metrics will be calculated when asset relationships are enhanced
  
  validations do
    validate one_of(:asset_category, ["civil", "mep", "ffe", "soft_services"])
    validate one_of(:maintenance_schedule, ["daily", "weekly", "monthly", "quarterly", "annually", "as_needed"])
    validate one_of(:inspection_frequency, ["daily", "weekly", "monthly", "quarterly", "annually"])
    validate one_of(:procurement_category, ["standard", "bulk", "specialized", "emergency"])
    validate numericality(:expected_lifespan_years, greater_than: 0, less_than: 100)
    validate numericality(:estimated_unit_cost, greater_than: 0)
    validate numericality(:schools_using_count, greater_than_or_equal_to: 0)
    validate numericality(:total_assets_deployed, greater_than_or_equal_to: 0)
    validate match(:template_code, ~r/^[A-Z0-9_]+$/)
  end
end