# frozen_string_literal: true

module RecordingStudioDownloadable
  module Notifications
    TYPE = :downloadable_downloaded
    IDEMPOTENCY_PREFIX = "downloadable/download_log"
    TYPE_OPTIONS = {
      label_key: "recording_studio.downloadable.notifications.downloaded.label",
      description_key: "recording_studio.downloadable.notifications.downloaded.description",
      title_key: "recording_studio.downloadable.notifications.downloaded.title",
      body_key: "recording_studio.downloadable.notifications.downloaded.body",
      trigger_key: "recording_studio.downloadable.notifications.downloaded.trigger",
      params: [:item],
      sample_params: { item: "Launch notes" },
      icon: :arrow_down_tray,
      default_channels: [:in_app],
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :individual,
      scope: :root
    }.freeze

    module_function

    def register!
      return unless available?
      return unless fallback_enabled?
      return if registered?

      ::RecordingStudioNotifications.register_notification_type(TYPE, **type_options)
    end

    def enqueue!(download_log)
      return unless active?
      return if download_log.nil? || download_log.id.blank?

      NotifyDownloadJob.perform_later(download_log.id)
    end

    def deliver!(download_log_id)
      return unless active?

      download_log = DownloadLog.find_by(id: download_log_id)
      recording = download_log&.recording
      return if recording.nil?

      notify_download!(download_log, recording)
    end

    def active?
      available? && RecordingStudioDownloadable.configuration.notifications_enabled
    end

    def available?
      defined?(::RecordingStudioNotifications) &&
        ::RecordingStudioNotifications.respond_to?(:register_notification_type) &&
        ::RecordingStudioNotifications.respond_to?(:notify)
    end

    def url_for(download_log:, recording:, recipient:)
      configured = RecordingStudioDownloadable.configuration.notification_url
      if configured.respond_to?(:call)
        return configured.call(download_log: download_log, recording: recording, recipient: recipient)
      end

      NotificationHistory.url(recording, recipient)
    end

    def type_options
      TYPE_OPTIONS.merge(available_channels: registered_channels)
    end

    def notify_attributes(download_log, recording, recipient, notification_type = TYPE)
      {
        notification_type: notification_type,
        recipient: recipient,
        recording: recording,
        root_recording: root_recording_for(recording),
        params: notification_params(notification_type, recording),
        url: url_for(download_log: download_log, recording: recording, recipient: recipient),
        metadata: {},
        idempotency_key: "#{IDEMPOTENCY_PREFIX}/#{download_log.id}"
      }
    end

    def registered?
      type_registered?(TYPE)
    end

    def notify_download!(download_log, recording)
      register!
      notification_type = notification_type_for(download_log, recording)
      return unless deliverable_type?(notification_type)

      NotificationRecipients.for_download(download_log, recording).each do |recipient|
        ::RecordingStudioNotifications.notify(
          **notify_attributes(download_log, recording, recipient, notification_type)
        )
      end
    end

    def fallback_enabled?
      RecordingStudioDownloadable.configuration.register_fallback_notification_type
    end

    def notification_type_for(download_log, recording)
      RecordingStudioDownloadable.configuration.notification_type_for(
        download_log: download_log,
        recording: recording
      )
    end

    def type_registered?(notification_type)
      ::RecordingStudioNotifications.notification_types.registered?(notification_type)
    end

    def deliverable_type?(notification_type)
      notification_type.present? && type_registered?(notification_type)
    end

    def notification_params(notification_type, recording)
      payload = { item: item_name(recording) }
      definition = ::RecordingStudioNotifications.notification_types[notification_type]
      return payload unless definition

      declared = Array(definition.params).map(&:to_sym)
      payload.slice(*declared)
    end

    def registered_channels
      keys = ::RecordingStudioNotifications.channels.keys
      keys |= [:in_app]
      keys
    end

    def root_recording_for(recording)
      root_id = recording.root_recording_id.presence || recording.id
      return recording if recording.id == root_id

      RecordingStudio::Recording.find_by(id: root_id)
    end

    def item_name(recording)
      recording.name.presence || Copy.t("history.unknown_item", default: Copy::UNKNOWN_ITEM)
    end
  end
end
