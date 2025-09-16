defmodule Fmma.Inspections.TaskAssignment do
  @moduledoc """
  Represents task assignments linking FM Agents (Inspectors) to schools for inspections.
  
  From SOP: Assignment Engine Logic
  - One Agent → Multiple Groups  
  - One Group → Multiple Agents (specialized or multi-task)
  - Reassignment allowed for FM Engineers/Managers
  """
  
  use Ash.Resource,
    domain: Fmma.Inspections,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "task_assignments"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  graphql do
    type :task_assignment
    queries do
      list :task_assignments, :read
      get :task_assignment, :read
    end
    mutations do
      create :create_task_assignment, :create
      update :update_task_assignment, :update
      destroy :cancel_task_assignment, :destroy
    end
  end
  
  attributes do
    uuid_primary_key :id
    
    # Assignment details
    attribute :assignment_type, :string, allow_nil?: false, public?: true  # "routine", "follow_up", "emergency"
    attribute :inspection_type, :string, allow_nil?: false, public?: true  # "hse", "mep", "civil", "multi"
    attribute :priority_level, :string, default: "normal", public?: true  # "normal", "urgent", "critical"
    
    # Scheduling
    attribute :scheduled_date, :date, allow_nil?: false, public?: true
    attribute :scheduled_start_time, :time, public?: true
    attribute :scheduled_end_time, :time, public?: true
    attribute :estimated_duration_minutes, :integer, public?: true
    
    # Status tracking
    attribute :status, :string, default: "assigned", public?: true  # "assigned", "in_progress", "completed", "cancelled"
    attribute :actual_start_time, :utc_datetime, public?: true
    attribute :actual_end_time, :utc_datetime, public?: true
    attribute :completion_percentage, :integer, default: 0, public?: true
    
    # Assignment management
    attribute :assigned_by_user_id, :uuid, allow_nil?: false, public?: true  # Who assigned this task
    attribute :notes, :string, public?: true
    attribute :special_instructions, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :assigned_inspector, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :assigned_school, Fmma.Facilities.School do
      public? true
      allow_nil? false
    end
    
    belongs_to :assigned_by, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    has_many :inspections, Fmma.Inspections.Inspection do
      public? true
    end
  end
  
  identities do
    identity :unique_assignment_per_day, [:assigned_inspector_id, :assigned_school_id, :scheduled_date]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:assignment_type, :inspection_type, :priority_level, :scheduled_date,
              :scheduled_start_time, :scheduled_end_time, :estimated_duration_minutes,
              :assigned_inspector_id, :assigned_school_id, :assigned_by_user_id,
              :notes, :special_instructions]
      primary? true
    end
    
    read :by_inspector do
      argument :inspector_id, :uuid, allow_nil?: false
      filter expr(assigned_inspector_id == ^arg(:inspector_id))
    end
    
    read :by_school do
      argument :school_id, :uuid, allow_nil?: false
      filter expr(assigned_school_id == ^arg(:school_id))
    end
    
    read :by_date_range do
      argument :start_date, :date, allow_nil?: false
      argument :end_date, :date, allow_nil?: false
      filter expr(scheduled_date >= ^arg(:start_date) and scheduled_date <= ^arg(:end_date))
    end
    
    read :todays_tasks do
      filter expr(scheduled_date == ^Date.utc_today())
    end
    
    read :by_status do
      argument :status, :string, allow_nil?: false
      filter expr(status == ^arg(:status))
    end
    
    read :overdue_tasks do
      filter expr(scheduled_date < ^Date.utc_today() and status in ["assigned", "in_progress"])
    end
    
    update :start_inspection do
      change set_attribute(:status, "in_progress")
      change set_attribute(:actual_start_time, &DateTime.utc_now/0)
    end
    
    update :complete_inspection do
      change set_attribute(:status, "completed")
      change set_attribute(:actual_end_time, &DateTime.utc_now/0)
      change set_attribute(:completion_percentage, 100)
    end
  end
  
  validations do
    validate one_of(:assignment_type, ["routine", "follow_up", "emergency"])
    validate one_of(:inspection_type, ["hse", "mep", "civil", "multi"])
    validate one_of(:priority_level, ["normal", "urgent", "critical"])
    validate one_of(:status, ["assigned", "in_progress", "completed", "cancelled"])
    validate numericality(:completion_percentage, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    validate numericality(:estimated_duration_minutes, greater_than: 0)
  end
end