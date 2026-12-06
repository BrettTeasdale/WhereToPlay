defmodule Wheretoplay.Repo.Migrations.AddAssessments do
  @moduledoc """
  Worksheet 2 moves off the opportunity into two assessments apiece: the
  preliminary one, which takes the ratings and notes the opportunity held, and
  an empty one for after customer research.

  Generated with `mix ash_sqlite.generate_migrations`, then given the step
  that carries the ratings over and a `down` that runs.
  """

  use Ecto.Migration

  @ratings ~w(
    compelling_reason market_volume economic_viability
    implementation_obstacles time_to_revenue external_risks
    compelling_reason_notes market_volume_notes economic_viability_notes
    implementation_obstacles_notes time_to_revenue_notes external_risks_notes
    overall_potential overall_challenge
  )a

  def up do
    create table(:assessments, primary_key: false) do
      add :opportunity_id,
          references(:opportunities,
            column: :id,
            name: "assessments_opportunity_id_fkey",
            type: :uuid,
            on_delete: :delete_all
          ),
          null: false

      add :updated_at, :utc_datetime_usec, null: false
      add :inserted_at, :utc_datetime_usec, null: false
      add :overall_challenge, :text
      add :overall_potential, :text
      add :external_risks_notes, :text
      add :time_to_revenue_notes, :text
      add :implementation_obstacles_notes, :text
      add :economic_viability_notes, :text
      add :market_volume_notes, :text
      add :compelling_reason_notes, :text
      add :external_risks, :text
      add :time_to_revenue, :text
      add :implementation_obstacles, :text
      add :economic_viability, :text
      add :market_volume, :text
      add :compelling_reason, :text
      add :stage, :text, null: false
      add :id, :uuid, null: false, primary_key: true
    end

    create unique_index(:assessments, [:opportunity_id, :stage],
             name: "assessments_one_per_stage_index"
           )

    execute(&start_assessments/0)

    alter table(:opportunities) do
      for column <- @ratings do
        remove column
      end
    end
  end

  # Whatever was rated after customer research is lost: the opportunity has
  # room for one set of ratings only, and gets the preliminary one back.
  def down do
    alter table(:opportunities) do
      for column <- @ratings do
        add column, :text
      end
    end

    columns = Enum.join(@ratings, ", ")

    execute("""
    UPDATE opportunities SET (#{columns}) = (
      SELECT #{columns} FROM assessments
      WHERE assessments.opportunity_id = opportunities.id AND assessments.stage = 'preliminary'
    )
    """)

    drop table(:assessments)
  end

  defp start_assessments do
    columns = Enum.join(@ratings, ", ")
    blanks = Enum.map(@ratings, fn _ -> nil end)

    insert =
      "INSERT INTO assessments (id, opportunity_id, stage, inserted_at, updated_at, #{columns}) " <>
        "VALUES (#{Enum.map_join(1..(5 + length(@ratings)), ", ", &"?#{&1}")})"

    %{rows: rows} =
      repo().query!("SELECT id, inserted_at, updated_at, #{columns} FROM opportunities")

    for [opportunity_id, inserted_at, updated_at | ratings] <- rows,
        {stage, ratings} <- [{"preliminary", ratings}, {"researched", blanks}] do
      repo().query!(
        insert,
        [Ash.UUIDv7.generate(), opportunity_id, stage, inserted_at, updated_at | ratings]
      )
    end
  end
end
