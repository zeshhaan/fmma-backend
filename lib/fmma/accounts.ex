defmodule Fmma.Accounts do
  @moduledoc """
  The Accounts domain handles user management, authentication, and role-based access control.
  
  Roles hierarchy: Director > Project Manager > Supervisor > Inspector
  """
  
  use Ash.Domain,
    extensions: [AshTypescript.Rpc]

  typescript_rpc do
    resource Fmma.Accounts.User do
      rpc_action :list_users, :read
      rpc_action :create_user, :create
      rpc_action :get_users_by_role, :by_role
      rpc_action :get_active_users, :active_users
    end
  end
  
  resources do
    resource Fmma.Accounts.User
    resource Fmma.Accounts.Token
  end
end