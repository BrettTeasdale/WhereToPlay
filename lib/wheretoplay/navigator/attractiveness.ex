defmodule Wheretoplay.Navigator.Attractiveness do
  @moduledoc """
  Where an opportunity falls on the Attractiveness Map, from the overall
  potential and overall challenge of one of its assessments.
  """

  alias Wheretoplay.Navigator.Assessment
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

  @doc "The quadrant an assessment places its opportunity in, or nil."
  def quadrant(%Assessment{potential: potential, challenge: challenge}),
    do: quadrant(potential, challenge)

  @doc """
  The cell of the map an assessment places its opportunity in, as
  `{potential, challenge}`, or nil while it is not on the map.
  """
  def cell(%Assessment{potential: potential, challenge: challenge})
      when is_nil(potential) or is_nil(challenge),
      do: nil

  def cell(%Assessment{potential: potential, challenge: challenge}), do: {potential, challenge}

  @doc "How many of the six factors of worksheet 2 an assessment rates."
  def rated_count(%Assessment{} = assessment),
    do: Enum.count(Assessment.factors(), &Map.fetch!(assessment, &1))

  @doc "Whether an assessment holds any rating at all, a factor's or one set by hand."
  def rated?(%Assessment{} = assessment),
    do: Enum.any?(Assessment.ratings(), &Map.fetch!(assessment, &1))

  @doc """
  The assessment an opportunity stands on: the one made after customer
  research once it places the opportunity on the map, and the preliminary one
  until then.
  """
  def current(%{preliminary: preliminary, researched: researched}),
    do: if(cell(researched), do: researched, else: preliminary)

  @doc """
  A sort key that puts the most attractive first: highest potential, then
  lowest challenge, with anything not yet on the map last.
  """
  def rank(%Assessment{} = assessment) do
    case cell(assessment) do
      nil -> {1, 0, 0}
      {potential, challenge} -> {0, -Rating.score(potential), Rating.score(challenge)}
    end
  end
end
