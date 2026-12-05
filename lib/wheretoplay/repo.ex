defmodule Wheretoplay.Repo do
  use AshSqlite.Repo,
    otp_app: :wheretoplay

  # Let Ash wrap write actions in a transaction, so a multi-step action
  # rolls back as a unit. Requires a non-zero `busy_timeout`, which the
  # driver sets by default.
  @impl true
  def write_transactions?, do: true

  # The SQLite that exqlite compiles in, not the one installed on the machine.
  @impl true
  def min_sqlite_version, do: %Version{major: 3, minor: 54, patch: 1}
end
