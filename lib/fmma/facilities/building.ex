defmodule Fmma.Facilities.Building do
  @moduledoc """
  Represents a building within a school or as part of a layout template.
  Buildings contain zones and rooms.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "buildings"
    repo Fmma.Repo
    
    identity_wheres_to_sql [
      unique_building_in_school: "school_id IS NOT NULL",
      unique_building_in_template: "layout_template_id IS NOT NULL"
    ]
  end
  
  graphql do
    type :building
    queries do
      list :buildings, :read
      get :building, :read
    end
    mutations do
      create :create_building, :create
      update :update_building, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :building_type, :string, allow_nil?: false, public?: true  # "main", "annex", "gymnasium", "lab", "admin"
    attribute :floor_count, :integer, allow_nil?: false, public?: true
    attribute :total_area_sqm, :decimal, public?: true
    attribute :construction_year, :integer, public?: true
    attribute :description, :string, public?: true
    
    # Building coordinates relative to school plot
    attribute :plot_position_x, :decimal, public?: true
    attribute :plot_position_y, :decimal, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :school, Fmma.Facilities.School do
      public? true
      allow_nil? true
    end
    
    belongs_to :layout_template, Fmma.Facilities.LayoutTemplate do
      public? true
      allow_nil? true
    end
    
    has_many :zones, Fmma.Facilities.Zone do
      public? true
    end
  end
  
  identities do
    identity :unique_building_in_school, [:school_id, :code] do
      where expr(not is_nil(school_id))
    end
    identity :unique_building_in_template, [:layout_template_id, :code] do
      where expr(not is_nil(layout_template_id))
    end
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [
        :name, :code, :building_type, :floor_count, :total_area_sqm,
        :construction_year, :description, :plot_position_x, :plot_position_y,
        :school_id, :layout_template_id
      ]
      primary? true
    end
    
    read :by_school do
      argument :school_id, :uuid, allow_nil?: false
      filter expr(school_id == ^arg(:school_id))
    end
    
    read :by_template do
      argument :layout_template_id, :uuid, allow_nil?: false
      filter expr(layout_template_id == ^arg(:layout_template_id))
    end
    
    read :by_building_type do
      argument :building_type, :string, allow_nil?: false
      filter expr(building_type == ^arg(:building_type))
    end
  end
  
  validations do
    validate one_of(:building_type, ["main", "annex", "gymnasium", "laboratory", "administration", "library", "cafeteria", "mosque", "clinic"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:floor_count, greater_than: 0)
    validate numericality(:total_area_sqm, greater_than: 0)
    validate numericality(:construction_year, greater_than: 1900, less_than_or_equal_to: 2030)
    
    # Note: Custom validation for exactly_one_of would need proper implementation
    # For now, this constraint is handled at the application level
  end
end