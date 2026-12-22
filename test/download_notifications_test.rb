# frozen_string_literal: true

require_relative "downloadable_test_helper"

class DownloadNotificationsTest < ActionDispatch::IntegrationTest
  include DownloadableTestHelper
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  setup do
    RecordingStudio::Gates.reset!
    @previous_enabled = RecordingStudioDownloadable.configuration.notifications_enabled
    @previous_recipients = RecordingStudioDownloadable.configuration.notification_recipients
    @previous_url = RecordingStudioDownloadable.configuration.notification_url
    RecordingStudioDownloadable.configuration.notifications_enabled = true
    RecordingStudioDownloadable.configuration.notification_recipients = nil
    RecordingStudioDownloadable.configuration.notification_url = nil
    RecordingStudioDownloadable::Notifications.register!

    @owner = User.create!(email: "notify-owner-#{SecureRandom.hex(4)}@example.com", password: "Password",
                          password_confirmation: "Password")
    @editor = User.create!(email: "notify-edit-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @viewer = User.create!(email: "notify-view-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @downloader = User.create!(email: "notify-dl-#{SecureRandom.hex(4)}@example.com", password: "Password",
                               password_confirmation: "Password")
    @recording = create_workspace_recording(name: "Launch notes #{SecureRandom.hex(3)}")
    grant_download_access!(@recording, @owner)
    grant_role!(@recording, @editor, :edit)
    grant_role!(@recording, @viewer, :view)
    grant_role!(@recording, @downloader, :edit)
    attach_file!(@recording, filename: "pack.txt", contents: "packed", actor: @owner)
    sign_in @downloader
  end

  teardown do
    RecordingStudio::Gates.reset!
    RecordingStudioDownloadable.configuration.notifications_enabled = @previous_enabled
    RecordingStudioDownloadable.configuration.notification_recipients = @previous_recipients
    RecordingStudioDownloadable.configuration.notification_url = @previous_url
    Current.actor = nil if defined?(Current)
  end

  test "a download still serves the zip when notifications are disabled" do
    RecordingStudioDownloadable.configuration.notifications_enabled = false
    perform_enqueued_jobs { @recording.downloadable_generate! }

    assert_no_enqueued_jobs only: RecordingStudioDownloadable::NotifyDownloadJob do
      get recording_studio_downloadable.recording_package_path(@recording)
    end

    assert_response :redirect
    assert_equal 0, notification_count
  end

  test "a download enqueues a notification job after the log is written" do
    perform_enqueued_jobs(only: RecordingStudioDownloadable::GeneratePackageJob) { @recording.downloadable_generate! }

    assert_enqueued_jobs 1, only: RecordingStudioDownloadable::NotifyDownloadJob do
      get recording_studio_downloadable.recording_package_path(@recording)
    end

    assert_response :redirect
    log = RecordingStudioDownloadable::DownloadLog.where(recording_id: @recording.id).order(:created_at).last
    assert_equal log.id, enqueued_jobs.last[:args].first
  end

  test "the job creates a generalized notification for view logs actors and skips the downloader" do
    download_and_notify!

    notifications = notifications_for_recording
    recipient_ids = notifications.map(&:recipient_id)

    assert_includes recipient_ids, @owner.id
    assert_includes recipient_ids, @editor.id
    refute_includes recipient_ids, @viewer.id
    refute_includes recipient_ids, @downloader.id
    assert_equal 2, recipient_ids.size

    notifications.each do |notification|
      assert_equal "downloadable_downloaded", notification.notification_type
      assert_equal({ "item" => @recording.name }, notification.params.stringify_keys)
      assert_equal "Someone downloaded #{@recording.name}", notification.title
      refute_includes notification.title, @downloader.email
      refute_includes notification.body.to_s, @downloader.email
      refute_includes notification.params.to_s, @downloader.email
      refute_includes notification.metadata.to_s, @downloader.email
      refute_includes notification.metadata.to_s, "127.0.0.1"
      assert_equal({}, notification.metadata)
      assert_nil notification.actor_id
    end
  end

  test "an owner download does not notify the owner" do
    sign_in @owner
    download_and_notify!

    recipient_ids = notifications_for_recording.map(&:recipient_id)
    refute_includes recipient_ids, @owner.id
    assert_includes recipient_ids, @editor.id
    assert_includes recipient_ids, @downloader.id
  end

  test "retrying the job does not create a second notification" do
    download_and_notify!
    log = RecordingStudioDownloadable::DownloadLog.where(recording_id: @recording.id).order(:created_at).last
    first_count = notification_count

    RecordingStudioDownloadable::NotifyDownloadJob.perform_now(log.id)

    assert_equal first_count, notification_count
  end

  test "host recipient and url overrides are used" do
    seen = []
    RecordingStudioDownloadable.configuration.notification_recipients = lambda do |download_log:, recording:|
      seen << [download_log.id, recording.id]
      [@editor]
    end
    RecordingStudioDownloadable.configuration.notification_url = lambda do |download_log:, recording:, recipient:|
      "/custom-history/#{recording.id}/#{recipient.id}/#{download_log.id}"
    end

    download_and_notify!

    notifications = notifications_for_recording
    assert_equal [@editor.id], notifications.map(&:recipient_id)
    assert_equal 1, seen.size
    notification = notifications.first
    assert_equal "/custom-history/#{@recording.id}/#{@editor.id}/#{seen.first.first}", notification.url
  end

  test "the default notification link opens download history when stats allow it" do
    download_and_notify!
    notification = notifications_for_recording.find { |row| row.recipient_id == @editor.id }
    sign_in @editor

    get notification.url

    assert_response :success
    assert_select "h1", text: "Downloads"
  end

  test "the default notification link follows the stats paywall redirect" do
    RecordingStudio.register_gate("downloadable.stats", :plan) do
      RecordingStudio::GateDecision.deny(redirect_to: "/billing")
    end
    download_and_notify!
    notification = notifications_for_recording.find { |row| row.recipient_id == @editor.id }
    sign_in @editor

    get notification.url

    assert_redirected_to "/billing"
  end

  test "a registered email channel is allowed on downloadable_downloaded" do
    register_email_channel!
    type = RecordingStudioNotifications.notification_types[:downloadable_downloaded]
    assert_equal [:in_app], type.default_channels
    assert_includes type.available_channels, :in_app
    assert_includes type.available_channels, :email

    notification = notify_editor_by_email!
    assert_equal ["email"], notification.deliveries.map(&:channel)
    assert_equal({ "item" => @recording.name }, notification.params.stringify_keys)
    refute_includes notification.params.to_s, @downloader.email
  end

  test "enqueue failure does not block the zip" do
    perform_enqueued_jobs(only: RecordingStudioDownloadable::GeneratePackageJob) { @recording.downloadable_generate! }

    notifications = RecordingStudioDownloadable::Notifications
    original = notifications.method(:enqueue!)
    notifications.define_singleton_method(:enqueue!) { |*| raise "notify down" }
    begin
      get recording_studio_downloadable.recording_package_path(@recording)
    ensure
      notifications.define_singleton_method(:enqueue!, original)
    end

    assert_response :redirect
  end

  private

  def download_and_notify!
    perform_enqueued_jobs(only: RecordingStudioDownloadable::GeneratePackageJob) { @recording.downloadable_generate! }
    get recording_studio_downloadable.recording_package_path(@recording)
    assert_response :redirect
    Current.actor = nil if defined?(Current)
    perform_enqueued_jobs(only: RecordingStudioDownloadable::NotifyDownloadJob)
  end

  def notifications_for_recording
    RecordingStudioNotifications::Notification.where(
      notification_type: "downloadable_downloaded",
      recording_id: @recording.id
    )
  end

  def notification_count
    return 0 unless defined?(RecordingStudioNotifications::Notification)

    RecordingStudioNotifications::Notification.where(notification_type: "downloadable_downloaded").count
  end

  def register_email_channel!
    adapter = Object.new
    adapter.define_singleton_method(:deliver) do |notification:, delivery:|
      delivery.mark_delivered!
      notification
    end
    adapter.define_singleton_method(:deliver_rollup) { |notifications:, **| notifications }
    RecordingStudioNotifications.register_channel(:email, adapter)
    RecordingStudioNotifications.register_notification_type(
      :downloadable_downloaded,
      **RecordingStudioDownloadable::Notifications.type_options
    )
  end

  def notify_editor_by_email!
    Current.actor = nil if defined?(Current)
    RecordingStudioNotifications.notify(
      notification_type: :downloadable_downloaded,
      recipient: @editor,
      recording: @recording,
      root_recording: @recording,
      params: { item: @recording.name },
      channels: [:email],
      idempotency_key: "downloadable/email/#{SecureRandom.hex(4)}"
    )
  end

  def grant_role!(recording, actor, role)
    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: @owner
    )
    raise result.error if result.failure?
  end
end
