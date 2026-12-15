# frozen_string_literal: true

module RecordingStudioDownloadable
  module ApplicationHelper
    def recording_studio_downloadable_button(recording, **button_options, &block)
      return unless recording.respond_to?(:downloadable?) && recording.downloadable?

      action = recording.downloadable_action
      actor = downloadable_view_actor
      unless RecordingStudioDownloadable::Authorization.allowed?(
        action: action,
        actor: actor,
        recording: recording
      )
        return downloadable_access_denied_fallback(recording, actor: actor, action: action)
      end

      if downloadable_gate_blocking?(recording, actor, action)
        return downloadable_gate_component(recording, actor: actor, action: action)
      end

      return unless defined?(FlatPack::Button::Component)

      path = downloadable_package_path_for(recording)
      style = button_options.fetch(:style, :primary)
      size = button_options.fetch(:size, :md)
      pending = downloadable_pending?(recording)
      auto_download = downloadable_should_autostart?(recording, button_options.delete(:autostart))
      can_generate = downloadable_can_generate?(recording)

      control_options = button_options.merge(
        path: path,
        style: style,
        size: size,
        pending: pending,
        can_generate: can_generate
      )
      tag.span(
        data: downloadable_package_poll_data(
          recording,
          poll: pending,
          auto_download: auto_download,
          can_generate: can_generate
        )
      ) do
        if block
          capture(&block)
        else
          downloadable_button_control(recording, control_options)
        end
      end
    end

    def recording_studio_downloadable_history_link(recording, recordable_type: nil, rollup: false, **options)
      raise ArgumentError, "scope is reserved. Pass rollup: true or recordable_type:." if options.key?(:scope)
      raise ArgumentError, "recordable_type is one class name" if recordable_type.is_a?(Array)

      return unless recording
      return unless history_link_visible?(recording, recordable_type: recordable_type, rollup: rollup)
      return unless defined?(FlatPack::Button::Component)

      render FlatPack::Button::Component.new(
        text: options.fetch(:text, Copy.t("buttons.history", default: Copy::HISTORY_BUTTON)),
        style: options.fetch(:style, :ghost),
        size: options.fetch(:size, :md),
        href: downloadable_history_path_for(recording, recordable_type: recordable_type, rollup: rollup)
      )
    end

    private

    def downloadable_gate_blocking?(recording, actor, action)
      gate = RecordingStudioDownloadable::DownloadGate.for_action(action)
      RecordingStudioDownloadable::DownloadGate.blocking?(
        gate,
        recording: recording,
        actor: actor,
        request: respond_to?(:request, true) ? request : nil
      )
    end

    def downloadable_gate_component(recording, actor:, action:)
      gate = RecordingStudioDownloadable::DownloadGate.for_action(action)
      return unless gate.respond_to?(:component)

      component = gate.component
      return if component.blank?

      component_class = component.is_a?(String) ? component.constantize : component
      render component_class.new(recording: recording, actor: actor, action: action)
    end

    def downloadable_access_denied_fallback(recording, actor:, action:)
      component = RecordingStudioDownloadable.configuration.access_denied_component_for(action)
      return if component.blank?

      component_class = component.is_a?(String) ? component.constantize : component
      render component_class.new(recording: recording, actor: actor, action: action)
    end

    def downloadable_button_control(recording, options)
      path = options.fetch(:path)
      style = options.fetch(:style)
      size = options.fetch(:size)

      if options.fetch(:pending)
        render FlatPack::Button::Component.new(
          text: options.fetch(:preparing_text, Copy.t("buttons.preparing", default: Copy::PREPARING_BUTTON)),
          style: options.fetch(:style, :secondary),
          size: size
        )
      elsif recording.downloadable_package&.failed?
        render FlatPack::Button::Component.new(
          text: options.fetch(:retry_text, Copy.t("buttons.retry", default: Copy::RETRY_BUTTON)),
          style: style,
          size: size,
          href: path,
          title: recording.downloadable_package.failure_message.presence,
          data: { turbo_method: :post }
        )
      elsif recording.downloadable_ready?
        render FlatPack::Button::Component.new(
          text: options.fetch(:ready_text, Copy.t("buttons.download", default: Copy::DOWNLOAD_BUTTON)),
          style: style,
          size: size,
          href: path,
          data: { turbo: false }
        )
      else
        render FlatPack::Button::Component.new(
          text: options.fetch(:generate_text, Copy.t("buttons.download", default: Copy::DOWNLOAD_BUTTON)),
          style: style,
          size: size,
          href: path,
          data: options.fetch(:can_generate, true) ? { turbo_method: :post } : { turbo: false }
        )
      end
    end

    def downloadable_pending?(recording)
      recording.downloadable_package&.processing? || recording.downloadable_package&.pending?
    end

    def downloadable_can_generate?(recording)
      return false unless recording.respond_to?(:downloadable_action)

      RecordingStudioDownloadable::Authorization.allowed?(
        action: recording.downloadable_action,
        actor: downloadable_view_actor,
        recording: recording
      )
    end

    def downloadable_view_actor
      return Current.actor if defined?(Current) && Current.respond_to?(:actor) && Current.actor
      return current_user if respond_to?(:current_user, true)

      nil
    end

    def downloadable_package_path_for(recording)
      downloadable_routes.recording_package_path(recording)
    end

    def history_link_visible?(recording, recordable_type:, rollup:)
      return false unless rollup || recordable_type.present? || history_item?(recording)

      RecordingStudioDownloadable::Authorization.view_logs_allowed?(
        actor: downloadable_view_actor,
        recording: recording
      )
    end

    def history_item?(recording)
      recording.respond_to?(:downloadable?) && recording.downloadable?
    end

    def downloadable_history_path_for(recording, recordable_type: nil, rollup: false)
      return unless defined?(RecordingStudioAdmin)

      key = history_screen_key(rollup: rollup, recordable_type: recordable_type)
      history_admin_context.scoped_screen_path(
        key,
        recording_id: recording.id,
        recordable_type: recordable_type.presence
      )
    end

    def history_screen_key(rollup:, recordable_type:)
      keys = RecordingStudioDownloadable::Admin
      rollup || recordable_type.present? ? keys::ROLLUP_SCREEN_KEY : keys::SCREEN_KEY
    end

    def history_admin_context
      RecordingStudioAdmin::Context.new(
        current_actor: downloadable_view_actor,
        controller: history_controller,
        routes: history_routes,
        surface: history_surface
      )
    end

    def history_surface
      if respond_to?(:request, true) && request
        RecordingStudioAdmin.configuration.surface_for_request(request)
      else
        RecordingStudioAdmin.configuration.default_surface
      end
    end

    def history_controller
      controller if respond_to?(:controller, true)
    end

    def history_routes
      candidate = history_controller
      return candidate if candidate.respond_to?(:screen_path)

      blank_history_routes
    end

    # Answers neither screen_path nor the :admin mount helper, so Context
    # builds the path from the surface that matches this request.
    def blank_history_routes
      @blank_history_routes ||= Object.new
    end

    def downloadable_package_status_path_for(recording)
      downloadable_routes.recording_package_status_path(recording)
    end

    def downloadable_should_autostart?(recording, forced)
      return true if forced

      downloadable_autostart?(recording) && recording.downloadable_ready?
    end

    def downloadable_autostart?(recording)
      return false unless respond_to?(:session)

      id = session[:recording_studio_downloadable_autostart]
      return false unless id.to_s == recording.id.to_s

      session.delete(:recording_studio_downloadable_autostart)
      true
    end

    def downloadable_package_poll_data(recording, poll:, auto_download:, can_generate:)
      {
        controller: "recording-studio-downloadable--package",
        action: "click->recording-studio-downloadable--package#startDownload",
        "recording-studio-downloadable--package-status-url-value": downloadable_package_status_path_for(recording),
        "recording-studio-downloadable--package-download-url-value": downloadable_package_path_for(recording),
        "recording-studio-downloadable--package-poll-value": poll,
        "recording-studio-downloadable--package-auto-download-value": auto_download,
        "recording-studio-downloadable--package-can-generate-value": can_generate,
        "recording-studio-downloadable--package-ready-text-value": Copy.t("buttons.download", default: Copy::DOWNLOAD_BUTTON),
        "recording-studio-downloadable--package-preparing-text-value": Copy.t("buttons.preparing", default: Copy::PREPARING_BUTTON),
        "recording-studio-downloadable--package-retry-text-value": Copy.t("buttons.retry", default: Copy::RETRY_BUTTON),
        "recording-studio-downloadable--package-not-ready-text-value": Copy.t("notices.not_ready", default: Copy::NOT_READY_NOTICE),
        "recording-studio-downloadable--package-timeout-text-value": Copy.t("notices.timeout", default: Copy::TIMEOUT_NOTICE)
      }
    end

    def downloadable_routes
      if respond_to?(:recording_studio_downloadable, true)
        recording_studio_downloadable
      else
        RecordingStudioDownloadable::Engine.routes.url_helpers
      end
    end
  end
end
