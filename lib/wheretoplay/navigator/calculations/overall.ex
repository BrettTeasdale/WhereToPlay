defmodule Wheretoplay.Navigator.Calculations.Overall do
  @moduledoc """
  An opportunity's overall potential or challenge: the rating set by hand, or
  failing that the one nearest the mean of the side's three factors once all
  three are rated.
  """
  use Ash.Resource.Calculation

  alias Wheretoplay.Navigator.Opportunity
  alias Wheretoplay.Navigator.Rating

  @impl true
  def load(_query, opts, _context) do
    side = Keyword.fetch!(opts, :side)
    [Opportunity.overall_attribute(side) | Opportunity.factors(side)]
  end

  @impl true
  def calculate(opportunities, opts, _context) do
    side = Keyword.fetch!(opts, :side)
    overall = Opportunity.overall_attribute(side)
    factors = Opportunity.factors(side)

    Enum.map(opportunities, fn opportunity ->
      Map.fetch!(opportunity, overall) ||
        Rating.mean(Enum.map(factors, &Map.fetch!(opportunity, &1)))
    end)
  end
end
