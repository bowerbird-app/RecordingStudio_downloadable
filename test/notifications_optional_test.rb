# frozen_string_literal: true

require "test_helper"

class NotificationsOptionalTest < Minitest::Test
  def test_register_and_enqueue_are_no_ops_when_notifications_is_not_loaded
    refute defined?(::RecordingStudioNotifications)
    refute RecordingStudioDownloadable::Notifications.available?
    refute RecordingStudioDownloadable::Notifications.active?
    assert_nil RecordingStudioDownloadable::Notifications.register!
    assert_nil RecordingStudioDownloadable::Notifications.enqueue!(nil)
    assert_nil RecordingStudioDownloadable::Notifications.deliver!("missing")
  end

  def test_gemspec_does_not_depend_on_recording_studio_notifications
    gemspec = File.read(File.expand_path("../recording_studio_downloadable.gemspec", __dir__))
    entry = File.read(File.expand_path("../lib/recording_studio_downloadable.rb", __dir__))

    refute_match(/add_dependency\s+"recording_studio_notifications"/, gemspec)
    refute_includes entry, 'require "recording_studio_notifications"'
  end

  def test_notifications_enabled_defaults_to_true
    configuration = RecordingStudioDownloadable::Configuration.new

    assert_equal true, configuration.notifications_enabled
    assert_nil configuration.notification_recipients
    assert_nil configuration.notification_url
    assert_nil configuration.notification_admin_surface
    assert_equal true, configuration.register_fallback_notification_type
    assert_empty configuration.download_notification_types
  end
end
