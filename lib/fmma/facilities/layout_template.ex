defmodule Fmma.Facilities.LayoutTemplate do
  @moduledoc """
  Represents a reusable layout template that can be shared across multiple schools.
  This allows 100 schools to use the same building layout template.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "layout_templates"
    repo Fmma.Repo
  end
  
  graphql do
    type :layout_template
    queries do
      list :layout_templates, :read
      get :layout_template, :read
    end
    mutations do
      create :create_layout_template, :create
      update :update_layout_template, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :description, :string, public?: true
    attribute :school_type, :string, allow_nil?: false, public?: true  # "male", "female", "mixed"
    attribute :capacity_students, :integer, public?: true
    attribute :total_area_sqm, :decimal, public?: true
    attribute :blueprint_url, :string, public?: true  # URL to layout blueprint/diagram
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    has_many :schools, Fmma.Facilities.School do
      public? true
    end
    
    has_many :buildings, Fmma.Facilities.Building do
      public? true
    end

    has_many :external_areas, Fmma.Facilities.ExternalArea do
      public? true
    end
  end
  
  identities do
    identity :unique_code, [:code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:name, :code, :description, :school_type, :capacity_students, :total_area_sqm, :blueprint_url]
      primary? true
    end
    
    read :by_school_type do
      argument :school_type, :string, allow_nil?: false
      filter expr(school_type == ^arg(:school_type))
    end
    
    read :popular_templates do
      prepare build(sort: [schools_count: :desc], limit: 10)
    end
  end
  
  aggregates do
    count :schools_count, :schools
  end
  
  validations do
    validate one_of(:school_type, ["male", "female", "mixed"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:capacity_students, greater_than: 0)
  end
end