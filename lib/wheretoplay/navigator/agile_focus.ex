defmodule Wheretoplay.Navigator.AgileFocus do
  @moduledoc """
  Reads a project's Agile Focus Strategy off its opportunities: what sits
  where on the dartboard and whether the strategy keeps its options open.
  """

  alias Wheretoplay.Navigator.Opportunity

  @doc """
  Whether the opportunity is kept within reach: pursued now or kept open,
  as opposed to placed in storage or not decided.
  """
  def open?(%Opportunity{decision: decision}), do: decision in [:pursue_now, :keep_open]

  @doc "Whether at least one backup option is pursued now or kept open."
  def backup_open?(opportunities), do: Enum.any?(opportunities, &(&1.backup and open?(&1)))

  @doc "Whether at least one growth option is pursued now or kept open."
  def growth_open?(opportunities), do: Enum.any?(opportunities, &(&1.growth and open?(&1)))

  @doc """
  Whether anything on worksheet 3 has been filled in for an opportunity that
  is not the primary one.
  """
  def assessed?(%Opportunity{} = opportunity) do
    opportunity.backup or opportunity.growth or
      Enum.any?(
        [:product_relatedness, :market_relatedness, :decision],
        &Map.fetch!(opportunity, &1)
      )
  end
end
