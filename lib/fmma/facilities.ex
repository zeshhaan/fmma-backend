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
    
    resource Fmma.Facilities.LayoutTemplate do
      rpc_action :list_layout_templates, :read
      rpc_action :create_layout_template, :create
      rpc_action :get_layout_templates_by_type, :by_school_type
    end
    
    resource Fmma.Facilities.School do
      rpc_action :list_schools, :read
      rpc_action :get_school, :read
      rpc_action :create_school, :create
      rpc_action :update_school, :update
      rpc_action :delete_school, :destroy
      rpc_action :get_active_schools, :active_schools
      rpc_action :generate_qr_code, :generate_qr_code
      rpc_action :get_school_by_qr, :by_qr_code
      rpc_action :school_for_inspection, :school_for_inspection
      
      # Critical: Deep hierarchical query for mobile inspection data
      typed_query :school_for_inspection, :school_for_inspection do
        ts_result_type_name "SchoolForInspectionResult"
        ts_fields_const_name "schoolForInspectionFields"
        fields [
          :id, :name, :qr_code, :school_type, :latitude, :longitude,
          %{
            group: [:id, :name, :code, %{
              cluster: [:id, :name, :code, %{
                province: [:id, :name, :code]
              }]
            }],
            layout_template: [:id, :name, :school_type, %{
              buildings: [:id, :name, :building_type, :floor_count, %{
                zones: [:id, :name, :zone_type, :floor_number, %{
                  rooms: [:id, :name, :room_type, :capacity_persons, %{
                    assets: [:id, :name, :asset_type, :asset_category, :condition_status, :is_critical]
                  }]
                }]
              }],
              external_areas: [:id, :name, :area_type, :has_security_cameras, %{
                external_sections: [:id, :name, :section_type, %{
                  external_assets: [:id, :name, :asset_type, :security_level, :is_safety_critical]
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
      rpc_action :get_buildings_by_template, :by_template
      rpc_action :get_buildings_by_school, :by_school
    end
    
    resource Fmma.Facilities.Zone do
      rpc_action :list_zones, :read
      rpc_action :create_zone, :create
      rpc_action :get_zones_by_building, :by_building
      rpc_action :get_zones_by_floor, :by_floor
    end
    
    resource Fmma.Facilities.Room do
      rpc_action :list_rooms, :read
      rpc_action :create_room, :create
      rpc_action :get_rooms_by_zone, :by_zone
      rpc_action :get_rooms_by_building, :by_building
      rpc_action :get_rooms_by_floor, :by_floor
    end
    
    resource Fmma.Facilities.Asset do
      rpc_action :list_assets, :read
      rpc_action :create_asset, :create
      rpc_action :get_critical_assets, :critical_assets
      rpc_action :get_assets_by_room, :by_room
      rpc_action :get_assets_by_type, :by_asset_type
      rpc_action :get_assets_by_category, :by_category
      rpc_action :get_assets_by_condition, :by_condition
    end
    
    resource Fmma.Facilities.InspectionRoute do
      rpc_action :list_routes, :read
      rpc_action :create_route, :create
      rpc_action :get_routes_by_template, :by_template
      rpc_action :approve_route, :approve_route
    end
    
    resource Fmma.Facilities.InspectionRouteStep do
      rpc_action :list_route_steps, :read
      rpc_action :create_route_step, :create
      rpc_action :get_steps_by_route, :by_route
    end
    
    resource Fmma.Facilities.AssetTemplate do
      rpc_action :list_asset_templates, :read
      rpc_action :create_asset_template, :create
      rpc_action :get_templates_by_type, :by_asset_type
      rpc_action :get_approved_templates, :approved_templates
    end

    resource Fmma.Facilities.ExternalArea do
      rpc_action :list_external_areas, :read
      rpc_action :create_external_area, :create
      rpc_action :get_external_areas_by_template, :by_template
      rpc_action :get_external_areas_by_type, :by_area_type
    end

    resource Fmma.Facilities.ExternalSection do
      rpc_action :list_external_sections, :read
      rpc_action :create_external_section, :create
      rpc_action :get_external_sections_by_area, :by_external_area
    end

    resource Fmma.Facilities.ExternalAsset do
      rpc_action :list_external_assets, :read
      rpc_action :create_external_asset, :create
      rpc_action :get_external_assets_by_section, :by_external_section
      rpc_action :get_external_assets_by_type, :by_asset_type
      rpc_action :get_safety_critical_external, :safety_critical_external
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
    resource Fmma.Facilities.AssetTemplate
    resource Fmma.Facilities.AssetTemplate.Version
    resource Fmma.Facilities.InspectionRoute
    resource Fmma.Facilities.InspectionRoute.Version
    resource Fmma.Facilities.InspectionRouteStep
    resource Fmma.Facilities.InspectionRouteStep.Version
    resource Fmma.Facilities.ExternalArea
    resource Fmma.Facilities.ExternalSection
    resource Fmma.Facilities.ExternalAsset
  end
end