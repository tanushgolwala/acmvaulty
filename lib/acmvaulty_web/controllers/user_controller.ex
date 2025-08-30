defmodule AcmvaultyWeb.UserController do
  use AcmvaultyWeb, :controller
  alias Acmvaulty.Accounts

  def index(conn, _params) do
    users = Accounts.list_users()
    json(conn, users)
  end
end
