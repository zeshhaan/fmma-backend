defmodule FmmaWeb.Resolvers.Dashboard do
  @moduledoc """
  GraphQL resolvers for role-based dashboard queries.
  
  Each resolver provides real-time KPI data tailored to the user's role:
  - Director: Province-wide performance overview
  - Manager: Multi-cluster management data  
  - Supervisor: Group-level supervision metrics
  - Inspector: Personal task and performance data
  """
  
  alias Fmma.Analytics
  alias Fmma.Events
  
  @doc """
  Director dashboard - Province-wide oversight
  From SOP: "Province-wide Performance, Regional Heatmaps"
  """
  def director_dashboard(_parent, args, _context) do
    province_id = args[:province_id]
    
    kpi_data = Analytics.calculate_director_kpis(province_id)
    
    # Broadcast update to subscribing React dashboards
    Events.broadcast_kpi_update("director", kpi_data)
    
    {:ok, kpi_data}
  end
  
  @doc """
  Project Manager dashboard - Multi-cluster management
  From SOP: "Multi-Cluster Dashboard, Agent Availability Overview, Alerts Panel"
  """
  def manager_dashboard(_parent, args, _context) do
    cluster_ids = args[:cluster_ids] || []
    
    kpi_data = Analytics.calculate_manager_kpis(cluster_ids)
    
    # Broadcast update to subscribing React dashboards
    Events.broadcast_kpi_update("project_manager", kpi_data)
    
    {:ok, kpi_data}
  end
  
  @doc """
  Supervisor dashboard - Group-level supervision
  From SOP: "Cluster Summary Table, Reassignment Panel, QA Alerts"
  """
  def supervisor_dashboard(_parent, args, _context) do
    group_ids = args[:group_ids] || []
    
    kpi_data = Analytics.calculate_supervisor_kpis(group_ids)
    
    # Broadcast update to subscribing React dashboards
    Events.broadcast_kpi_update("supervisor", kpi_data)
    
    {:ok, kpi_data}
  end
  
  @doc """
  Inspector dashboard - Personal tasks and performance
  From SOP: "Today's Task List, Progress Indicator, Submit Defect buttons"
  """
  def inspector_dashboard(_parent, args, _context) do
    inspector_id = args[:inspector_id]
    
    kpi_data = Analytics.calculate_inspector_kpis(inspector_id)
    
    # Broadcast update to subscribing React dashboards
    Events.broadcast_kpi_update("inspector", kpi_data)
    
    {:ok, kpi_data}
  end
end