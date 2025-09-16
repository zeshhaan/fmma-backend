defmodule Fmma.Services.QrCodeService do
  @moduledoc """
  QR Code generation service for FMMA school gate check-ins.
  
  Generates unique QR codes that contain:
  - School ID for backend validation
  - School code for human readability  
  - Timestamp for security
  - Format: FMMA_SCHOOL:school_id:school_code:timestamp
  """
  
  @doc """
  Generate a unique QR code for a school gate.
  Returns the QR code string that should be printed and placed at the school entrance.
  """
  def generate_school_qr_code(school_id, school_code) when is_binary(school_id) and is_binary(school_code) do
    timestamp = DateTime.utc_now() |> DateTime.to_unix()
    qr_data = "FMMA_SCHOOL:#{school_id}:#{school_code}:#{timestamp}"
    
    # Generate a shorter, printable QR code string
    hash = :crypto.hash(:sha256, qr_data)
    |> Base.encode32(case: :lower, padding: false)
    |> String.slice(0, 12)
    
    "SCH_#{school_code}_#{hash}"
  end
  
  @doc """
  Generate QR code image data as base64 for printing.
  """
  def generate_qr_code_image(qr_code_string) do
    case EQRCode.encode(qr_code_string) do
      {:ok, qr_code} ->
        # Generate SVG for high-quality printing
        svg_data = qr_code
        |> EQRCode.svg(width: 300)
        
        {:ok, svg_data}
        
      {:error, reason} ->
        {:error, "Failed to generate QR code: #{reason}"}
    end
  end
  
  @doc """
  Parse and validate a scanned QR code from the mobile app.
  Returns school information if valid, error if invalid.
  This will be called from the RPC endpoint.
  """
  def parse_scanned_qr_code(scanned_code) do
    case String.split(scanned_code, "_") do
      ["SCH", school_code | _] ->
        # Look up school using existing Ash action
        case Ash.read(Fmma.Facilities.School, action: :by_qr_code, qr_code: scanned_code) do
          {:ok, [school]} ->
            {:ok, %{
              school_id: school.id,
              school_code: school.code,
              school_name: school.name,
              latitude: school.latitude,
              longitude: school.longitude,
              gps_radius_meters: school.gps_radius_meters
            }}
          {:ok, []} ->
            {:error, "Invalid QR code - school not found"}
          {:error, _} ->
            {:error, "Failed to validate QR code"}
        end
        
      _ ->
        {:error, "Invalid QR code format - must start with SCH_"}
    end
  end
  
  @doc """
  Validate agent's GPS location against school coordinates.
  """
  def validate_agent_location(agent_lat, agent_lng, school_lat, school_lng, radius_meters \\ 100) do
    distance_meters = calculate_distance(agent_lat, agent_lng, school_lat, school_lng)
    
    if distance_meters <= radius_meters do
      {:ok, %{distance_meters: distance_meters, within_range: true}}
    else
      {:error, %{
        distance_meters: distance_meters, 
        within_range: false,
        required_range: radius_meters,
        message: "Agent must be within #{radius_meters}m of school (currently #{Float.round(distance_meters, 1)}m away)"
      }}
    end
  end
  
  # Calculate distance between two GPS coordinates using Haversine formula
  defp calculate_distance(lat1, lng1, lat2, lng2) do
    # Convert to Decimal if needed
    lat1 = to_float(lat1)
    lng1 = to_float(lng1)
    lat2 = to_float(lat2)
    lng2 = to_float(lng2)
    
    # Haversine formula
    earth_radius_km = 6371
    
    dlat = (lat2 - lat1) * :math.pi() / 180
    dlng = (lng2 - lng1) * :math.pi() / 180
    
    a = :math.sin(dlat / 2) * :math.sin(dlat / 2) +
        :math.cos(lat1 * :math.pi() / 180) * :math.cos(lat2 * :math.pi() / 180) *
        :math.sin(dlng / 2) * :math.sin(dlng / 2)
    
    c = 2 * :math.atan2(:math.sqrt(a), :math.sqrt(1 - a))
    
    # Distance in meters
    earth_radius_km * c * 1000
  end
  
  defp to_float(%Decimal{} = decimal), do: Decimal.to_float(decimal)
  defp to_float(value) when is_number(value), do: value
  defp to_float(nil), do: 0.0
end