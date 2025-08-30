# Mix task: mix run priv/repo/seeds.exs
alias Acmvaulty.Accounts

# Idempotent seeding helper
defmodule Seed do
  import Ecto.Query
  alias Acmvaulty.{Repo}
  alias Acmvaulty.Accounts.User
  def upsert_user(username, password) do
    case Repo.one(from u in User, where: fragment("lower(?)", u.username) == ^String.downcase(username)) do
      nil -> Accounts.create_user!(username, password)
      _ -> :ok
    end
  end
end

Seed.upsert_user("alice", "alicepass123")
Seed.upsert_user("bob",   "bobpass123")
Seed.upsert_user("carol", "carolpass123")
IO.puts("Seeded users: alice, bob, carol")
