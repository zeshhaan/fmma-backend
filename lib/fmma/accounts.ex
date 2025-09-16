defmodule Fmma.Accounts do
  @moduledoc """
  The Accounts domain handles user management, authentication, and role-based access control.
  
  Roles hierarchy: Director > Project Manager > Supervisor > Inspector
  """
  
  use Ash.Domain
  
  resources do
    resource Fmma.Accounts.User
    resource Fmma.Accounts.Token
  end
end