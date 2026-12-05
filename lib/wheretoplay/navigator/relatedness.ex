defmodule Wheretoplay.Navigator.Relatedness do
  @moduledoc """
  How much an opportunity shares with the primary market opportunity, on the
  three-step scale of worksheet 3.
  """
  use Ash.Type.Enum,
    values: [
      low: [label: "Low"],
      medium: [label: "Medium"],
      high: [label: "High"]
    ]
end
