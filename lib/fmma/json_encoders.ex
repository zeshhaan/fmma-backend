defmodule Fmma.JsonEncoders do
  @moduledoc """
  Custom JSON encoders for types that don't implement Jason.Encoder by default.
  Required for AshPaperTrail to properly serialize changes containing Decimal fields.
  """

  # Implement Jason.Encoder for Decimal to support paper trail serialization
  defimpl Jason.Encoder, for: Decimal do
    def encode(decimal, opts) do
      # Convert Decimal to string for JSON serialization
      Jason.Encode.string(Decimal.to_string(decimal), opts)
    end
  end
end