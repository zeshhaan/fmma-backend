defmodule Fmma.Facilities.ExternalSection do
  @moduledoc """
  Represents specific sections within external areas for detailed inspection.
  For example, "North Parking Section", "Main Gate Area", "Sports Field Center".

  This is equivalent to Room for buildings but for external areas.
  """

  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]

  postgres do
    table "external_sections"
    repo Fmma.Repo
  end

  graphql do
    type :external_section
    queries do
      list :external_sections, :read
      get :external_section, :read
    end
    mutations do
      create :create_external_section, :create
      update :update_external_section, :update
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :section_type, :string, allow_nil?: false, public?: true
    attribute :area_sqm, :decimal, public?: true
    attribute :surface_type, :string, public?: true  # "concrete", "asphalt", "grass", "gravel", "paved"
    attribute :drainage_type, :string, public?: true  # "surface", "subsurface", "none"
    attribute :accessibility_compliant, :boolean, default: false, public?: true
    attribute :requires_special_access, :boolean, default: false, public?: true
    attribute :inspection_frequency, :string, default: "monthly", public?: true
    attribute :description, :string, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  relationships do
    belongs_to :external_area, Fmma.Facilities.ExternalArea do
      public? true
      allow_nil? false
    end

    has_many :external_assets, Fmma.Facilities.ExternalAsset do
      public? true
    end
  end

  identities do
    identity :unique_section_in_external_area, [:external_area_id, :code]
  end

  actions do
    defaults [:read, :update, :destroy]

    create :create do
      accept [
        :name, :code, :section_type, :area_sqm, :surface_type,
        :drainage_type, :accessibility_compliant, :requires_special_access,
        :inspection_frequency, :description, :external_area_id
      ]
      primary? true
    end

    read :by_external_area do
      argument :external_area_id, :uuid, allow_nil?: false
      filter expr(external_area_id == ^arg(:external_area_id))
    end

    read :by_section_type do
      argument :section_type, :string, allow_nil?: false
      filter expr(section_type == ^arg(:section_type))
    end

    read :by_surface_type do
      argument :surface_type, :string, allow_nil?: false
      filter expr(surface_type == ^arg(:surface_type))
    end

    read :accessibility_compliant do
      filter expr(accessibility_compliant == true)
    end

    read :high_frequency_inspection do
      filter expr(inspection_frequency in ["daily", "weekly"])
    end
  end

  validations do
    validate one_of(:section_type, [
      "parking_section", "gate_area", "fence_section", "landscape_bed",
      "irrigation_zone", "sports_court", "playground_area", "walkway_section",
      "utility_area", "storage_yard", "entrance_plaza"
    ])
    validate one_of(:surface_type, ["concrete", "asphalt", "grass", "gravel", "paved", "dirt", "tile"])
    validate one_of(:drainage_type, ["surface", "subsurface", "storm_drain", "none"])
    validate one_of(:inspection_frequency, ["daily", "weekly", "monthly", "quarterly", "annually"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:area_sqm, greater_than: 0)
  end
end