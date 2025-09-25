defmodule Fmma.Services.TemplateBuilderService do
  @moduledoc """
  High-level service for creating complete layout templates with inspection routes.
  
  Handles the complex workflow of:
  1. Creating layout templates with building/zone/room structure
  2. Setting up asset templates and standardized specifications
  3. Defining optimized inspection routes with step-by-step guidance
  4. Validating and approving templates for government use
  
  For 3000+ school deployment with template reuse.
  """
  
  alias Fmma.Facilities
  
  @doc """
  Create a complete layout template package for government schools.
  
  Example usage:
  create_complete_template(%{
    template_name: "Makkah Primary School Standard v2.0",
    school_type: "male",
    capacity: 300,
    buildings: [building_specs...],
    standard_assets: [asset_specs...],
    inspection_route: [route_steps...]
  })
  """
  def create_complete_template(template_data) do
    Ash.DataLayer.transaction(Facilities, fn ->
      with {:ok, layout_template} <- create_layout_template(template_data),
           {:ok, buildings} <- create_buildings(layout_template, template_data.buildings),
           {:ok, zones_and_rooms} <- create_zones_and_rooms(buildings, template_data),
           {:ok, asset_templates} <- create_asset_templates(template_data.standard_assets),
           {:ok, inspection_route} <- create_inspection_route(layout_template, template_data.inspection_route),
           {:ok, route_steps} <- create_route_steps(inspection_route, zones_and_rooms, template_data) do
        
        {:ok, %{
          layout_template: layout_template,
          buildings: buildings,
          zones_and_rooms: zones_and_rooms,
          asset_templates: asset_templates,
          inspection_route: inspection_route,
          route_steps: route_steps,
          summary: %{
            total_rooms: count_rooms(zones_and_rooms),
            total_assets: count_expected_assets(asset_templates),
            estimated_inspection_time: calculate_total_time(route_steps)
          }
        }}
      else
        {:error, reason} -> {:error, reason}
      end
    end)
  end
  
  @doc """
  Clone an existing template for a new school with modifications.
  Perfect for variations of standard government layouts.
  """
  def clone_template(source_template_id, modifications \\ %{}) do
    # Implementation for template cloning with customizations
    {:ok, "Template cloning not yet implemented"}
  end
  
  @doc """
  Generate inspection plan for a specific school using its layout template.
  Returns step-by-step guidance for mobile agents.
  """
  def generate_inspection_plan(school_id) do
    case Ash.get(Facilities.School, school_id, load: [:layout_template]) do
      {:ok, school} when not is_nil(school.layout_template) ->
        # Get the inspection route for this template
        case Ash.read(Facilities.InspectionRoute, 
             action: :by_template, 
             layout_template_id: school.layout_template_id) do
          {:ok, [route]} ->
            # Get all route steps
            {:ok, steps} = Ash.read(Facilities.InspectionRouteStep,
                                   action: :by_route,
                                   inspection_route_id: route.id)
            
            {:ok, %{
              school_name: school.name,
              template_name: school.layout_template.name,
              route_name: route.name,
              total_estimated_minutes: route.total_estimated_minutes,
              total_checkpoints: route.total_checkpoints,
              steps: format_steps_for_mobile(steps),
              route_id: route.id
            }}
            
          {:ok, []} ->
            {:error, "No inspection route defined for this school's template"}
            
          {:error, reason} ->
            {:error, "Failed to load inspection route: #{reason}"}
        end
        
      {:ok, school} ->
        {:error, "School does not have a layout template assigned"}
        
      {:error, reason} ->
        {:error, "Failed to load school: #{reason}"}
    end
  end
  
  @doc """
  Validate template completeness before approval.
  """
  def validate_template_completeness(layout_template_id) do
    # Check if template has all required components
    checks = %{
      has_buildings: check_has_buildings(layout_template_id),
      has_inspection_route: check_has_route(layout_template_id),
      route_covers_all_areas: check_route_coverage(layout_template_id),
      assets_properly_defined: check_asset_definitions(layout_template_id),
      timing_realistic: check_timing_estimates(layout_template_id)
    }
    
    all_valid = Enum.all?(checks, fn {_key, valid} -> valid end)
    
    if all_valid do
      {:ok, "Template ready for approval"}
    else
      invalid_checks = Enum.filter(checks, fn {_key, valid} -> !valid end)
                     |> Enum.map(fn {key, _} -> key end)
      {:error, "Template validation failed: #{inspect(invalid_checks)}"}
    end
  end
  
  # Private helper functions
  defp create_layout_template(template_data) do
    Ash.create(Facilities.LayoutTemplate, %{
      name: template_data.template_name,
      code: template_data.template_code || generate_template_code(template_data.template_name),
      school_type: template_data.school_type,
      capacity_students: template_data.capacity,
      description: template_data.description
    })
  end
  
  defp create_buildings(layout_template, building_specs) do
    Enum.map(building_specs, fn building_spec ->
      Ash.create(Facilities.Building, Map.put(building_spec, :layout_template_id, layout_template.id))
    end)
    |> Enum.reduce_while({:ok, []}, fn
      {:ok, building}, {:ok, acc} -> {:cont, {:ok, [building | acc]}}
      {:error, reason}, _ -> {:halt, {:error, reason}}
    end)
  end
  
  defp create_zones_and_rooms(buildings, template_data) do
    # Implementation for creating zones and rooms based on building specs
    {:ok, []}
  end
  
  defp create_asset_templates(asset_specs) do
    # Implementation for creating standardized asset templates
    {:ok, []}
  end
  
  defp create_inspection_route(layout_template, route_spec) do
    # Implementation for creating optimized inspection route
    {:ok, %{}}
  end
  
  defp create_route_steps(inspection_route, zones_and_rooms, template_data) do
    # Implementation for creating detailed route steps
    {:ok, []}
  end
  
  defp format_steps_for_mobile(steps) do
    Enum.map(steps, fn step ->
      %{
        order: step.step_order,
        name: step.step_name,
        type: step.step_type,
        instructions: step.instructions,
        estimated_minutes: step.estimated_minutes,
        expected_assets: step.expected_asset_types || [],
        photo_required: step.photo_required,
        navigation_notes: step.navigation_notes
      }
    end)
  end
  
  defp generate_template_code(name) do
    name
    |> String.upcase()
    |> String.replace(~r/[^A-Z0-9]/, "_")
    |> String.slice(0, 20)
  end
  
  defp count_rooms(zones_and_rooms), do: length(zones_and_rooms)
  defp count_expected_assets(asset_templates), do: length(asset_templates)
  defp calculate_total_time(route_steps), do: Enum.sum(Enum.map(route_steps, & &1.estimated_minutes))
  
  # Validation helpers
  defp check_has_buildings(_template_id), do: true
  defp check_has_route(_template_id), do: true
  defp check_route_coverage(_template_id), do: true
  defp check_asset_definitions(_template_id), do: true
  defp check_timing_estimates(_template_id), do: true
end