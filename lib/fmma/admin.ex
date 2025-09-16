defmodule Fmma.Admin do
  @moduledoc """
  The Admin domain handles bulk data imports, system management, and administrative tasks.
  
  Supports CSV/Excel imports for:
  - Schools data (institutions with cluster/group assignments)
  - Users data (email, role, organizational assignments)
  - Defect codes (standardized defect library)
  """
  
  use Ash.Domain
  
  resources do
    # TODO: Create these resources for admin functionality
    # resource Fmma.Admin.BulkImport
    # resource Fmma.Admin.ImportJob
  end
end