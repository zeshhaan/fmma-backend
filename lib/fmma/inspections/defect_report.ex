defmodule Fmma.Inspections.DefectReport do
  @moduledoc """
  Represents a defect found during inspection with photo evidence.
  
  From SOP: Step-by-Step Defect Reporting Process
  - Tap Location → Select Asset → Choose Defect Type → Add Remarks → Attach Photos → Set Urgency
  """
  
  use Ash.Resource,
    domain: Fmma.Inspections,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "defect_reports"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  graphql do
    type :defect_report
    queries do
      list :defect_reports, :read
      get :defect_report, :read
    end
    mutations do
      create :create_defect_report, :create
      update :update_defect_report, :update
    end
    subscriptions do
      subscribe :defect_created do
        action_types :create
      end
      subscribe :defect_updated do
        action_types :update
      end
    end
  end
  
  attributes do
    uuid_primary_key :id
    
    # Location and asset identification
    attribute :location_description, :string, allow_nil?: false, public?: true  # "Main staff room", "Classroom 2B"
    attribute :asset_name, :string, public?: true  # If asset not in system
    attribute :asset_description, :string, public?: true  # Additional asset details
    
    # Defect details
    attribute :defect_severity, :string, allow_nil?: false, public?: true  # "low", "medium", "high"
    attribute :defect_status, :string, default: "open", public?: true  # "open", "in_progress", "resolved", "closed"
    attribute :inspector_remarks, :string, public?: true  # Free-text description
    attribute :recommended_action, :string, public?: true
    
    # Follow-up tracking (for repeat inspections)
    attribute :follow_up_status, :string, public?: true  # "fixed", "partially_fixed", "not_fixed"
    attribute :previous_report_id, :uuid, public?: true  # Link to previous defect if follow-up
    
    # Urgency and priority
    attribute :urgency_level, :string, allow_nil?: false, public?: true  # From SOP: "low", "medium", "high"
    attribute :repair_deadline, :date, public?: true
    attribute :estimated_cost, :decimal, public?: true
    
    # Location coordinates (geo-tagging from SOP)
    attribute :defect_latitude, :decimal, public?: true
    attribute :defect_longitude, :decimal, public?: true
    attribute :location_verified, :boolean, default: false, public?: true
    
    # Timestamps for workflow tracking
    attribute :reported_at, :utc_datetime, allow_nil?: false, public?: true
    attribute :acknowledged_at, :utc_datetime, public?: true  # When supervisor reviews
    attribute :work_order_created_at, :utc_datetime, public?: true
    attribute :resolution_started_at, :utc_datetime, public?: true
    attribute :resolved_at, :utc_datetime, public?: true
    
    # Resolution details
    attribute :resolution_notes, :string, public?: true
    attribute :actual_cost, :decimal, public?: true
    attribute :resolved_by_contractor, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :inspection, Fmma.Inspections.Inspection do
      public? true
      allow_nil? false
    end
    
    belongs_to :defect_code, Fmma.Inspections.DefectCode do
      public? true
      allow_nil? false
    end
    
    belongs_to :asset, Fmma.Facilities.Asset do
      public? true
      allow_nil? true  # Asset might not be registered yet
    end
    
    belongs_to :room, Fmma.Facilities.Room do
      public? true
      allow_nil? false
    end
    
    belongs_to :reported_by, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :acknowledged_by, Fmma.Accounts.User do
      public? true
      allow_nil? true
    end
    
    belongs_to :previous_report, Fmma.Inspections.DefectReport do
      public? true
      allow_nil? true
    end
    
    has_many :photos, Fmma.Inspections.InspectionPhoto do
      public? true
    end
    
    has_many :follow_up_reports, Fmma.Inspections.DefectReport do
      public? true
      destination_attribute :previous_report_id
    end
  end
  
  actions do
    defaults [:read, :update]
    
    create :create do
      accept [:location_description, :asset_name, :asset_description, :defect_severity,
              :inspector_remarks, :recommended_action, :urgency_level, :repair_deadline,
              :estimated_cost, :defect_latitude, :defect_longitude, :inspection_id,
              :defect_code_id, :asset_id, :room_id, :reported_by_id, :previous_report_id]
      
      change set_attribute(:reported_at, &DateTime.utc_now/0)
      change set_attribute(:location_verified, true)
      primary? true
    end
    
    read :by_inspection do
      argument :inspection_id, :uuid, allow_nil?: false
      filter expr(inspection_id == ^arg(:inspection_id))
    end
    
    read :by_severity do
      argument :severity, :string, allow_nil?: false
      filter expr(defect_severity == ^arg(:severity))
    end
    
    read :by_status do
      argument :status, :string, allow_nil?: false
      filter expr(defect_status == ^arg(:status))
    end
    
    read :open_defects do
      filter expr(defect_status == "open")
    end
    
    read :overdue_defects do
      filter expr(repair_deadline < ^Date.utc_today() and defect_status in ["open", "in_progress"])
    end
    
    read :follow_up_defects do
      filter expr(not is_nil(previous_report_id))
    end
    
    update :acknowledge do
      argument :acknowledged_by_id, :uuid, allow_nil?: false
      require_atomic? false  # Business logic requires user assignment
      
      change set_attribute(:acknowledged_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        user_id = Ash.Changeset.get_argument(changeset, :acknowledged_by_id)
        if user_id do
          Ash.Changeset.change_attribute(changeset, :acknowledged_by_id, user_id)
        else
          changeset
        end
      end
    end
    
    update :start_resolution do
      change set_attribute(:defect_status, "in_progress")
      change set_attribute(:resolution_started_at, &DateTime.utc_now/0)
    end
    
    update :resolve_defect do
      argument :resolution_notes, :string, allow_nil?: false
      argument :actual_cost, :decimal
      argument :resolved_by_contractor, :string
      require_atomic? false  # Business logic requires conditional field updates
      
      change set_attribute(:defect_status, "resolved")
      change set_attribute(:resolved_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        notes = Ash.Changeset.get_argument(changeset, :resolution_notes)
        cost = Ash.Changeset.get_argument(changeset, :actual_cost)
        contractor = Ash.Changeset.get_argument(changeset, :resolved_by_contractor)
        
        changeset
        |> (fn cs -> if notes, do: Ash.Changeset.change_attribute(cs, :resolution_notes, notes), else: cs end).()
        |> (fn cs -> if cost, do: Ash.Changeset.change_attribute(cs, :actual_cost, cost), else: cs end).()
        |> (fn cs -> if contractor, do: Ash.Changeset.change_attribute(cs, :resolved_by_contractor, contractor), else: cs end).()
      end
    end
    
    update :mark_follow_up_status do
      argument :follow_up_status, :string, allow_nil?: false
      require_atomic? false  # Business logic requires status processing
      
      change fn changeset, _context ->
        status = Ash.Changeset.get_argument(changeset, :follow_up_status)
        if status do
          Ash.Changeset.change_attribute(changeset, :follow_up_status, status)
        else
          changeset
        end
      end
    end
  end
  
  
  
  validations do
    validate one_of(:defect_severity, ["low", "medium", "high"])
    validate one_of(:defect_status, ["open", "in_progress", "resolved", "closed"])
    validate one_of(:urgency_level, ["low", "medium", "high"])
    validate one_of(:follow_up_status, ["fixed", "partially_fixed", "not_fixed"])
    validate numericality(:defect_latitude, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:defect_longitude, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate numericality(:estimated_cost, greater_than: 0)
    validate numericality(:actual_cost, greater_than: 0)
  end
end