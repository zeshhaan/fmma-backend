defmodule Fmma.Facilities.AssetTypes do
  @moduledoc """
  Shared asset type definitions for consistency across Asset and DefectCode resources.
  This ensures defect codes can only reference valid asset types.
  """

  @civil_assets [
    "wall", "ceiling", "floor", "door", "window", "roof", "plaster",
    "paint", "tile", "stairs", "handrail"
  ]

  @mep_assets [
    "air_conditioner", "hvac_unit", "duct", "fan", "light_fixture",
    "switch", "socket", "electrical_panel", "wiring", "faucet",
    "toilet", "sink", "pipe", "drain", "water_heater", "pump"
  ]

  @ffe_assets [
    "desk", "chair", "board", "shelf", "cabinet", "wardrobe",
    "projector", "computer", "printer", "tv", "speaker"
  ]

  @soft_service_assets [
    "fire_extinguisher", "emergency_light", "exit_sign", "cctv_camera",
    "access_control", "alarm", "intercom"
  ]

  @all_asset_types @civil_assets ++ @mep_assets ++ @ffe_assets ++ @soft_service_assets

  def civil_assets, do: @civil_assets
  def mep_assets, do: @mep_assets
  def ffe_assets, do: @ffe_assets
  def soft_service_assets, do: @soft_service_assets
  def all_asset_types, do: @all_asset_types

  @doc """
  Returns the category for a given asset type.
  Used for validation and ensuring defect codes match asset categories.
  """
  def category_for_asset_type(asset_type) do
    cond do
      asset_type in @civil_assets -> "civil"
      asset_type in @mep_assets -> "mep"
      asset_type in @ffe_assets -> "ffe"
      asset_type in @soft_service_assets -> "soft_services"
      true -> nil
    end
  end

  @doc """
  Returns all asset types for a given category.
  """
  def asset_types_for_category("civil"), do: @civil_assets
  def asset_types_for_category("mep"), do: @mep_assets
  def asset_types_for_category("ffe"), do: @ffe_assets
  def asset_types_for_category("soft_services"), do: @soft_service_assets
  def asset_types_for_category(_), do: []
end