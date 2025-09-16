defmodule Fmma.Inspections.InspectionPhoto do
  @moduledoc """
  Represents photos taken during inspections for defect evidence.
  
  From SOP: "Attach Photographic Evidence - Capture and upload real-time photo(s) 
  showing the issue clearly. Use annotation tool if needed to highlight specific areas."
  """
  
  use Ash.Resource,
    domain: Fmma.Inspections,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshArchival.Resource, AshPaperTrail.Resource]
  
  postgres do
    table "inspection_photos"
    repo Fmma.Repo
  end
  
  paper_trail do
    change_tracking_mode :changes_only
    store_action_name? true
    ignore_attributes [:inserted_at, :updated_at]
  end
  
  graphql do
    type :inspection_photo
    queries do
      list :inspection_photos, :read
      get :inspection_photo, :read
    end
    mutations do
      create :create_inspection_photo, :create
      update :update_inspection_photo, :update
      destroy :delete_inspection_photo, :destroy
    end
  end
  
  attributes do
    uuid_primary_key :id
    
    # File information
    attribute :filename, :string, allow_nil?: false, public?: true
    attribute :original_filename, :string, public?: true
    attribute :file_url, :string, allow_nil?: false, public?: true  # S3 or storage URL
    attribute :thumbnail_url, :string, public?: true  # Smaller version for lists
    attribute :file_size_bytes, :integer, public?: true
    attribute :mime_type, :string, public?: true  # "image/jpeg", "image/png"
    
    # Photo metadata
    attribute :photo_type, :string, allow_nil?: false, public?: true  # "defect", "before", "after", "general"
    attribute :caption, :string, public?: true
    attribute :photographer_notes, :string, public?: true
    
    # Location and context
    attribute :photo_latitude, :decimal, public?: true
    attribute :photo_longitude, :decimal, public?: true
    attribute :taken_at, :utc_datetime, allow_nil?: false, public?: true
    
    # Annotations (from SOP: "annotation tool to highlight specific areas")
    attribute :has_annotations, :boolean, default: false, public?: true
    attribute :annotation_data, :map, public?: true  # JSON data for annotations
    
    # Quality and verification
    attribute :image_quality_score, :integer, public?: true  # 1-10 scale
    attribute :is_blurry, :boolean, default: false, public?: true
    attribute :is_well_lit, :boolean, default: true, public?: true
    attribute :shows_defect_clearly, :boolean, default: true, public?: true
    
    # Processing status
    attribute :upload_status, :string, default: "pending", public?: true  # "pending", "uploading", "completed", "failed"
    attribute :processed_at, :utc_datetime, public?: true
    
    create_timestamp :inserted_at
    update_timestamp :updated_at
  end
  
  relationships do
    belongs_to :inspection, Fmma.Inspections.Inspection do
      public? true
      allow_nil? true
    end
    
    belongs_to :defect_report, Fmma.Inspections.DefectReport do
      public? true
      allow_nil? true
    end
    
    belongs_to :asset, Fmma.Facilities.Asset do
      public? true
      allow_nil? true
    end
    
    belongs_to :room, Fmma.Facilities.Room do
      public? true
      allow_nil? false
    end
    
    belongs_to :taken_by, Fmma.Accounts.User do
      public? true
      allow_nil? false
    end
  end
  
  actions do
    defaults [:read, :update, :destroy]
    
    create :create do
      accept [:filename, :original_filename, :file_url, :thumbnail_url, :file_size_bytes,
              :mime_type, :photo_type, :caption, :photographer_notes, :photo_latitude,
              :photo_longitude, :has_annotations, :annotation_data, :image_quality_score,
              :is_blurry, :is_well_lit, :shows_defect_clearly, :inspection_id,
              :defect_report_id, :asset_id, :room_id, :taken_by_id]
      
      change set_attribute(:taken_at, &DateTime.utc_now/0)
      change set_attribute(:upload_status, "completed")
      primary? true
    end
    
    read :by_inspection do
      argument :inspection_id, :uuid, allow_nil?: false
      filter expr(inspection_id == ^arg(:inspection_id))
    end
    
    read :by_defect_report do
      argument :defect_report_id, :uuid, allow_nil?: false
      filter expr(defect_report_id == ^arg(:defect_report_id))
    end
    
    read :by_photo_type do
      argument :photo_type, :string, allow_nil?: false
      filter expr(photo_type == ^arg(:photo_type))
    end
    
    read :by_room do
      argument :room_id, :uuid, allow_nil?: false
      filter expr(room_id == ^arg(:room_id))
    end
    
    read :defect_photos do
      filter expr(photo_type == "defect")
    end
    
    read :poor_quality_photos do
      filter expr(is_blurry == true or is_well_lit == false or shows_defect_clearly == false)
    end
    
    read :pending_upload do
      filter expr(upload_status in ["pending", "uploading"])
    end
    
    update :mark_processed do
      change set_attribute(:upload_status, "completed")
      change set_attribute(:processed_at, &DateTime.utc_now/0)
    end
    
    update :mark_upload_failed do
      change set_attribute(:upload_status, "failed")
    end
    
    update :add_annotations do
      argument :annotation_data, :map, allow_nil?: false
      require_atomic? false  # Business logic requires annotation processing
      
      change set_attribute(:has_annotations, true)
      change fn changeset, _context ->
        annotations = Ash.Changeset.get_argument(changeset, :annotation_data)
        if annotations do
          Ash.Changeset.change_attribute(changeset, :annotation_data, annotations)
        else
          changeset
        end
      end
    end
  end
  
  
  aggregates do
    count :defect_photos_count, :defect_report, filter: expr(photo_type == "defect")
  end
  
  validations do
    validate one_of(:photo_type, ["defect", "before", "after", "general", "overview"])
    validate one_of(:upload_status, ["pending", "uploading", "completed", "failed"])
    validate one_of(:mime_type, ["image/jpeg", "image/png", "image/webp"])
    validate numericality(:photo_latitude, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    validate numericality(:photo_longitude, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    validate numericality(:file_size_bytes, greater_than: 0)
    validate numericality(:image_quality_score, greater_than_or_equal_to: 1, less_than_or_equal_to: 10)
  end
end