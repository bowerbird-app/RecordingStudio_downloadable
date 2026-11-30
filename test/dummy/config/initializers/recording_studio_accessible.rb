# frozen_string_literal: true

RecordingStudioAccessible.configure do |config|
  config.access_actor_types = [ "User" ]
  config.access_actor_types += [ "RecordingStudioApi::ApiClient" ]

  config.admin_root_resolver = lambda do |context: nil|
    admin_root = AdminRoot.find_by(name: "Admin")
    next unless admin_root

    RecordingStudio::Recording.kept.find_by(recordable: admin_root, parent_recording_id: nil)
  end

  download_audience = {
    allowed: %i[granted],
    default: :granted,
    granted_roles: %i[view edit admin],
    granted_override: true,
    manage_role: :admin
  }

  config.action_audiences[:"workspaces.download"] = download_audience
  config.action_audiences[:"press_kits.download"] = download_audience
  config.action_audiences[:"pages.download"] = download_audience
end
