defmodule Fmma.Events do
  @moduledoc """
  The Events domain handles real-time events, notifications, and dashboard updates.
  
  Based on FMMA SOP requirements:
  - Real-time inspection progress tracking
  - Live task assignment notifications
  - Dashboard KPI updates
  - Supervisor alerts and notifications
  """
  
  use Ash.Domain
  
  # Phoenix PubSub topics for different event types
  @inspection_events "inspection_events"
  @task_events "task_assignments" 
  @dashboard_events "dashboard_updates"
  @alert_events "system_alerts"
  
  @doc """
  Broadcast inspection progress update to supervisors and managers
  """
  def broadcast_inspection_progress(inspection_id, progress_data) do
    Phoenix.PubSub.broadcast(
      Fmma.PubSub,
      @inspection_events,
      {:inspection_progress, inspection_id, progress_data}
    )
  end
  
  @doc """
  Broadcast task assignment changes to inspectors
  """
  def broadcast_task_assignment(inspector_id, assignment_data) do
    Phoenix.PubSub.broadcast(
      Fmma.PubSub,
      @task_events,
      {:task_assigned, inspector_id, assignment_data}
    )
  end
  
  @doc """
  Broadcast KPI updates to dashboards by role level
  """
  def broadcast_kpi_update(role_level, kpi_data) do
    Phoenix.PubSub.broadcast(
      Fmma.PubSub,
      "#{@dashboard_events}_#{role_level}",
      {:kpi_update, kpi_data}
    )
  end
  
  @doc """
  Broadcast urgent alerts to supervisors and managers
  """
  def broadcast_alert(urgency_level, alert_data) do
    Phoenix.PubSub.broadcast(
      Fmma.PubSub,
      "#{@alert_events}_#{urgency_level}",
      {:alert, alert_data}
    )
  end
  
  @doc """
  Subscribe to inspection events for real-time updates
  """
  def subscribe_to_inspections do
    Phoenix.PubSub.subscribe(Fmma.PubSub, @inspection_events)
  end
  
  @doc """
  Subscribe to task events for specific inspector
  """
  def subscribe_to_tasks(inspector_id) when is_binary(inspector_id) do
    Phoenix.PubSub.subscribe(Fmma.PubSub, "#{@task_events}_#{inspector_id}")
  end
  
  @doc """
  Subscribe to dashboard events for specific role
  """
  def subscribe_to_dashboard(role) when role in ["director", "project_manager", "supervisor", "inspector"] do
    Phoenix.PubSub.subscribe(Fmma.PubSub, "#{@dashboard_events}_#{role}")
  end
  
  @doc """
  Subscribe to alerts based on urgency level
  """
  def subscribe_to_alerts(urgency \\ "high") when urgency in ["low", "medium", "high", "critical"] do
    Phoenix.PubSub.subscribe(Fmma.PubSub, "#{@alert_events}_#{urgency}")
  end
end