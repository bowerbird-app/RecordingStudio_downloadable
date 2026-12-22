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
      available_channels: [:in_app],
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :individual,
      scope: :root
    }.freeze

    module_function

    def register!
      return unless available?
      return if registered?

      ::RecordingStudioNotifications.register_notification_type(TYPE, **TYPE_OPTIONS)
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

      register!
      NotificationRecipients.for_download(download_log, recording).each do |recipient|
        notify_recipient!(download_log, recording, recipient)
      end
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

    def notify_recipient!(download_log, recording, recipient)
      without_resolved_actor do
        ::RecordingStudioNotifications.notify(**notify_attributes(download_log, recording, recipient))
      end
    end

    def notify_attributes(download_log, recording, recipient)
      {
        notification_type: TYPE,
        recipient: recipient,
        recording: recording,
        root_recording: root_recording_for(recording),
        params: { item: item_name(recording) },
        url: url_for(download_log: download_log, recording: recording, recipient: recipient),
        metadata: {},
        idempotency_key: "#{IDEMPOTENCY_PREFIX}/#{download_log.id}"
      }
    end

    def without_resolved_actor
      config = ::RecordingStudioNotifications.configuration
      actor_resolver_mutex.synchronize do
        previous = config.actor_resolver
        config.actor_resolver = -> {}
        yield
      ensure
        config.actor_resolver = previous
      end
    end

    def actor_resolver_mutex
      @actor_resolver_mutex ||= Mutex.new
    end

    def registered?
      ::RecordingStudioNotifications.notification_types.registered?(TYPE)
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
