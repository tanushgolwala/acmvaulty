defmodule Acmvaulty.Accounts do
  import Ecto.Query
  alias Acmvaulty.{Repo}
  alias Acmvaulty.Accounts.User

  def authenticate(username, password) do
    user = Repo.one(from u in User, where: fragment("lower(?)", u.username) == ^String.downcase(username))
    cond do
      user && Argon2.verify_pass(password, user.password_hash) -> {:ok, user}
      user -> {:error, :invalid_password}
      true -> Argon2.no_user_verify() && {:error, :user_not_found}
    end
  end

  def list_users do
    Repo.all(from u in User, order_by: [asc: u.username], select: %{id: u.id, username: u.username})
  end

  # Admin/seed helper only:
  def create_user!(username, password) do
    %User{}
    |> Ecto.Changeset.change(%{username: username, password: password})
    |> User.put_password_hash()
    |> Repo.insert!()
  end
end
