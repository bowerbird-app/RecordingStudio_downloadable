# frozen_string_literal: true

module RecordingStudioDownloadable
  class Configuration
    ROLE_ALIASES = {
      viewer: :view,
      editor: :edit,
      viewing: :view,
      editing: :edit
    }.freeze

    DEFAULT_SKIP_HOST_BEFORE_ACTIONS = %i[
      authenticate_user!
      authenticate_actor!
      authenticate!
      require_login
      require_user
      require_authentication
      set_current_actor
      set_tenant
      load_tenant
      require_tenant
      set_current_tenant
      set_current_workspace
      load_current_workspace
      require_workspace
    ].freeze

    TYPE_NAME = /\A[A-Z][A-Za-z0-9_]*(?:::[A-Z][A-Za-z0-9_]*)*\z/

    attr_accessor :authorize_with, :cache, :max_zip_bytes, :max_concurrent_builds,
                  :notifications_enabled, :notification_recipients, :notification_url,
                  :notification_admin_surface, :register_fallback_notification_type
    attr_reader :hooks, :auth_roles, :rate_limits, :content_change_debounce, :skip_host_before_actions,
                :access_denied_components, :download_gates, :layout, :history_recordable_types,
                :download_notification_types

    def initialize
      @hooks = RecordingStudio::Hooks.new
      @authorize_with = nil
      @auth_roles = default_auth_roles
      @rate_limits = default_rate_limits
      @max_zip_bytes = 500 * 1024 * 1024
      @max_concurrent_builds = 5
      @content_change_debounce = 45.seconds
      @skip_host_before_actions = DEFAULT_SKIP_HOST_BEFORE_ACTIONS.dup
      assign_notification_defaults
      assign_registries
    end

    def layout=(value)
      @layout = RecordingStudio::Layout.accept(value)
    end

    def history_recordable_types=(types)
      @history_recordable_types = types.nil? ? nil : normalize_history_types(types)
    end

    def register_access_denied_component(action, component)
      raise ArgumentError, "action is required" if action.blank?
      raise ArgumentError, "component is required" if component.nil?

      access_denied_components[action.to_sym] = component
    end

    def access_denied_component_for(action)
      return if action.blank?

      access_denied_components[action.to_sym]
    end

    def register_download_gate(action, gate)
      raise ArgumentError, "action is required" if action.blank?
      raise ArgumentError, "gate is required" if gate.nil?

      download_gates[action.to_sym] = gate
    end

    def download_gate_for(action)
      return if action.blank?

      download_gates[action.to_sym]
    end

    def register_download_notification_type(notification_type, recordable_type: nil, action: nil)
      raise ArgumentError, "notification_type is required" if notification_type.nil?

      stored = store_notification_type(notification_type)
      type_name = normalize_optional_recordable_type(recordable_type)
      action_name = normalize_optional_action(action)
      raise ArgumentError, "recordable_type or action is required" if type_name.nil? && action_name.nil?

      download_notification_types[[type_name, action_name]] = stored
    end

    def notification_type_for(download_log:, recording:)
      mapped = mapped_notification_type_for(download_log: download_log, recording: recording)
      return mapped if mapped
      return RecordingStudioDownloadable::Notifications::TYPE if register_fallback_notification_type

      nil
    end

    def auth_roles=(roles)
      @auth_roles = normalize_auth_roles(roles)
    end

    def rate_limits=(value)
      @rate_limits = default_rate_limits.deep_merge(normalize_rate_limits(value))
    end

    def content_change_debounce=(value)
      @content_change_debounce = value.nil? ? 45.seconds : value
    end

    def skip_host_before_actions=(value)
      @skip_host_before_actions = Array(value).map(&:to_sym)
    end

    def auth_role_for(action)
      auth_roles[action.to_sym] || auth_roles[:download]
    end

    def normalize_role(role)
      return if role.nil?

      normalized = role.to_s.downcase.to_sym
      ROLE_ALIASES.fetch(normalized, normalized)
    end

    def normalize_auth_roles(roles)
      roles.to_h.transform_keys(&:to_sym).transform_values { |role| normalize_role(role) }
    end

    def cache_store
      cache || (defined?(Rails) && Rails.respond_to?(:cache) ? Rails.cache : nil)
    end

    def debounce_wait
      wait = content_change_debounce
      return 45.seconds if wait.blank?

      seconds = wait.respond_to?(:to_f) ? wait.to_f : 45
      seconds = 45 if seconds <= 0
      seconds = 30 if seconds < 30
      seconds = 60 if seconds > 60
      seconds.seconds
    end

    def to_h
      {
        auth_roles: auth_roles,
        authorize_with: authorize_with,
        rate_limits: rate_limits,
        max_zip_bytes: max_zip_bytes,
        max_concurrent_builds: max_concurrent_builds,
        content_change_debounce: content_change_debounce,
        skip_host_before_actions: skip_host_before_actions,
        hooks_registered: hooks.instance_variable_get(:@registry).transform_values(&:size)
      }
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each do |key, value|
        merge_attribute!(key, value)
      end
    end

    private

    def assign_notification_defaults
      @notifications_enabled = true
      @notification_recipients = nil
      @notification_url = nil
      @notification_admin_surface = nil
      @register_fallback_notification_type = true
    end

    def assign_registries
      @cache = nil
      @access_denied_components = {}
      @download_gates = {}
      @layout = nil
      @history_recordable_types = nil
      @download_notification_types = {}
    end

    def default_auth_roles
      normalize_auth_roles(download: :view)
    end

    def default_rate_limits
      {
        ip: { limit: 60, period: 1.minute },
        actor: { limit: 60, period: 1.minute },
        recording: { limit: 30, period: 1.minute }
      }
    end

    def normalize_history_types(types)
      names = Array(types).map { |type| history_type_name(type) }.uniq
      names.each do |name|
        next if name.match?(TYPE_NAME)

        raise ArgumentError, "history_recordable_types includes #{name.inspect}"
      end
      names
    end

    def history_type_name(type)
      type.is_a?(Class) ? type.name.to_s : type.to_s.strip
    end

    def store_notification_type(notification_type)
      return notification_type if notification_type.respond_to?(:call)

      name = notification_type.to_s.strip
      raise ArgumentError, "notification_type is required" if name.blank?

      name.to_sym
    end

    def normalize_optional_recordable_type(type)
      return if type.nil?

      name = history_type_name(type)
      return if name.blank?
      raise ArgumentError, "recordable_type #{name.inspect} is invalid" unless name.match?(TYPE_NAME)

      name
    end

    def normalize_optional_action(action)
      return if action.nil?

      name = action.to_s.strip
      name.presence
    end

    def mapped_notification_type_for(download_log:, recording:)
      mapping_keys_for(recording&.recordable_type.presence, download_log&.action.presence).each do |key|
        next unless download_notification_types.key?(key)

        resolved = resolve_mapped_notification_type(
          download_notification_types[key], download_log: download_log, recording: recording
        )
        return resolved if resolved
      end
      nil
    end

    def mapping_keys_for(type_name, action_name)
      keys = []
      keys << [type_name, action_name] if type_name && action_name
      keys << [type_name, nil] if type_name
      keys << [nil, action_name] if action_name
      keys
    end

    def resolve_mapped_notification_type(value, download_log:, recording:)
      resolved = value.respond_to?(:call) ? value.call(download_log: download_log, recording: recording) : value
      return if resolved.nil?

      name = resolved.to_s.strip
      name.present? ? name.to_sym : nil
    end

    def normalize_rate_limits(value)
      value.to_h.each_with_object({}) do |(key, settings), memo|
        memo[key.to_sym] = settings.to_h.symbolize_keys
      end
    end

    def merge_attribute!(key, value)
      setter = "#{key}="
      public_send(setter, merge_value(key, value)) if respond_to?(setter)
    end

    def merge_value(key, value)
      key.to_sym == :auth_roles ? normalize_auth_roles(value) : value
    end
  end
end
