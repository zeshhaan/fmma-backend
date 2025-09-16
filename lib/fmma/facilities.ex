defmodule Fmma.Facilities do
  @moduledoc """
  The Facilities domain handles the geographical hierarchy and facility management.
  
  Hierarchy: Province -> Cluster -> Group -> School -> Building -> Zone -> Room -> Asset
  """
  
  use Ash.Domain
  
  
  resources do
    resource Fmma.Facilities.Province
    resource Fmma.Facilities.Province.Version
    resource Fmma.Facilities.Cluster
    resource Fmma.Facilities.Group
    resource Fmma.Facilities.School
    resource Fmma.Facilities.LayoutTemplate
    resource Fmma.Facilities.Building
    resource Fmma.Facilities.Zone
    resource Fmma.Facilities.Room
    resource Fmma.Facilities.Asset
  end
end