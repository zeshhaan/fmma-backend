defmodule Fmma.Inspections.DefectCode.Validations do
  @moduledoc """
  Custom validations for DefectCode resource to ensure consistency
  with asset types and categories.
  """

  alias Fmma.Facilities.AssetTypes

  @doc """
  Validates that the asset_type matches the selected category.
  For example, 'air_conditioner' should only be used with 'mep' category.
  """
  def validate_asset_type_category_match(changeset, _opts) do
    case {Ash.Changeset.get_attribute(changeset, :category),
          Ash.Changeset.get_attribute(changeset, :asset_type)} do
      {nil, _} -> :ok  # Category not set, let other validations handle
      {_, nil} -> :ok  # Asset type not set, let other validations handle
      {category, asset_type} ->
        expected_category = AssetTypes.category_for_asset_type(asset_type)

        if expected_category == category do
          :ok
        else
          {:error, field: :asset_type, message: "Asset type '#{asset_type}' belongs to category '#{expected_category}', not '#{category}'"}
        end
    end
  end
end