defmodule Wheretoplay.Fixtures do
  @moduledoc """
  Projects in the states the tests start from.
  """

  alias Wheretoplay.Navigator

  @doc """
  A project with one application and, for each name given, a customer placed
  in the Market Opportunity Set. Returns the project and the opportunities in
  the order of the names.
  """
  def project_with_set(customer_names) do
    project = Navigator.create_project!(%{name: "Drones"})
    application = Navigator.create_application!(%{name: "Inspection", project_id: project.id})

    opportunities =
      for name <- customer_names do
        customer = Navigator.create_customer!(%{name: name, application_id: application.id})
        Navigator.add_to_set!(customer.id)
      end

    {project, opportunities}
  end

  @doc "Rates an opportunity in one of its two assessments, the preliminary one unless told."
  def rate!(opportunity, stage \\ :preliminary, ratings) do
    opportunity.id
    |> Navigator.get_assessment!(stage)
    |> Navigator.rate_assessment!(ratings)
  end
end
