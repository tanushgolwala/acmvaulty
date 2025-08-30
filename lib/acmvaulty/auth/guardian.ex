defmodule Acmvaulty.Auth.Guardian do
  use Guardian, otp_app: :acmvaulty
  alias Acmvaulty.{Repo}
  alias Acmvaulty.Accounts.User

  @impl true
  def subject_for_token(%User{id: id}, _claims), do: {:ok, id}
  def subject_for_token(_, _), do: {:error, :invalid_subject}

  @impl true
  def resource_from_claims(%{"sub" => id}) do
    case Repo.get(User, id) do
      nil -> {:error, :not_found}
      user -> {:ok, user}
    end
  end
end
