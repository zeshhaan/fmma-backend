defmodule Fmma.Accounts.User do
  @moduledoc """
  Represents a user in the FMMA system with role-based access control.
  
  Roles:
  - director: Project Director (highest level, province-wide access)
  - project_manager: FM Manager (cluster-level management)
  - supervisor: FM Engineer (group-level supervision)
  - inspector: FM Agent (field inspection execution)
  """
  
  use Ash.Resource,
    domain: Fmma.Accounts,
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshGraphql.Resource, 
      AshArchival.Resource
    ]
  
  postgres do
    table "users"
    repo Fmma.Repo
  end
  
  # Authentication will be configured separately in the domain
  
  graphql do
    type :user
    queries do
      list :users, :read
      get :user, :read
    end
    mutations do
      create :create_user, :create
      update :update_user, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    
    # Basic user info
    attribute :email, :string, allow_nil?: false, public?: true
    attribute :password_hash, :string, allow_nil?: false, sensitive?: true
    attribute :name, :string, allow_nil?: false, public?: true  # Full name for mobile compatibility
    attribute :phone, :string, public?: true

    
    # Role and organizational assignment
    attribute :role, :string, allow_nil?: false, public?: true
    attribute :employee_id, :string, allow_nil?: true, public?: true
    attribute :department, :string, public?: true
    
    # Biometric authentication support
    attribute :biometric_enabled, :boolean, default: false, public?: true
    attribute :biometric_template_hash, :string, sensitive?: true  # Hashed biometric template
    
    # Profile and status
    attribute :avatar_url, :string, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    attribute :last_login_at, :utc_datetime, public?: true
    attribute :password_changed_at, :utc_datetime, public?: true
    
    # Location and assignment info
    attribute :assigned_province_id, :uuid, public?: true
    attribute :assigned_cluster_ids, {:array, :uuid}, public?: true
    attribute :assigned_group_ids, {:array, :uuid}, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :assigned_province, Fmma.Facilities.Province do
      public? true
      allow_nil? true
    end
  end
  
  identities do
    identity :unique_email, [:email]
    identity :unique_employee_id, [:employee_id]
  end
  
  actions do
    defaults [:read, :update, :destroy]

    create :create do
      accept [
        :name, :email, :phone, :role,
        :employee_id, :department, :is_active, :password_hash,
        :biometric_enabled
      ]
      primary? true
    end

    read :by_role do
      argument :role, :string, allow_nil?: false
      filter expr(role == ^arg(:role))
    end

    read :active_users do
      filter expr(is_active == true)
    end
  end


  validations do
    validate one_of(:role, ["director", "project_manager", "supervisor", "inspector"])
    validate match(:email, ~r/^[^\s]+@[^\s]+\.[^\s]+$/)
    validate match(:employee_id, ~r/^[A-Z0-9_]+$/) do
      where [present(:employee_id)]
    end
  end
end