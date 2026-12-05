defmodule Wheretoplay.Navigator.Rating do
  @moduledoc """
  The four-step scale worksheet 2 uses for every factor and for the overall
  potential and challenge of a market opportunity.
  """
  use Ash.Type.Enum,
    values: [
      low: [label: "Low"],
      mid: [label: "Mid"],
      high: [label: "High"],
      super_high: [label: "Super high"]
    ]

  @scores %{low: 1, mid: 2, high: 3, super_high: 4}

  @doc "The rating's place on the scale, 1 for low up to 4 for super high."
  def score(rating), do: Map.fetch!(@scores, rating)

  @doc """
  The rating nearest the mean of the given ratings, or nil unless every one
  of them is set. This is the overall rating an opportunity gets while nobody
  has set one by hand.
  """
  def mean(ratings) do
    if ratings != [] and Enum.all?(ratings) do
      rounded = round(Enum.sum_by(ratings, &score/1) / length(ratings))
      Enum.find(values(), &(score(&1) == rounded))
    end
  end

  @doc "Whether the rating falls in the upper half of the scale."
  def high?(rating), do: rating in [:high, :super_high]
end
