# frozen_string_literal: true

module RecordingStudioDownloadable
  module NotificationRecipients
    module_function

    def for_download(download_log, recording)
      configured = RecordingStudioDownloadable.configuration.notification_recipients
      recipients = if configured.respond_to?(:call)
                     Array(configured.call(download_log: download_log, recording: recording))
                   else
                     default_recipients(recording)
                   end
      recipients.compact.uniq { |recipient| recipient_key(recipient) }
                .reject { |recipient| same_actor?(recipient, download_log.actor) }
    end

    def default_recipients(recording)
      return [] unless defined?(RecordingStudioAccessible)
      return [] unless RecordingStudioAccessible.respond_to?(:actors_with_access)

      RecordingStudioAccessible.actors_with_access(recording: recording, minimum_role: :view)
                               .filter_map(&:actor)
                               .select { |actor| view_logs?(actor, recording) }
    end

    def view_logs?(actor, recording)
      RecordingStudioAccessible.authorized_action?(
        actor: actor,
        action: Authorization::VIEW_LOGS_ACTION,
        recording: recording
      )
    rescue StandardError
      false
    end

    def same_actor?(recipient, actor)
      return false if recipient.nil? || actor.nil?

      recipient_key(recipient) == recipient_key(actor)
    end

    def recipient_key(actor)
      [actor.class.base_class.name, actor.id]
    end
  end
end
