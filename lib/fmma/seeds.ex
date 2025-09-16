defmodule Fmma.Seeds do
  @moduledoc """
  Seed functions for bulk importing FMMA data from CSV/Excel files.
  
  When the admin provides data files, these functions will handle:
  1. Schools data import (with cluster/group assignments)
  2. Users data import (with role assignments)
  3. Defect codes import (standardized library)
  """
  
  alias Fmma.Facilities
  alias Fmma.Accounts
  alias Fmma.Inspections
  
  @doc """
  Import schools from CSV data.
  Expected CSV format: name,code,school_type,province,cluster,group,address,latitude,longitude
  """
  def import_schools_from_csv(csv_content) do
    csv_content
    |> NimbleCSV.RFC4180.parse_string(skip_headers: true)
    |> Enum.map(&parse_school_row/1)
    |> Enum.map(&create_school_with_hierarchy/1)
  end
  
  @doc """
  Import users from CSV data.
  Expected CSV format: email,first_name,last_name,role,employee_id,phone,province,clusters,groups
  """
  def import_users_from_csv(csv_content) do
    csv_content
    |> NimbleCSV.RFC4180.parse_string(skip_headers: true)
    |> Enum.map(&parse_user_row/1)
    |> Enum.map(&create_user_with_assignments/1)
  end
  
  @doc """
  Import defect codes from CSV data.
  Expected CSV format: code,name,category,asset_type,severity_level,repair_urgency,description
  """
  def import_defect_codes_from_csv(csv_content) do
    csv_content
    |> NimbleCSV.RFC4180.parse_string(skip_headers: true)
    |> Enum.map(&parse_defect_code_row/1)
    |> Enum.map(&create_defect_code/1)
  end
  
  # Private helper functions
  defp parse_school_row([name, code, school_type, province, cluster, group, address, lat, lng]) do
    %{
      name: String.trim(name),
      code: String.trim(code),
      school_type: String.trim(school_type),
      province_name: String.trim(province),
      cluster_name: String.trim(cluster),
      group_name: String.trim(group),
      address: String.trim(address),
      latitude: parse_decimal(lat),
      longitude: parse_decimal(lng)
    }
  end
  
  defp parse_user_row([email, first_name, last_name, role, employee_id, phone, province, clusters, groups]) do
    %{
      email: String.trim(email),
      first_name: String.trim(first_name),
      last_name: String.trim(last_name),
      role: String.trim(role),
      employee_id: String.trim(employee_id),
      phone: String.trim(phone),
      province_name: String.trim(province),
      cluster_names: parse_list(clusters),
      group_names: parse_list(groups)
    }
  end
  
  defp parse_defect_code_row([code, name, category, asset_type, severity, urgency, description]) do
    %{
      code: String.trim(code),
      name: String.trim(name),
      category: String.trim(category),
      asset_type: String.trim(asset_type),
      severity_level: String.trim(severity),
      repair_urgency: String.trim(urgency),
      description: String.trim(description)
    }
  end
  
  defp parse_decimal(""), do: nil
  defp parse_decimal(nil), do: nil
  defp parse_decimal(value) when is_binary(value) do
    case Decimal.parse(value) do
      {decimal, _} -> decimal
      :error -> nil
    end
  end
  
  defp parse_list(""), do: []
  defp parse_list(nil), do: []
  defp parse_list(value) when is_binary(value) do
    value
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end
  
  defp create_school_with_hierarchy(school_data) do
    # This will need to find or create the hierarchy first
    # Then create the school with proper relationships
    # Implementation will depend on the actual data structure
    {:ok, school_data}
  end
  
  defp create_user_with_assignments(user_data) do
    # Create user and set up organizational assignments
    # Implementation will depend on the actual data structure
    {:ok, user_data}
  end
  
  defp create_defect_code(defect_data) do
    Inspections.DefectCode
    |> Ash.Changeset.for_create(:create, defect_data)
    |> Ash.create()
  end
end