defmodule Fmma.Authentication.InviteCode do
  @moduledoc """
  Represents invitation codes for user registration.
  
  Standard users (Director/Manager/Supervisor) receive email invites with pre-filled data.
  Agents receive 6-digit codes for device-based registration.
  """
  
  use Ash.Resource,
    domain: Fmma.Authentication,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "invite_codes"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # Invite details
    attribute :code, :string, allow_nil?: false, public?: true  # "ABC123" or "123456" for agents
    attribute :invite_type, :string, allow_nil?: false, public?: true  # "standard", "agent"
    attribute :email, :string, public?: true  # Pre-filled for standard users
    attribute :role, :string, allow_nil?: false, public?: true  # "director", "project_manager", etc.
    attribute :first_name, :string, public?: true  # Pre-filled if known
    attribute :last_name, :string, public?: true
    
    # Status and lifecycle
    attribute :status, :string, default: "pending", public?: true  # "pending", "accepted", "expired", "cancelled"
    attribute :expires_at, :utc_datetime, allow_nil?: false, public?: true
    attribute :accepted_at, :utc_datetime, public?: true
    attribute :used_by_user_id, :uuid, public?: true
    
    # Organizational assignments (pre-configured)
    attribute :assigned_province_id, :uuid, public?: true
    attribute :assigned_cluster_ids, {:array, :uuid}, public?: true
    attribute :assigned_group_ids, {:array, :uuid}, public?: true
    
    # Admin tracking
    attribute :created_by_user_id, :uuid, allow_nil?: false, public?: true
    attribute :notes, :string, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :created_by, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :used_by, Fmma.Accounts.User do
      public? true
      allow_nil? true
    end
    
    belongs_to :assigned_province, Fmma.Facilities.Province do
      public? true
      allow_nil? true
    end
  end
  
  identities do
    identity :unique_code, [:code]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:code, :invite_type, :email, :role, :first_name, :last_name, 
              :expires_at, :assigned_province_id, :assigned_cluster_ids, 
              :assigned_group_ids, :created_by_user_id, :notes]
      primary? true
    end
    
    read :validate_code do
      argument :code, :string, allow_nil?: false
      filter expr(code == ^arg(:code) and status == "pending" and expires_at > ^DateTime.utc_now())
      get? true
    end
    
    read :by_type do
      argument :invite_type, :string, allow_nil?: false
      filter expr(invite_type == ^arg(:invite_type))
    end
    
    read :pending_invites do
      filter expr(status == "pending" and expires_at > ^DateTime.utc_now())
    end
    
    read :expired_invites do
      filter expr(expires_at <= ^DateTime.utc_now() and status == "pending")
    end
    
    update :accept_invite do
      argument :user_id, :uuid, allow_nil?: false
      require_atomic? false
      
      change set_attribute(:status, "accepted")
      change set_attribute(:accepted_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        user_id = Ash.Changeset.get_argument(changeset, :user_id)
        if user_id do
          Ash.Changeset.change_attribute(changeset, :used_by_user_id, user_id)
        else
          changeset
        end
      end
    end
    
    update :expire_invite do
      change set_attribute(:status, "expired")
    end
    
    update :cancel_invite do
      change set_attribute(:status, "cancelled")
    end
  end
  
  validations do
    validate one_of(:invite_type, ["standard", "agent"])
    validate one_of(:role, ["director", "project_manager", "supervisor", "inspector"])
    validate one_of(:status, ["pending", "accepted", "expired", "cancelled"])
    validate match(:code, ~r/^[A-Z0-9]+$/)
    # Agent codes validation will be handled by application logic
  end
end