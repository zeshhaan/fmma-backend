defmodule Fmma.Inspections do
  @moduledoc """
  The Inspections domain handles the core inspection workflow, task assignments,
  defect reporting, and compliance tracking for the FMMA system.
  """
  
  use Ash.Domain
  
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