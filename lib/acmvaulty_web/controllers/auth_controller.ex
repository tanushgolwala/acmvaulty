defmodule AcmvaultyWeb.AuthController do
  use AcmvaultyWeb, :controller
  alias Acmvaulty.Accounts
  alias Acmvaulty.Auth.Guardian

  # Body: { "username":"alice", "password":"secret" }
  def login(conn, %{"username" => u, "password" => p}) do
    with {:ok, user} <- Accounts.authenticate(u, p),
         {:ok, access, _} <- Guardian.encode_and_sign(user, %{}, token_type: "access", ttl: {30, :minute})
    do
      json(conn, %{access_token: access})
    else
      _ -> conn |> put_status(401) |> json(%{error: "invalid_credentials"})
    end
  end
end
