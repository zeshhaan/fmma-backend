defmodule Fmma.Inspections.Inspection do
  @moduledoc """
  Represents an individual inspection session at a school.
  
  From SOP: Step-by-step inspection process from QR check-in to submission.
  Includes GPS validation, walkthrough progress, and final submission.
  """
  
  use Ash.Resource,
    domain: Fmma.Inspections,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "inspections"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  graphql do
    type :inspection
    queries do
      list :inspections, :read
      get :inspection, :read
    end
    mutations do
      create :create_inspection, :create
      update :update_inspection, :update
    end
  end
  
  attributes do
    uuid_primary_key :id
    
    # QR Code check-in data
    attribute :qr_code_scanned, :string, allow_nil?: false, public?: true
    attribute :check_in_latitude, :decimal, allow_nil?: false, public?: true
    attribute :check_in_longitude, :decimal, allow_nil?: false, public?: true
    attribute :gps_accuracy_meters, :decimal, public?: true
    attribute :check_in_timestamp, :utc_datetime, allow_nil?: false, public?: true
    
    # Inspection progress
    attribute :status, :string, default: "started", public?: true  # "started", "in_progress", "completed", "submitted"
    attribute :inspection_type, :string, allow_nil?: false, public?: true  # "hse", "mep", "civil", "multi"
    attribute :started_at, :utc_datetime, allow_nil?: false, public?: true
    attribute :completed_at, :utc_datetime, public?: true
    attribute :submitted_at, :utc_datetime, public?: true
    
    # Progress tracking
    attribute :total_rooms_to_inspect, :integer, public?: true
    attribute :rooms_inspected, :integer, default: 0, public?: true
    attribute :total_assets_to_inspect, :integer, public?: true
    attribute :assets_inspected, :integer, default: 0, public?: true
    attribute :defects_found, :integer, default: 0, public?: true
    
    # Inspector notes and compliance
    attribute :inspector_notes, :string, public?: true
    attribute :weather_conditions, :string, public?: true
    attribute :school_contact_person, :string, public?: true
    attribute :access_issues_encountered, :string, public?: true
    
    # Digital signature and submission
    attribute :inspector_digital_signature, :string, public?: true  # Base64 signature
    attribute :school_admin_signature, :string, public?: true  # Base64 signature
    attribute :submission_complete, :boolean, default: false, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :task_assignment, Fmma.Inspections.TaskAssignment do
      public? true
      allow_nil? false
    end
    
    belongs_to :inspector, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
    
    belongs_to :school, Fmma.Facilities.School do
      public? true
      allow_nil? false
    end
    
    has_many :defect_reports, Fmma.Inspections.DefectReport do
      public? true
    end
    
    has_many :photos, Fmma.Inspections.InspectionPhoto do
      public? true
    end
  end
  
  actions do
    defaults [:destroy]

    read :read do
      primary? true
      pagination do
        required? true
        offset? true
        keyset? true
        countable true
        default_limit 25
        max_page_size 100
      end
    end
    
    create :create do
      accept [:qr_code_scanned, :check_in_latitude, :check_in_longitude, :gps_accuracy_meters,
              :inspection_type, :task_assignment_id, :inspector_id, :school_id,
              :inspector_notes, :weather_conditions, :school_contact_person]

      change set_attribute(:check_in_timestamp, &DateTime.utc_now/0)
      change set_attribute(:started_at, &DateTime.utc_now/0)
      primary? true
    end

    # Relaxed update action for web admin interface
    update :update do
      accept [:status, :inspection_type, :inspector_notes, :weather_conditions,
              :school_contact_person, :access_issues_encountered, :rooms_inspected,
              :assets_inspected, :defects_found, :total_rooms_to_inspect,
              :total_assets_to_inspect, :inspector_digital_signature,
              :school_admin_signature, :submission_complete]
      primary? true
    end

    # Get single inspection by ID
    read :by_id do
      argument :id, :uuid, allow_nil?: false
      filter expr(id == ^arg(:id))
      get? true
    end
    
    read :by_inspector do
      argument :inspector_id, :uuid, allow_nil?: false
      filter expr(inspector_id == ^arg(:inspector_id))
    end
    
    read :by_school do
      argument :school_id, :uuid, allow_nil?: false
      filter expr(school_id == ^arg(:school_id))
    end
    
    read :by_date_range do
      argument :start_date, :date, allow_nil?: false
      argument :end_date, :date, allow_nil?: false
      filter expr(fragment("DATE(?)", started_at) >= ^arg(:start_date) and 
                  fragment("DATE(?)", started_at) <= ^arg(:end_date))
    end
    
    read :today_inspections do
      filter expr(fragment("DATE(?)", started_at) == ^Date.utc_today())
    end
    
    read :by_status do
      argument :status, :string, allow_nil?: false
      filter expr(status == ^arg(:status))
    end
    
    read :incomplete_inspections do
      filter expr(status in ["started", "in_progress"])
    end
    
    update :start_walkthrough do
      require_atomic? false  # Real-time broadcasting requires custom logic
      
      change set_attribute(:status, "in_progress")
      change fn changeset, _context ->
        # Broadcast inspection progress to supervisors
        inspection_id = Ash.Changeset.get_attribute(changeset, :id)
        inspector_id = Ash.Changeset.get_attribute(changeset, :inspector_id)
        
        if inspection_id && inspector_id do
          Fmma.Events.broadcast_inspection_progress(inspection_id, %{
            status: "in_progress",
            inspector_id: inspector_id,
            timestamp: DateTime.utc_now()
          })
        end
        
        changeset
      end
    end
    
    update :complete_inspection do
      argument :inspector_signature, :string, allow_nil?: false
      require_atomic? false  # Business logic requires multi-step processing
      
      change set_attribute(:status, "completed")
      change set_attribute(:completed_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        signature = Ash.Changeset.get_argument(changeset, :inspector_signature)
        if signature do
          Ash.Changeset.change_attribute(changeset, :inspector_digital_signature, signature)
        else
          changeset
        end
      end
    end
    
    update :submit_inspection do
      argument :school_admin_signature, :string, allow_nil?: false
      require_atomic? false  # Business logic requires signature processing
      
      change set_attribute(:submission_complete, true)
      change set_attribute(:submitted_at, &DateTime.utc_now/0)
      change fn changeset, _context ->
        signature = Ash.Changeset.get_argument(changeset, :school_admin_signature)
        if signature do
          Ash.Changeset.change_attribute(changeset, :school_admin_signature, signature)
        else
          changeset
        end
      end
    end
    
    update :update_progress do
      argument :rooms_inspected, :integer
      argument :assets_inspected, :integer
      argument :defects_found, :integer
      require_atomic? false  # Business logic requires conditional updates
      
      change fn changeset, _context ->
        rooms = Ash.Changeset.get_argument(changeset, :rooms_inspected)
        assets = Ash.Changeset.get_argument(changeset, :assets_inspected)
        defects = Ash.Changeset.get_argument(changeset, :defects_found)
        
        changeset
        |> (fn cs -> if rooms, do: Ash.Changeset.change_attribute(cs, :rooms_inspected, rooms), else: cs end).()
        |> (fn cs -> if assets, do: Ash.Changeset.change_attribute(cs, :assets_inspected, assets), else: cs end).()
        |> (fn cs -> if defects, do: Ash.Changeset.change_attribute(cs, :defects_found, defects), else: cs end).()
      end
    end
    
    # Custom GPS validation action for mobile check-ins
    action :validate_agent_location do
      argument :agent_latitude, :decimal, allow_nil?: false
      argument :agent_longitude, :decimal, allow_nil?: false
      argument :school_id, :uuid, allow_nil?: false
      
      returns :map
      
      run fn input, _context ->
        school_id = input.arguments.school_id
        agent_lat = input.arguments.agent_latitude
        agent_lng = input.arguments.agent_longitude

        IO.puts("🔍 GPS VALIDATION DEBUG:")
        IO.puts("📱 Agent Location: #{agent_lat}, #{agent_lng}")
        IO.puts("🏫 School ID: #{school_id}")

        # Get school coordinates
        case Ash.get(Fmma.Facilities.School, school_id) do
          {:ok, school} when not is_nil(school) ->
            IO.puts("🏫 School found: #{school.name}")
            IO.puts("🏫 School Location: #{school.latitude}, #{school.longitude}")
            IO.puts("📏 GPS Radius: #{school.gps_radius_meters || 100}m")

            result = Fmma.Services.QrCodeService.validate_agent_location(
              agent_lat, agent_lng,
              school.latitude, school.longitude,
              school.gps_radius_meters || 100
            )

            IO.puts("📊 Validation result: #{inspect(result)}")

            case result do
              {:ok, validation_data} ->
                final_result = validation_data
                |> Map.put(:school_name, school.name)
                IO.puts("✅ Final validation result: #{inspect(final_result)}")
                {:ok, final_result}
              {:error, error_data} ->
                final_result = error_data
                |> Map.put(:school_name, school.name)
                IO.puts("❌ Final error result: #{inspect(final_result)}")
                {:ok, final_result}
            end

          {:ok, nil} ->
            IO.puts("❌ School not found in database")
            {:ok, %{within_range: false, error: "School not found"}}

          {:error, error} ->
            IO.puts("❌ Database error: #{inspect(error)}")
            {:ok, %{within_range: false, error: "Failed to validate location"}}
        end
      end
    end
  end
  
  
  calculations do
    calculate :completion_percentage, :integer do
      calculation fn records, _context ->
        Enum.map(records, fn record ->
          total_assets = record.total_assets_to_inspect || 1
          inspected = record.assets_inspected || 0
          round((inspected / total_assets) * 100)
        end)
      end
    end
    
    calculate :duration_minutes, :integer do
      calculation fn records, _context ->
        Enum.map(records, fn record ->
          if record.started_at && record.completed_at do
            DateTime.diff(record.completed_at, record.started_at, :second) |> div(60)
          else
            nil
          end
        end)
      end
    end
  end
  
  validations do
    validate one_of(:inspection_type, ["hse", "mep", "civil", "multi"])
    validate one_of(:status, ["started", "in_progress", "completed", "submitted"])
    validate numericality(:check_in_latitude, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:check_in_longitude, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate numericality(:gps_accuracy_meters, greater_than: 0)
  end
end