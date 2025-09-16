defmodule Fmma.Facilities do
  @moduledoc """
  The Facilities domain handles the geographical hierarchy and facility management.
  
  Hierarchy: Province -> Cluster -> Group -> School -> Building -> Zone -> Room -> Asset
  """
  
  use Ash.Domain,
    extensions: [AshTypescript.Rpc]
  
  
  typescript_rpc do
    resource Fmma.Facilities.Province do
      rpc_action :list_provinces, :read
      rpc_action :create_province, :create
    end
    
    resource Fmma.Facilities.Cluster do
      rpc_action :list_clusters, :read
      rpc_action :create_cluster, :create
      rpc_action :get_clusters_by_province, :by_province
    end
    
    resource Fmma.Facilities.Group do
      rpc_action :list_groups, :read
      rpc_action :create_group, :create
      rpc_action :get_groups_by_cluster, :by_cluster
    end
    
    resource Fmma.Facilities.School do
      rpc_action :list_schools, :read
      rpc_action :get_school, :read
      rpc_action :create_school, :create
      rpc_action :get_active_schools, :active_schools
      rpc_action :generate_qr_code, :generate_qr_code
      rpc_action :get_school_by_qr, :by_qr_code
      
      # Critical: Deep hierarchical query for mobile inspection data
      typed_query :school_for_inspection, :read do
        fields [
          :id, :name, :qr_code, :school_type, :latitude, :longitude,
          %{
            group: [:id, :name, :code, %{
              cluster: [:id, :name, :code, %{
                province: [:id, :name, :code]
              }]
            }],
            buildings: [:id, :name, :building_type, :floor_count, %{
              zones: [:id, :name, :zone_type, :floor_number, %{
                rooms: [:id, :name, :room_type, :capacity_persons, %{
                  assets: [:id, :name, :asset_type, :asset_category, :condition_status, :is_critical]
                }]
              }]
            }]
          }
        ]
      end
    end
    
    resource Fmma.Facilities.Building do
      rpc_action :list_buildings, :read
      rpc_action :create_building, :create
    end
    
    resource Fmma.Facilities.Zone do
      rpc_action :list_zones, :read
      rpc_action :create_zone, :create
    end
    
    resource Fmma.Facilities.Room do
      rpc_action :list_rooms, :read
      rpc_action :create_room, :create
    end
    
    resource Fmma.Facilities.Asset do
      rpc_action :list_assets, :read
      rpc_action :create_asset, :create
      rpc_action :get_critical_assets, :critical_assets
    end
  end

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