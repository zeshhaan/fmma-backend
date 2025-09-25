defmodule Fmma.Authentication do
  @moduledoc """
  The Authentication domain handles user registration, device binding, and access control.
  
  Supports two registration flows:
  1. Standard users (Director/Manager/Supervisor): Invite-based email registration
  2. Agents: Device-based registration with 6-digit codes and fingerprint binding
  """
  
  use Ash.Domain,
    extensions: [AshTypescript.Rpc]

  typescript_rpc do
    resource Fmma.Authentication.InviteCode do
      rpc_action :create_invite, :create
      rpc_action :validate_invite, :validate_code
      rpc_action :accept_invite, :accept_invite
    end
    
    resource Fmma.Authentication.DeviceRegistration do
      rpc_action :request_device_approval, :request_device_approval
      rpc_action :self_register_with_device, :self_register_with_device
      rpc_action :get_pending_approvals, :pending_approvals
      rpc_action :get_approved_agents, :approved_devices
      rpc_action :approve_device, :approve_device
      rpc_action :reject_device, :reject_device
      rpc_action :get_agent_devices, :by_agent
      rpc_action :check_device_status, :by_device_id
      rpc_action :update_agent_location, :update_location
    end
    
    resource Fmma.Authentication.BiometricTemplate do
      rpc_action :store_fingerprint, :create
      rpc_action :validate_fingerprint, :validate
      rpc_action :revoke_device_access, :revoke
    end
  end

  resources do
    resource Fmma.Authentication.InviteCode
    resource Fmma.Authentication.InviteCode.Version
    resource Fmma.Authentication.DeviceRegistration
    resource Fmma.Authentication.DeviceRegistration.Version
    resource Fmma.Authentication.BiometricTemplate
    resource Fmma.Authentication.BiometricTemplate.Version
  end
end