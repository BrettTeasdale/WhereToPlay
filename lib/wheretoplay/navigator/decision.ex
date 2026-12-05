defmodule Wheretoplay.Navigator.Decision do
  @moduledoc """
  What worksheet 3 has you do with an opportunity other than the primary one.
  """
  use Ash.Type.Enum,
    values: [
      pursue_now: [label: "Pursue now"],
      keep_open: [label: "Keep open"],
      storage: [label: "Place in storage"]
    ]
end
