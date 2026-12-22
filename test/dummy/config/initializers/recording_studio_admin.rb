# frozen_string_literal: true

RecordingStudioAdmin.configure do |config|
  config.default_mount_path = "/admin"
  config.authentication_method = :authenticate_user!
  config.current_actor_method = :current_user

  config.access_recording_resolver = lambda do |context|
    if RecordingStudioDownloadable::Admin.site_request?(context)
      RecordingStudioAccessible.admin_root(context: context)
    elsif RecordingStudioDownloadable::Admin.recording_id?(context)
      RecordingStudioDownloadable::Admin.recording_for(context)
    elsif context.controller.respond_to?(:current_root_recording, true)
      context.controller.send(:current_root_recording)
    end
  end

  # Root Switchable's current root is a workspace. Site screens are gated by
  # the admin root, so the current root has to be that same recording or
  # Admin refuses the page. Call Root Switchable directly: Admin's
  # current_root_recording method is this resolver, so calling it loops.
  # A page-only editor can open no workspace, so Root Switchable falls back
  # to the first listed root. That root is not this person's current
  # workspace. Leave Admin's current root unset unless they can view it.
  config.current_root_recording_resolver = lambda do |context|
    if RecordingStudioDownloadable::Admin.site_request?(context)
      RecordingStudioAccessible.admin_root(context: context)
    elsif defined?(RecordingStudio::RootSwitchable)
      root = RecordingStudio::RootSwitchable.current_root_recording
      actor = context.current_actor
      root if root && actor && RecordingStudioAccessible.authorized?(actor: actor, recording: root, role: :view)
    end
  end
end

Rails.application.config.to_prepare do
  if defined?(RecordingStudioAdmin::ApplicationController) && defined?(ApplicationHelper)
    RecordingStudioAdmin::ApplicationController.helper(ApplicationHelper)
  end
end
