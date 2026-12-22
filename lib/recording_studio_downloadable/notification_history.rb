# frozen_string_literal: true

module RecordingStudioDownloadable
  module NotificationHistory
    module_function

    def url(recording, recipient)
      return unless defined?(RecordingStudioAdmin)

      key = screen_key
      return if key.blank?

      history_context(recipient).scoped_screen_path(key, recording_id: recording.id)
    end

    def screen_key
      return unless defined?(RecordingStudioDownloadable::Admin)

      keys = RecordingStudioDownloadable::Admin
      return keys::SCREEN_KEY if registered?(keys::SCREEN_KEY)
      return keys::ROLLUP_SCREEN_KEY if registered?(keys::ROLLUP_SCREEN_KEY)

      nil
    end

    def registered?(key)
      defined?(RecordingStudioAdmin) && RecordingStudioAdmin.screen_for(key)
    end

    def history_context(recipient)
      RecordingStudioAdmin::Context.new(
        current_actor: recipient,
        surface: admin_surface
      )
    end

    def admin_surface
      key = RecordingStudioDownloadable.configuration.notification_admin_surface
      return RecordingStudioAdmin.configuration.default_surface if key.blank?

      RecordingStudioAdmin.configuration.surface_for(key)
    end
  end
end
