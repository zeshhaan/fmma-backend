defmodule Fmma.Inspections do
  @moduledoc """
  The Inspections domain handles the core inspection workflow, task assignments,
  defect reporting, and compliance tracking for the FMMA system.
  """
  
  use Ash.Domain,
    extensions: [AshTypescript.Rpc]

  typescript_rpc do
    resource Fmma.Inspections.DefectCode do
      rpc_action :list_defect_codes, :read
      rpc_action :create_defect_code, :create
      rpc_action :search_defect_codes, :search_by_name
    end
    
    resource Fmma.Inspections.TaskAssignment do
      rpc_action :list_task_assignments, :read
      rpc_action :create_task_assignment, :create
      rpc_action :get_todays_tasks, :todays_tasks
      rpc_action :start_task, :start_inspection
      rpc_action :complete_task, :complete_inspection
    end
    
    resource Fmma.Inspections.Inspection do
      rpc_action :list_inspections, :read
      rpc_action :create_inspection, :create
      rpc_action :start_walkthrough, :start_walkthrough
      rpc_action :complete_inspection_session, :complete_inspection
      rpc_action :submit_inspection, :submit_inspection
    end
    
    resource Fmma.Inspections.DefectReport do
      rpc_action :list_defect_reports, :read
      rpc_action :create_defect_report, :create
      rpc_action :acknowledge_defect, :acknowledge
      rpc_action :resolve_defect, :resolve_defect
    end
    
    resource Fmma.Inspections.InspectionPhoto do
      rpc_action :list_photos, :read
      rpc_action :create_photo, :create
      rpc_action :add_annotations, :add_annotations
    end
    
    # GPS validation for school check-ins
    resource Fmma.Inspections.Inspection do
      rpc_action :validate_location, :validate_agent_location
    end
  end
  
  resources do
    resource Fmma.Inspections.DefectCode
    resource Fmma.Inspections.DefectCode.Version
    resource Fmma.Inspections.TaskAssignment
    resource Fmma.Inspections.TaskAssignment.Version
    resource Fmma.Inspections.Inspection
    resource Fmma.Inspections.Inspection.Version
    resource Fmma.Inspections.DefectReport
    resource Fmma.Inspections.DefectReport.Version
    resource Fmma.Inspections.InspectionPhoto
    resource Fmma.Inspections.InspectionPhoto.Version
  end
end