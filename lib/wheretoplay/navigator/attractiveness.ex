defmodule Wheretoplay.Navigator.Attractiveness do
  @moduledoc """
  Where an opportunity falls on the Attractiveness Map, from its overall
  potential and overall challenge.
  """

  alias Wheretoplay.Navigator.Opportunity
  alias Wheretoplay.Navigator.Rating

  @type quadrant :: :gold_mine | :moon_shot | :quick_win | :questionable

  @doc """
  The quadrant of the map for the two overall ratings, or nil while either is
  missing. High potential with low challenge is a gold mine; with high
  challenge a moon shot. Low potential with low challenge is a quick win; with
  high challenge it is questionable.
  """
  @spec quadrant(atom | nil, atom | nil) :: quadrant | nil
  def quadrant(nil, _challenge), do: nil
  def quadrant(_potential, nil), do: nil

  def quadrant(potential, challenge) do
    case {Rating.high?(potential), Rating.high?(challenge)} do
      {true, false} -> :gold_mine
      {true, true} -> :moon_shot
      {false, false} -> :quick_win
      {false, true} -> :questionable
    end
  end

  @doc "How many of the six factors of worksheet 2 are rated."
  def rated_count(%Opportunity{} = opportunity) do
    Enum.count(Opportunity.factors(:potential) ++ Opportunity.factors(:challenge), fn factor ->
      Map.fetch!(opportunity, factor)
    end)
  end

  @doc """
  A sort key that puts the most attractive first: highest potential, then
  lowest challenge, with anything not yet on the map last.
  """
  def rank(%Opportunity{potential: potential, challenge: challenge})
      when is_nil(potential) or is_nil(challenge),
      do: {1, 0, 0}

  def rank(%Opportunity{potential: potential, challenge: challenge}),
    do: {0, -Rating.score(potential), Rating.score(challenge)}
end
