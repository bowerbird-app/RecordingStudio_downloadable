# frozen_string_literal: true

require "test_helper"

class DownloadNotificationsWiringTest < ActionDispatch::IntegrationTest
  test "dummy mounts notifications and registers the download type" do
    assert defined?(RecordingStudioNotifications)
    route = Rails.application.routes.recognize_path("/recording_studio_notifications")
    assert_equal "recording_studio_notifications/notifications", route[:controller]
    assert RecordingStudioNotifications.notification_types.registered?(:downloadable_downloaded)

    type = RecordingStudioNotifications.notification_types[:downloadable_downloaded]
    assert_equal :root, type.scope
    assert_equal %i[individual daily weekly], type.allowed_cadences
    assert_equal :individual, type.default_cadence
    assert_equal [:in_app], type.default_channels
    assert_includes type.available_channels, :in_app
    RecordingStudioNotifications.channels.keys.each do |channel|
      assert_includes type.available_channels, channel
    end
    assert_equal true, RecordingStudioDownloadable.configuration.register_fallback_notification_type
  end
end
