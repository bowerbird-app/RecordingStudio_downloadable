# frozen_string_literal: true

module RecordingStudioDownloadable
  # Optional RecordingStudioAdmin registration. Loaded only when that gem is present.
  module Admin
    SCREEN_KEY = "download_logs"
    ROLLUP_SCREEN_KEY = "download_logs_rollup"
    SECTION_KEY = "downloads"
    SITE_SCREEN_KEY = "site_download_logs"
    SITE_SECTION_KEY = "site_downloads"
    SITE_KEYS = [SITE_SECTION_KEY, SITE_SCREEN_KEY].freeze
    RECORDING_KEY = :recording_studio_downloadable_admin_recording
    LOG_IDS_KEY = :recording_studio_downloadable_admin_log_ids

    module_function

    def register!
      return unless defined?(::RecordingStudioAdmin)

      require_screen!
      install_within_log_filter!
      install_stats_screen_redirect!
      register_definitions!
    end

    def register_definitions!
      RecordingStudioAdmin.register_screen(DownloadLogsScreen)
      RecordingStudioAdmin.register_screen(DownloadLogsRollupScreen)
      RecordingStudioAdmin.register_screen(SiteDownloadLogsScreen)
      RecordingStudioAdmin.register_section(DownloadsSection)
      RecordingStudioAdmin.register_section(SiteDownloadsSection)
      RecordingDownloadsWidgets::ALL.each { |widget| RecordingStudioAdmin.register_widget(widget) }
      SiteDownloadsWidgets::ALL.each { |widget| RecordingStudioAdmin.register_widget(widget) }
      DownloadLogsRollupScreen.install_scope!
    end

    def require_screen!
      require_relative "admin/within_log_filter"
      require_relative "admin/download_logs_queries"
      require_relative "admin/download_logs_series"
      require_relative "admin/download_logs_scope"
      require_relative "admin/download_logs_screen"
      require_relative "admin/downloads_section"
      require_relative "admin/site_downloads"
      require_relative "admin/site_download_logs_screen"
      require_relative "admin/site_downloads_section"
      require_relative "admin/site_downloads_widgets"
    end

    def install_stats_screen_redirect!
      require_relative "admin/stats_screen_redirect"
      StatsScreenRedirect.install!
    end

    def install_within_log_filter!
      filter = ::RecordingStudioAdmin::Filters::WithinFilter
      return if filter.ancestors.include?(WithinLogFilter)

      filter.prepend(WithinLogFilter)
    end

    def recording_id?(context)
      recording_id_from(context).present?
    end

    def site_request?(context)
      params = context.respond_to?(:params) ? context.params : nil
      return false if params.blank?

      key = params[:key] || params["key"] || params[:section_key] || params["section_key"]
      SITE_KEYS.include?(key.to_s)
    end

    def recording_for(context)
      recording_id = recording_id_from(context)
      return if recording_id.blank?

      find_recording(recording_id)
    end

    def remember_recording(recording)
      Thread.current[RECORDING_KEY] = recording
    end

    def remembered_recording
      Thread.current[RECORDING_KEY]
    end

    def remember_log_ids(ids)
      Thread.current[LOG_IDS_KEY] = Array(ids)
    end

    def remembered_log_ids
      Thread.current[LOG_IDS_KEY]
    end

    def recording_id_from(context)
      params = context.respond_to?(:params) ? context.params : nil
      return if params.blank?

      params[:recording_id] || params["recording_id"]
    end

    def find_recording(recording_id)
      return unless defined?(RecordingStudio::Recording)

      scope = RecordingStudio::Recording
      scope = scope.unscoped if scope.respond_to?(:unscoped)
      recording = scope.find_by(id: recording_id)
      return if recording.nil?
      return if recording.respond_to?(:trashed_at) && recording.trashed_at.present?

      recording
    end
  end
end
