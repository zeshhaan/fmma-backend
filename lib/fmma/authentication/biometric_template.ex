defmodule Fmma.Authentication.BiometricTemplate do
  @moduledoc """
  Stores hashed fingerprint templates for agent authentication.
  Never stores actual biometric data - only hashes for validation.
  """
  
  use Ash.Resource,
    domain: Fmma.Authentication,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "biometric_templates"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  attributes do
    uuid_primary_key :id
    
    attribute :template_hash, :string, allow_nil?: false, public?: true, sensitive?: true
    attribute :template_type, :string, default: "fingerprint", public?: true
    attribute :device_id, :string, allow_nil?: false, public?: true
    attribute :is_active, :boolean, default: true, public?: true
    attribute :last_validated_at, :utc_datetime, public?: true
    attribute :validation_count, :integer, default: 0, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :agent, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :device_registration, Fmma.Authentication.DeviceRegistration do
      public? true
      allow_nil? false
    end
  end
  
  identities do
    identity :unique_template_per_device, [:agent_id, :device_id]
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:template_hash, :template_type, :device_id, :agent_id, :device_registration_id]
      primary? true
    end
    
    read :validate do
      argument :agent_id, :uuid, allow_nil?: false
      argument :device_id, :string, allow_nil?: false
      argument :template_hash, :string, allow_nil?: false
      
      filter expr(agent_id == ^arg(:agent_id) and 
                  device_id == ^arg(:device_id) and
                  template_hash == ^arg(:template_hash) and
                  is_active == true)
      get? true
    end
    
    update :record_validation do
      require_atomic? false
      
      change set_attribute(:last_validated_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        current_count = Ash.Changeset.get_attribute(changeset, :validation_count) || 0
        Ash.Changeset.change_attribute(changeset, :validation_count, current_count + 1)
      end
    end
    
    update :revoke do
      change set_attribute(:is_active, false)
    end
  end
  
  
  validations do
    validate one_of(:template_type, ["fingerprint", "face"])
    validate one_of(:status, ["pending", "bound", "revoked"])
    validate numericality(:validation_count, greater_than_or_equal_to: 0)
  end
end