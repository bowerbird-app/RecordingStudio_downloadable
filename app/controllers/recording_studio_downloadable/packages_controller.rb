# frozen_string_literal: true

module RecordingStudioDownloadable
  class PackagesController < ApplicationController
    around_action :memoize_downloadable_checks

    def show
      recording = find_recording
      authorize_download!(recording)
      gate = download_gate_for(recording)
      if download_gate_blocking?(gate, recording)
        respond_to_download_gate!(recording, gate)
        return
      end

      throttle_download!(recording)

      raise ActiveRecord::RecordNotFound if recording.downloadable_empty?

      serve_or_prepare!(recording)
    end

    def create
      recording = find_recording
      authorize_download!(recording)
      throttle_download!(recording)

      enqueue_generation_if_needed!(recording)
      session[:recording_studio_downloadable_autostart] = recording.id
      redirect_back_or_to fallback_location, notice: generate_notice(recording)
    end

    def status
      recording = find_recording
      authorize_download!(recording)
      enqueue_generation_if_needed!(recording, only_when_idle: true)

      package = recording.downloadable_package
      render json: {
        state: status_state(recording, package),
        ready: recording.downloadable_ready?,
        stale: recording.downloadable_stale?,
        failed: package&.failed? || false,
        failure_message: package&.failure_message,
        can_generate: true,
        download_url: recording.downloadable_ready? ? recording.downloadable_download_path : nil
      }
    end

    private

    def serve_or_prepare!(recording)
      package = recording.downloadable_package
      if serveable_package?(recording, package)
        serve_archive!(recording, package)
        return
      end

      enqueue_generation_if_needed!(recording)
      package = recording.downloadable_package

      if serveable_package?(recording, package)
        serve_archive!(recording, package)
      else
        respond_not_ready(recording)
      end
    end

    def serve_archive!(recording, package)
      log_authorized_download!(recording)
      redirect_to_archive_url!(package.archive.blob, filename: download_filename(recording))
    end

    def log_authorized_download!(recording)
      gate = download_gate_for(recording)
      download_log = DownloadLog.record!(
        recording: recording,
        action: downloadable_action_for(recording),
        export_scope: downloadable_export_scope_for(recording),
        actor: current_downloadable_actor,
        impersonator: current_downloadable_impersonator,
        ip_address: request.remote_ip,
        user_agent: request.user_agent,
        metadata: RecordingStudioDownloadable::DownloadGate.metadata_for(
          gate,
          recording: recording,
          actor: current_downloadable_actor
        )
      )
      enqueue_download_notification!(download_log)
    rescue StandardError => e
      report_download_log_failure(e)
    end

    def enqueue_download_notification!(download_log)
      RecordingStudioDownloadable::Notifications.enqueue!(download_log)
    rescue StandardError => e
      report_download_notification_failure(e)
    end

    def download_gate_for(recording)
      RecordingStudioDownloadable::DownloadGate.for_action(downloadable_action_for(recording))
    end

    def download_gate_blocking?(gate, recording)
      RecordingStudioDownloadable::DownloadGate.blocking?(
        gate,
        recording: recording,
        actor: current_downloadable_actor,
        request: request
      )
    end

    def respond_to_download_gate!(recording, gate)
      session.delete(:recording_studio_downloadable_autostart)
      url = RecordingStudioDownloadable::DownloadGate.continuation_url(
        gate,
        recording: recording,
        actor: current_downloadable_actor,
        request: request
      )

      if iframe_or_async_download_request?
        render json: { continuation_url: url }, status: :conflict
      elsif url.present?
        redirect_to url, allow_other_host: true
      else
        head :conflict
      end
    end

    def report_download_log_failure(error)
      report_downloadable_failure("download log insert failed", error)
    end

    def report_download_notification_failure(error)
      report_downloadable_failure("download notification enqueue failed", error)
    end

    def report_downloadable_failure(message, error)
      if defined?(Rails) && Rails.respond_to?(:logger) && Rails.logger
        Rails.logger.error(
          "[RecordingStudioDownloadable] #{message}: #{error.class}: #{error.message}"
        )
      end
      return unless defined?(Rails.error) && Rails.error.respond_to?(:report)

      Rails.error.report(error, handled: true, source: "recording_studio_downloadable")
    rescue StandardError
      nil
    end

    def serveable_package?(recording, package)
      return false unless recording.downloadable_ready?
      return false unless fingerprint_matches_for_serve?(recording, package)

      true
    end

    def memoize_downloadable_checks(&)
      RecordingStudioDownloadable::RequestMemo.with_request_memo(&)
    end

    # Show trusts the stored cache key. The job saves the key it read before
    # collecting files, and it only marks the package ready when that key is
    # unchanged after the zip is built. A later show compares the stored key
    # with the current one and does not rebuild the manifest.
    def fingerprint_matches_for_serve?(recording, package)
      return false unless package
      return false unless package.identity_matches?(
        action: downloadable_action_for(recording),
        export_scope: downloadable_export_scope_for(recording)
      )

      recording.downloadable_current_fingerprint_matches?(
        package,
        action: downloadable_action_for(recording),
        export_scope: downloadable_export_scope_for(recording)
      )
    end

    def enqueue_generation_if_needed!(recording, only_when_idle: false)
      return if recording.downloadable_empty?

      package = recording.downloadable_package
      if only_when_idle
        return if package_in_flight?(package)
        return unless package.blank? || recording.downloadable_stale?
      end
      return if serveable_package?(recording, package)

      recording.downloadable_generate!(
        action: downloadable_action_for(recording),
        export_scope: downloadable_export_scope_for(recording),
        force: true
      )
    end

    def package_in_flight?(package)
      package&.pending? || package&.processing?
    end

    def download_filename(recording)
      recordable = recording.recordable
      base = recordable.try(:name).presence || recordable.try(:title).presence || recording.id
      "#{Filename.sanitize(base)}.zip"
    end

    def redirect_to_archive_url!(blob, filename:)
      ActiveStorage::Current.url_options ||= {
        protocol: request.protocol,
        host: request.host,
        port: request.port
      }

      redirect_to blob.url(
        expires_in: archive_url_expires_in,
        disposition: :attachment,
        filename: ActiveStorage::Filename.new(filename),
        content_type: "application/zip"
      ), allow_other_host: true
    end

    def archive_url_expires_in
      configured = ActiveStorage.urls_expire_in
      seconds = configured.respond_to?(:to_i) ? configured.to_i : 0
      return configured if seconds.positive?

      RecordingStudioDownloadable::SIGNED_URL_EXPIRES_IN
    end

    def respond_not_ready(recording)
      session[:recording_studio_downloadable_autostart] = recording.id

      if iframe_or_async_download_request?
        head :accepted
      else
        redirect_back_or_to fallback_location, notice: generate_notice(recording)
      end
    end

    def iframe_or_async_download_request?
      request.headers["Sec-Fetch-Dest"] == "iframe" ||
        request.xhr? ||
        request.format.json?
    end

    def status_state(recording, package)
      return "stale" if recording.downloadable_stale?
      return "missing" if package.blank?

      package.state
    end

    def generate_notice(recording)
      if recording.downloadable_empty?
        Copy.t("notices.empty", default: Copy::EMPTY_NOTICE)
      elsif recording.downloadable_ready?
        Copy.t("notices.ready", default: Copy::READY_NOTICE)
      else
        Copy.t("notices.building", default: Copy::BUILDING_NOTICE)
      end
    end

    def fallback_location
      if respond_to?(:main_app, true)
        main_app.root_path
      else
        "/"
      end
    end
  end
end
