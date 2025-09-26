defmodule Fmma.Authentication.DeviceRegistration do
  @moduledoc """
  Handles agent device registration with approval-based workflow.

  Simplified Workflow:
  1. Agent opens app for first time → App captures device info + fingerprint
  2. Admin receives approval request → Reviews agent + device details
  3. Admin approves device → Device becomes active for inspections
  4. Agent uses biometric login for all subsequent access
  """
  
  use Ash.Resource,
    domain: Fmma.Authentication,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]

  # Test role-based authorization with bypass
  policies do
    # Test 3: Admin bypass for all actions
    bypass actor_attribute_equals(:role, "admin") do
      authorize_if always()
    end

    # Allow directors and supervisors for pending_approvals
    policy action(:pending_approvals) do
      authorize_if actor_attribute_equals(:role, "director")
      authorize_if actor_attribute_equals(:role, "supervisor")
    end

    # Allow self-registration (no actor needed)
    policy action(:self_register_with_device) do
      authorize_if always()
    end
  end
  
  postgres do
    table "device_registrations"
    repo Fmma.Repo

    identity_wheres_to_sql [
      unique_device_per_agent: "device_id IS NOT NULL AND agent_id IS NOT NULL",
      unique_device_id: "device_id IS NOT NULL",
      unique_phone_registration: "agent_phone IS NOT NULL"
    ]
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    # Device registration status
    attribute :status, :string, default: "pending_approval", public?: true  # "pending_approval", "approved", "rejected", "revoked"
    attribute :approval_notes, :string, public?: true  # Admin notes for approval/rejection

    # Self-registration data (simplified for testing)
    attribute :agent_name, :string, public?: true  # For self-registration
    attribute :agent_phone, :string, public?: true  # Contact verification
    attribute :agent_email, :string, public?: true  # Email address
    attribute :employee_id, :string, public?: true  # Optional - for government scaling
    attribute :department, :string, public?: true  # Optional - for organizational assignment
    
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
    
    # Approval and management
    attribute :requested_at, :utc_datetime, default: &DateTime.utc_now/0, public?: true
    attribute :approved_at, :utc_datetime, public?: true
    attribute :rejected_at, :utc_datetime, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    attribute :revoked_reason, :string, public?: true
    attribute :revoked_at, :utc_datetime, public?: true

    # Security features
    attribute :device_last_seen, :utc_datetime, public?: true
    attribute :auto_expire_days, :integer, default: 90, public?: true
    attribute :requires_location_validation, :boolean, default: true, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :agent, Fmma.Accounts.User do
      public? true
      allow_nil? true  # Allow nil for self-registration flow
    end

    belongs_to :approved_by, Fmma.Accounts.User do
      public? true
      allow_nil? true
    end
  end
  
  identities do
    identity :unique_device_per_agent, [:agent_id, :device_id] do
      where expr(not is_nil(device_id) and not is_nil(agent_id))
    end

    identity :unique_device_id, [:device_id] do
      where expr(not is_nil(device_id))
    end

    identity :unique_phone_registration, [:agent_phone] do
      where expr(not is_nil(agent_phone))
    end
  end
  
  actions do
    defaults [:destroy]

    update :update do
      accept [:agent_id, :approval_notes, :status, :last_location_lat, :last_location_lng, :location_updated_at, :last_used_at]
      primary? true
    end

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
    
    create :request_device_approval do
      accept [
        :device_id, :device_model, :device_os_version, :app_version,
        :fingerprint_template_hash, :agent_id
      ]
      change set_attribute(:status, "pending_approval")
      change set_attribute(:requested_at, &DateTime.utc_now/0)
      primary? true
    end
    
    read :pending_approvals do
      filter expr(status in ["pending_approval", "pending_user_approval"] and is_active == true)
      pagination do
        required? true
        offset? true
        keyset? true
        countable true
        default_limit 25
        max_page_size 100
      end
    end
    
    read :by_agent do
      argument :agent_id, :uuid, allow_nil?: false
      filter expr(agent_id == ^arg(:agent_id))
    end
    
    read :approved_devices do
      filter expr(status == "approved" and is_active == true)
    end

    read :by_device_id do
      argument :device_id, :string, allow_nil?: false
      filter expr(device_id == ^arg(:device_id))
      get? true
    end

    create :self_register_with_device do
      accept [
        :agent_name, :agent_phone, :agent_email, :employee_id, :department,
        :device_id, :device_model, :device_os_version, :app_version,
        :fingerprint_template_hash
      ]
      change set_attribute(:status, "pending_user_approval")
      change set_attribute(:requested_at, &DateTime.utc_now/0)

      change fn changeset, _context ->
        # Log registration details for debugging
        agent_name = Ash.Changeset.get_attribute(changeset, :agent_name)
        agent_phone = Ash.Changeset.get_attribute(changeset, :agent_phone)
        device_id = Ash.Changeset.get_attribute(changeset, :device_id)

        IO.puts("📝 BACKEND LOG: New self-registration request")
        IO.puts("👤 Agent Name: #{agent_name}")
        IO.puts("📞 Phone: #{agent_phone}")
        IO.puts("📱 Device ID: #{device_id}")
        IO.puts("🕐 Status: pending_user_approval")

        changeset
      end
    end
    
    update :approve_device do
      argument :approval_notes, :string
      argument :approved_by_id, :uuid, allow_nil?: false
      require_atomic? false

      change set_attribute(:status, "approved")
      change set_attribute(:approved_at, &DateTime.utc_now/0)

      change fn changeset, _context ->
        notes = Ash.Changeset.get_argument(changeset, :approval_notes)
        approved_by_id = Ash.Changeset.get_argument(changeset, :approved_by_id)
        current_record = changeset.data

        # Approval logging
        IO.puts("🔍 BACKEND LOG: Processing device approval")
        IO.puts("👤 Agent Name: #{current_record.agent_name}")
        IO.puts("📞 Phone: #{current_record.agent_phone}")
        IO.puts("📱 Device ID: #{current_record.device_id}")
        IO.puts("📝 Approval Notes: #{notes}")

        # For self-registered users, create User account first
        final_changeset = if is_nil(current_record.agent_id) do
          IO.puts("🔗 Creating User account for: #{current_record.agent_name}")

          # Create User account before setting agent_id
          user_creation_result = Ash.create(Fmma.Accounts.User, %{
            name: current_record.agent_name,
            email: current_record.agent_email || "#{current_record.agent_phone}@temp.fmma.local",
            password_hash: "$2b$12$default.hash.for.biometric.users",
            phone: current_record.agent_phone,
            role: "inspector",
            employee_id: current_record.employee_id,
            department: current_record.department,
            biometric_enabled: true,
            is_active: true
          }, upsert?: true, upsert_identity: :unique_email)

          case user_creation_result do
            {:ok, new_user} ->
              IO.puts("✅ Created User account: #{new_user.id} for #{new_user.name}")
              Ash.Changeset.change_attribute(changeset, :agent_id, new_user.id)
            {:error, error} ->
              IO.puts("❌ Failed to create User account: #{inspect(error)}")
              # Don't approve if user creation fails
              Ash.Changeset.add_error(changeset, :agent_id, "Failed to create user account")
          end
        else
          IO.puts("✅ Agent already linked: #{current_record.agent_id}")
          changeset
        end

        final_changeset
        |> Ash.Changeset.change_attribute(:approval_notes, notes)
        |> Ash.Changeset.change_attribute(:approved_by_id, approved_by_id)
      end
    end

    update :reject_device do
      argument :rejection_reason, :string, allow_nil?: false
      argument :approved_by_id, :uuid, allow_nil?: false
      require_atomic? false

      change set_attribute(:status, "rejected")
      change set_attribute(:rejected_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        reason = Ash.Changeset.get_argument(changeset, :rejection_reason)
        approved_by_id = Ash.Changeset.get_argument(changeset, :approved_by_id)

        changeset
        |> Ash.Changeset.change_attribute(:approval_notes, reason)
        |> Ash.Changeset.change_attribute(:approved_by_id, approved_by_id)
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
    validate one_of(:status, ["pending_approval", "pending_user_approval", "approved", "rejected", "revoked"])
    validate numericality(:last_location_lat, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:last_location_lng, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate numericality(:auto_expire_days, greater_than: 0, less_than_or_equal_to: 365)

    # Phone number validation for self-registration
    validate match(:agent_phone, ~r/^\+?[\d\s\-\(\)]+$/) do
      on [:create]
      where [present(:agent_phone)]
    end

    # Employee ID validation (optional)
    validate match(:employee_id, ~r/^[A-Z0-9\-]+$/) do
      on [:create]
      where [present(:employee_id)]
    end

    # Email validation (optional but must be valid if provided)
    validate match(:agent_email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/) do
      on [:create]
      where [present(:agent_email)]
    end
  end
end