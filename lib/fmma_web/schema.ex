defmodule FmmaWeb.Schema do
  @moduledoc """
  FMMA RPC-only architecture.
  GraphQL schema removed in favor of AshTypescript RPC for better React integration.
  All API operations now available via type-safe RPC functions.
  
  To re-enable GraphQL, add:
  use AshGraphql, domains: [Fmma.Facilities, Fmma.Accounts, Fmma.Inspections]
  """
  
  # Minimal Absinthe schema to prevent compilation errors
  use Absinthe.Schema
  
  query do
    field :health_check, :string do
      resolve fn _, _, _ -> {:ok, "RPC API is running"} end
    end
  end
end