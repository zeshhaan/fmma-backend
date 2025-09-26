defmodule Fmma.Facilities.School do
  @moduledoc """
  Represents a school facility where inspections take place.
  Each school can use a layout template or have a custom layout.
  """
  
  use Ash.Resource,
    domain: Fmma.Facilities,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [AshGraphql.Resource, AshArchival.Resource]

  # FMMA role-based policies for school management
  policies do
    # Admin bypass for system administration
    bypass actor_attribute_equals(:role, "admin") do
      authorize_if always()
    end

    # All web management roles can manage schools
    policy action_type([:read, :create, :update, :destroy]) do
      authorize_if actor_attribute_equals(:role, "director")
      authorize_if actor_attribute_equals(:role, "project_manager")
      authorize_if actor_attribute_equals(:role, "supervisor")
    end

    # Inspector cannot access via web interface (mobile only)
    policy action_type([:read, :create, :update, :destroy]) do
      forbid_if actor_attribute_equals(:role, "inspector")
    end
  end
  
  postgres do
    table "schools"
    repo Fmma.Repo
  end
  
  graphql do
    type :school
    queries do
      list :schools, :read
      get :school, :read
    end
    mutations do
      create :create_school, :create
      update :update_school, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :school_type, :string, allow_nil?: false, public?: true  # "male", "female", "mixed"
    attribute :address, :string, public?: true
    attribute :city, :string, public?: true
    attribute :postal_code, :string, public?: true
    
    # GPS coordinates for location validation
    attribute :latitude, :decimal, public?: true
    attribute :longitude, :decimal, public?: true
    attribute :gps_radius_meters, :integer, default: 100, public?: true
    
    # QR code for check-in
    attribute :qr_code, :string, allow_nil?: false, public?: true
    
    # Contact information
    attribute :principal_name, :string, public?: true
    attribute :principal_phone, :string, public?: true
    attribute :principal_email, :string, public?: true
    
    # Operational info
    attribute :student_count, :integer, public?: true
    attribute :staff_count, :integer, public?: true
    attribute :operating_hours_start, :time, public?: true
    attribute :operating_hours_end, :time, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :group, Fmma.Facilities.Group do
      public? true
      allow_nil? false
    end
    
    belongs_to :layout_template, Fmma.Facilities.LayoutTemplate do
      public? true
      allow_nil? true
    end

    # Buildings come from the layout template, not directly from school
    # This follows the business model: Template → Buildings → Zones → Rooms → Assets
  end
  
  identities do
    identity :unique_code, [:code]
    identity :unique_qr_code, [:qr_code]
  end
  
  actions do
    defaults [:update, :destroy]

    read :read do
      primary? true
      pagination do
        required? true
        offset? true
        keyset? true
        countable true
        default_limit 20
        max_page_size 100
      end
    end
    
    create :create do
      accept [
        :name, :code, :school_type, :address, :city, :postal_code,
        :latitude, :longitude, :gps_radius_meters, :qr_code,
        :principal_name, :principal_phone, :principal_email,
        :student_count, :staff_count, :operating_hours_start, :operating_hours_end,
        :is_active, :group_id, :layout_template_id
      ]
      primary? true
    end
    
    read :by_group do
      argument :group_id, :uuid, allow_nil?: false
      filter expr(group_id == ^arg(:group_id))
    end
    
    read :by_qr_code do
      argument :qr_code, :string, allow_nil?: false
      filter expr(qr_code == ^arg(:qr_code))
      get? true
    end
    
    read :active_schools do
      filter expr(is_active == true)
    end
    
    update :generate_qr_code do
      require_atomic? false  # QR code generation requires custom logic
      
      change fn changeset, _context ->
        # Generate unique QR code for school gate
        school_code = Ash.Changeset.get_attribute(changeset, :code)
        school_id = Ash.Changeset.get_attribute(changeset, :id)
        
        if school_code && school_id do
          qr_code = Fmma.Services.QrCodeService.generate_school_qr_code(school_id, school_code)
          Ash.Changeset.change_attribute(changeset, :qr_code, qr_code)
        else
          changeset
        end
      end
    end
    
    read :by_location do
      argument :latitude, :decimal, allow_nil?: false
      argument :longitude, :decimal, allow_nil?: false
      argument :radius_km, :decimal, default: 1.0
      # Note: This would need PostGIS for proper geographic queries
      filter expr(latitude == ^arg(:latitude) and longitude == ^arg(:longitude))
    end

    read :school_for_inspection do
      argument :id, :uuid, allow_nil?: false
      filter expr(id == ^arg(:id))
      get? true
      # This action loads complete school data with hierarchy for mobile inspection
    end
    
    create :create_with_qr do
      change fn changeset, _context ->
        case Ash.Changeset.get_attribute(changeset, :qr_code) do
          nil ->
            qr_code = "SCH_" <> (:crypto.strong_rand_bytes(8) |> Base.encode32(case: :lower, padding: false))
            Ash.Changeset.change_attribute(changeset, :qr_code, qr_code)
          _ ->
            changeset
        end
      end
    end
  end
  
  validations do
    validate one_of(:school_type, ["male", "female", "mixed"])
    validate match(:code, ~r/^[A-Z0-9_]+$/)
    validate numericality(:latitude, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:longitude, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate numericality(:gps_radius_meters, greater_than: 0)
    validate numericality(:student_count, greater_than: 0)
    validate numericality(:staff_count, greater_than: 0)
  end
end