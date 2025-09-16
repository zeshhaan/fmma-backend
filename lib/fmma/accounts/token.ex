defmodule Fmma.Accounts.Token do
  @moduledoc """
  Represents authentication tokens for the FMMA system.
  Used for JWT token management with AshAuthentication.
  """
  
  use Ash.Resource,
    domain: Fmma.Accounts,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource]
  
  postgres do
    table "tokens"
    repo Fmma.Repo
  end
  
  graphql do
    type :token
    queries do
      list :tokens, :read
    end
    mutations do
      create :create_token, :create
    end
  end
  
  attributes do
    uuid_primary_key :id
    attribute :token, :string, allow_nil?: false, public?: true
    attribute :purpose, :string, allow_nil?: false, public?: true
    attribute :expires_at, :utc_datetime, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :user, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
  end
  
  actions do
    defaults [:read, :create, :update, :destroy]
  end
end