defmodule FmmaWeb.Schema do
  @moduledoc """
  Main GraphQL schema for the FMMA application.
  Combines all domains and provides the API interface.
  """
  
  use Absinthe.Schema
  
  # Import Ash GraphQL
  use AshGraphql, domains: [Fmma.Facilities, Fmma.Accounts, Fmma.Inspections]
  
  query do
    # Facilities queries will be automatically added by AshGraphql
    # Including: provinces, clusters, groups, schools, buildings, zones, rooms, assets
    
    # Accounts queries will be automatically added by AshGraphql  
    # Including: users, authentication queries
    
    # Custom role-based dashboard queries
    field :director_dashboard, :director_dashboard_data do
      arg :province_id, :string
      resolve &FmmaWeb.Resolvers.Dashboard.director_dashboard/3
    end
    
    field :manager_dashboard, :manager_dashboard_data do
      arg :cluster_ids, list_of(:string)
      resolve &FmmaWeb.Resolvers.Dashboard.manager_dashboard/3
    end
    
    field :supervisor_dashboard, :supervisor_dashboard_data do
      arg :group_ids, list_of(:string)
      resolve &FmmaWeb.Resolvers.Dashboard.supervisor_dashboard/3
    end
    
    field :inspector_dashboard, :inspector_dashboard_data do
      arg :inspector_id, non_null(:string)
      resolve &FmmaWeb.Resolvers.Dashboard.inspector_dashboard/3
    end
  end
  
  mutation do
    # Facilities mutations will be automatically added by AshGraphql
    # Including: create/update operations for all facility resources
    
    # Accounts mutations will be automatically added by AshGraphql
    # Including: user registration, authentication, profile updates
  end
  
  subscription do
    # Real-time dashboard subscriptions for React frontend
    
    field :inspection_progress, :inspection_progress_event do
      arg :inspector_id, :string
      
      config fn args, _context ->
        {:ok, topic: "inspection_events:#{args[:inspector_id] || "all"}"}
      end
    end
    
    field :task_assignments, :task_assignment_event do
      arg :inspector_id, :string
      
      config fn args, _context ->
        {:ok, topic: "task_assignments:#{args[:inspector_id] || "all"}"}
      end
    end
    
    field :dashboard_kpis, :kpi_update_event do
      arg :role, non_null(:string)
      arg :user_id, :string
      
      config fn args, _context ->
        {:ok, topic: "dashboard_updates:#{args[:role]}:#{args[:user_id] || "all"}"}
      end
    end
    
    field :system_alerts, :alert_event do
      arg :urgency_level, :string
      
      config fn args, _context ->
        {:ok, topic: "system_alerts:#{args[:urgency_level] || "all"}"}
      end
    end
  end
  
  # Custom scalar types for subscription events
  object :inspection_progress_event do
    field :inspection_id, :string
    field :status, :string
    field :completion_percentage, :integer
    field :defects_found, :integer
    field :timestamp, :datetime
  end
  
  object :task_assignment_event do
    field :assignment_id, :string
    field :inspector_id, :string
    field :school_id, :string
    field :school_name, :string
    field :status, :string
    field :priority, :string
    field :timestamp, :datetime
  end
  
  object :kpi_update_event do
    field :role, :string
    field :metrics, :json
    field :timestamp, :datetime
  end
  
  object :alert_event do
    field :type, :string
    field :message, :string
    field :urgency, :string
    field :related_id, :string
    field :timestamp, :datetime
  end
  
  # Dashboard data types for role-based queries
  object :director_dashboard_data do
    field :total_schools, :integer
    field :inspections_today, :integer
    field :active_inspectors, :integer
    field :completion_rate, :float
    field :defects_by_category, :json
    field :urgency_distribution, :json
    field :province_performance, :json
    field :updated_at, :datetime
  end
  
  object :manager_dashboard_data do
    field :clusters_overview, :json
    field :agent_performance, :json
    field :inspection_timeline, :json
    field :risk_matrix, :json
    field :overdue_tasks, :json
    field :updated_at, :datetime
  end
  
  object :supervisor_dashboard_data do
    field :groups_summary, :json
    field :agent_status, :json
    field :pending_reviews, :json
    field :defect_trends, :json
    field :quality_metrics, :json
    field :updated_at, :datetime
  end
  
  object :inspector_dashboard_data do
    field :todays_tasks, :json
    field :completion_progress, :json
    field :defects_reported, :integer
    field :average_time_per_school, :integer
    field :quality_score, :float
    field :updated_at, :datetime
  end
end