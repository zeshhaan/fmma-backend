defmodule Fmma.Repo do
  use Ecto.Repo,
    otp_app: :fmma,
    adapter: Ecto.Adapters.Postgres
end
