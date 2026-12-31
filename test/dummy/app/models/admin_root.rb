# frozen_string_literal: true

class AdminRoot < ApplicationRecord
  include RecordingStudioAdmin::AllowsAdminSections
  include RecordingStudio::Capabilities::Orderable.to(allows: [ "AdminHomeWidget" ])

  recording_studio_recordable label: "Admin", root: true, shared: false
  RecordingStudio.enable_capability(:accessible, on: self) if defined?(RecordingStudioAccessible)

  recording_studio_admin_sections do
    section :site_downloads
  end
end
