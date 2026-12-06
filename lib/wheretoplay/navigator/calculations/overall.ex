defmodule Wheretoplay.Navigator.Calculations.Overall do
  @moduledoc """
  An assessment's overall potential or challenge: the rating set by hand, or
  failing that the one nearest the mean of the side's three factors once all
  three are rated.
  """
  use Ash.Resource.Calculation

  alias Wheretoplay.Navigator.Assessment
  alias Wheretoplay.Navigator.Rating

  @impl true
  def load(_query, opts, _context) do
    side = Keyword.fetch!(opts, :side)
    [Assessment.overall_attribute(side) | Assessment.factors(side)]
  end

  @impl true
  def calculate(assessments, opts, _context) do
    side = Keyword.fetch!(opts, :side)
    overall = Assessment.overall_attribute(side)
    factors = Assessment.factors(side)

    Enum.map(assessments, fn assessment ->
      Map.fetch!(assessment, overall) ||
        Rating.mean(Enum.map(factors, &Map.fetch!(assessment, &1)))
    end)
  end
end
