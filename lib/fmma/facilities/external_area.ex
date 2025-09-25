defmodule Fmma.Facilities.ExternalArea do
  @moduledoc """
  Represents external areas outside buildings that require inspection.
  Based on SOP requirement for "External Grounds: Cover parking, fencing,
  landscape beds, irrigation zones, and gates."

  This is parallel to Building resource and belongs directly to LayoutTemplate.
  """

  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]

  postgres do
    table "external_areas"
    repo Fmma.Repo
  end

  graphql do
    type :external_area
    queries do
      list :external_areas, :read
      get :external_area, :read
    end
    mutations do
      create :create_external_area, :create
      update :update_external_area, :update
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :area_type, :string, allow_nil?: false, public?: true  # "parking", "sports", "landscape", "perimeter", "utilities"
    attribute :area_sqm, :decimal, public?: true
    attribute :has_lighting, :boolean, default: false, public?: true
    attribute :has_security_cameras, :boolean, default: false, public?: true
    attribute :access_control_type, :string, public?: true  # "open", "gated", "restricted"
    attribute :maintenance_priority, :string, default: "medium", public?: true  # "low", "medium", "high"
    attribute :description, :string, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  relationships do
    belongs_to :layout_template, Fmma.Facilities.LayoutTemplate do
      public? true
      allow_nil? false
    end

    has_many :external_sections, Fmma.Facilities.ExternalSection do
      public? true
    end
  end

  identities do
    identity :unique_external_area_in_template, [:layout_template_id, :code]
  end

  actions do
    defaults [:read, :update, :destroy]

    create :create do
      accept [
        :name, :code, :area_type, :area_sqm, :has_lighting,
        :has_security_cameras, :access_control_type, :maintenance_priority,
        :description, :layout_template_id
      ]
      primary? true
    end

    read :by_template do
      argument :layout_template_id, :uuid, allow_nil?: false
      filter expr(layout_template_id == ^arg(:layout_template_id))
    end

    read :by_area_type do
      argument :area_type, :string, allow_nil?: false
      filter expr(area_type == ^arg(:area_type))
    end

    read :with_security_cameras do
      filter expr(has_security_cameras == true)
    end

    read :high_priority do
      filter expr(maintenance_priority == "high")
    end
  end

  validations do
    validate one_of(:area_type, [
      "parking", "sports_field", "playground", "landscape", "perimeter",
      "utilities", "storage_external", "entrance_plaza", "walkways"
    ])
    validate one_of(:access_control_type, ["open", "gated", "restricted"])
    validate one_of(:maintenance_priority, ["low", "medium", "high"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:area_sqm, greater_than: 0)
  end
end