defmodule Fmma.Authentication.DeviceRegistration do
  @moduledoc """
  Handles agent device registration with 6-digit codes and IMEI binding.
  
  Workflow:
  1. Admin creates agent + generates 6-digit code
  2. Agent enters code on device → validates code
  3. App captures IMEI + fingerprint → binds device
  4. Agent can now perform inspections with biometric validation
  """
  
  use Ash.Resource,
    domain: Fmma.Authentication,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "device_registrations"
    repo Fmma.Repo
    
    identity_wheres_to_sql [
      unique_device_per_agent: "device_id IS NOT NULL"
    ]
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # 6-digit registration code
    attribute :registration_code, :string, allow_nil?: false, public?: true
    attribute :status, :string, default: "pending", public?: true  # "pending", "bound", "revoked"
    
    # Device information (captured when agent registers)
    attribute :device_id, :string, public?: true  # Android IMEI or device identifier
    attribute :device_model, :string, public?: true  # "Samsung Galaxy S21", etc.
    attribute :device_os_version, :string, public?: true  # Android version
    attribute :app_version, :string, public?: true  # FMMA app version
    
    # Security and validation
    attribute :fingerprint_template_hash, :string, public?: true, sensitive?: true
    attribute :device_bound_at, :utc_datetime, public?: true
    attribute :last_used_at, :utc_datetime, public?: true
    attribute :last_location_lat, :decimal, public?: true  # For supervisor monitoring
    attribute :last_location_lng, :decimal, public?: true
    attribute :location_updated_at, :utc_datetime, public?: true
    
    # Expiry and management
    attribute :expires_at, :utc_datetime, allow_nil?: false, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    attribute :revoked_reason, :string, public?: true
    attribute :revoked_at, :utc_datetime, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :agent, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :created_by, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
  end
  
  identities do
    identity :unique_registration_code, [:registration_code]
    identity :unique_device_per_agent, [:agent_id, :device_id] do
      where expr(not is_nil(device_id))
    end
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:registration_code, :expires_at, :agent_id]
      change fn changeset, _context ->
        case Ash.Changeset.get_attribute(changeset, :registration_code) do
          nil ->
            # Generate unique 6-digit code
            code = :rand.uniform(900_000) + 100_000 |> to_string()
            Ash.Changeset.change_attribute(changeset, :registration_code, code)
          _ ->
            changeset
        end
      end
      primary? true
    end
    
    read :validate_code do
      argument :code, :string, allow_nil?: false
      filter expr(registration_code == ^arg(:code) and 
                  status == "pending" and 
                  expires_at > ^DateTime.utc_now() and
                  is_active == true)
      get? true
    end
    
    read :by_agent do
      argument :agent_id, :uuid, allow_nil?: false
      filter expr(agent_id == ^arg(:agent_id))
    end
    
    read :active_devices do
      filter expr(status == "bound" and is_active == true)
    end
    
    read :pending_registrations do
      filter expr(status == "pending" and expires_at > ^DateTime.utc_now())
    end
    
    update :bind_device do
      argument :device_id, :string, allow_nil?: false
      argument :device_model, :string
      argument :device_os_version, :string
      argument :app_version, :string
      argument :fingerprint_template, :string, allow_nil?: false, sensitive?: true
      require_atomic? false
      
      change set_attribute(:status, "bound")
      change set_attribute(:device_bound_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        device_id = Ash.Changeset.get_argument(changeset, :device_id)
        device_model = Ash.Changeset.get_argument(changeset, :device_model)
        device_os = Ash.Changeset.get_argument(changeset, :device_os_version)
        app_version = Ash.Changeset.get_argument(changeset, :app_version)
        fingerprint = Ash.Changeset.get_argument(changeset, :fingerprint_template)
        
        # Hash the fingerprint template for security
        fingerprint_hash = if fingerprint do
          :crypto.hash(:sha256, fingerprint) |> Base.encode64()
        else
          nil
        end
        
        changeset
        |> Ash.Changeset.change_attribute(:device_id, device_id)
        |> Ash.Changeset.change_attribute(:device_model, device_model)
        |> Ash.Changeset.change_attribute(:device_os_version, device_os)
        |> Ash.Changeset.change_attribute(:app_version, app_version)
        |> Ash.Changeset.change_attribute(:fingerprint_template_hash, fingerprint_hash)
      end
    end
    
    update :update_location do
      argument :latitude, :decimal, allow_nil?: false
      argument :longitude, :decimal, allow_nil?: false
      require_atomic? false
      
      change set_attribute(:last_used_at, &DateTime.utc_now/0)
      change set_attribute(:location_updated_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        lat = Ash.Changeset.get_argument(changeset, :latitude)
        lng = Ash.Changeset.get_argument(changeset, :longitude)
        
        changeset
        |> Ash.Changeset.change_attribute(:last_location_lat, lat)
        |> Ash.Changeset.change_attribute(:last_location_lng, lng)
      end
    end
    
    update :revoke_device do
      argument :reason, :string, allow_nil?: false
      require_atomic? false
      
      change set_attribute(:status, "revoked")
      change set_attribute(:is_active, false)
      change set_attribute(:revoked_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        reason = Ash.Changeset.get_argument(changeset, :reason)
        if reason do
          Ash.Changeset.change_attribute(changeset, :revoked_reason, reason)
        else
          changeset
        end
      end
    end
  end
  
  
  validations do
    validate one_of(:status, ["pending", "bound", "revoked"])
    validate match(:registration_code, ~r/^\d{6}$/)
    validate numericality(:last_location_lat, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:last_location_lng, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
  end
end