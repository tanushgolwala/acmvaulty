defmodule Acmvaulty.Repo do
  use Ecto.Repo,
    otp_app: :acmvaulty,
    adapter: Ecto.Adapters.Postgres
end
