defmodule Wheretoplay.Navigator.Stage do
  @moduledoc """
  The two times a market opportunity is taken through worksheet 2: first from
  desk research and informed assumptions, then again after customer research.
  """
  use Ash.Type.Enum,
    values: [
      preliminary: [label: "Preliminary"],
      researched: [label: "After customer research"]
    ]
end
