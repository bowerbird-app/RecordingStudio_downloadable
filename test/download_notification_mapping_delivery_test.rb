# frozen_string_literal: true

require_relative "downloadable_test_helper"

class DownloadNotificationMappingDeliveryTest < ActionDispatch::IntegrationTest
  include DownloadableTestHelper
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  setup do
    prepare_notification_config!
    create_download_actors!
    Current.actor = @owner
    @workspace = create_mapped_workspace!
    @page = create_mapped_page!
    sign_in @downloader
  end

  teardown do
    RecordingStudio::Gates.reset!
    @config.notifications_enabled = @previous_enabled
    @config.register_fallback_notification_type = @previous_fallback
    @config.download_notification_types.replace(@previous_mappings)
    @config.notification_recipients = @previous_recipients
    @config.notification_url = @previous_url
    restore_fallback_type!
    Current.actor = nil if defined?(Current)
  end

  test "a mapped page download delivers the custom type with the usual payload" do
    register_custom_type!(:page_downloaded, category: :pages)
    @config.register_download_notification_type(:page_downloaded, recordable_type: Page)

    download_and_notify!(@page)

    notifications = notifications_for(@page, "page_downloaded")
    assert_equal 2, notifications.size
    log = latest_log(@page)
    notifications.each do |notification|
      assert_equal "page_downloaded", notification.notification_type
      assert_equal @page.id, notification.recording_id
      assert_equal @workspace.id, notification.root_recording_id
      assert_equal({ "item" => @page.name }, notification.params.stringify_keys)
      assert_equal "downloadable/download_log/#{log.id}", notification.idempotency_key
      assert notification.url.present?
    end
    assert_equal 0, notifications_for(@page, "downloadable_downloaded").size
  end

  test "an unmapped workspace download still uses the generic fallback" do
    register_custom_type!(:page_downloaded, category: :pages)
    @config.register_download_notification_type(:page_downloaded, recordable_type: "Page")

    download_and_notify!(@workspace)

    notifications = notifications_for(@workspace, "downloadable_downloaded")
    assert_equal 2, notifications.size
    assert_equal 0, notifications_for(@workspace, "page_downloaded").size
  end

  test "download action matching delivers the mapped type" do
    register_custom_type!(:asset_downloaded, category: :assets)
    @config.register_download_notification_type(:asset_downloaded, action: @page.downloadable_action)

    download_and_notify!(@page)

    assert_equal 2, notifications_for(@page, "asset_downloaded").size
    assert_equal 0, notifications_for(@page, "downloadable_downloaded").size
  end

  test "a matcher that returns nil falls back to the generic type" do
    @config.register_download_notification_type(->(**) {}, recordable_type: "Page")

    download_and_notify!(@page)

    assert_equal 2, notifications_for(@page, "downloadable_downloaded").size
  end

  test "opting out of the fallback skips registration and unmapped delivery" do
    without_fallback_type do
      @config.register_fallback_notification_type = false
      RecordingStudioDownloadable::Notifications.register!

      refute RecordingStudioNotifications.notification_types.registered?(:downloadable_downloaded)

      register_custom_type!(:page_downloaded, category: :pages)
      @config.register_download_notification_type(:page_downloaded, recordable_type: "Page")

      download_and_notify!(@workspace)
      assert_equal 0, notification_count_for(@workspace)

      download_and_notify!(@page)
      assert_equal 2, notifications_for(@page, "page_downloaded").size
    end
  end

  test "an unregistered mapped type skips delivery without raising" do
    @config.register_download_notification_type(:missing_downloaded, recordable_type: "Page")

    download_and_notify!(@page)

    assert_equal 0, notification_count_for(@page)
  end

  test "registering mappings twice keeps one entry per key" do
    @config.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @config.register_download_notification_type(:page_downloaded, recordable_type: "Page")

    assert_equal 1, @config.download_notification_types.size
  end

  private

  def prepare_notification_config!
    RecordingStudio::Gates.reset!
    @config = RecordingStudioDownloadable.configuration
    @previous_enabled = @config.notifications_enabled
    @previous_fallback = @config.register_fallback_notification_type
    @previous_mappings = @config.download_notification_types.dup
    @previous_recipients = @config.notification_recipients
    @previous_url = @config.notification_url
    @config.notifications_enabled = true
    @config.register_fallback_notification_type = true
    @config.download_notification_types.clear
    @config.notification_recipients = nil
    @config.notification_url = nil
    RecordingStudioDownloadable::Notifications.register!
  end

  def create_download_actors!
    @owner = User.create!(email: "map-owner-#{SecureRandom.hex(4)}@example.com", password: "Password",
                          password_confirmation: "Password")
    @editor = User.create!(email: "map-edit-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @downloader = User.create!(email: "map-dl-#{SecureRandom.hex(4)}@example.com", password: "Password",
                               password_confirmation: "Password")
  end

  def create_mapped_workspace!
    workspace = create_workspace_recording(name: "Mapped workspace #{SecureRandom.hex(3)}")
    grant_download_access!(workspace, @owner)
    grant_role!(workspace, @editor, :edit)
    grant_role!(workspace, @downloader, :edit)
    attach_file!(workspace, filename: "pack.txt", contents: "packed", actor: @owner)
    workspace
  end

  def create_mapped_page!
    page = record_child!(Page.create!(title: "Mapped page #{SecureRandom.hex(3)}"), parent: @workspace)
    grant_download_access!(page, @owner)
    grant_role!(page, @editor, :edit)
    grant_role!(page, @downloader, :edit)
    attach_file!(page, filename: "page.txt", contents: "page", actor: @owner)
    page
  end

  def download_and_notify!(recording)
    perform_enqueued_jobs(only: RecordingStudioDownloadable::GeneratePackageJob) { recording.downloadable_generate! }
    get recording_studio_downloadable.recording_package_path(recording)
    assert_response :redirect
    Current.actor = nil if defined?(Current)
    perform_enqueued_jobs(only: RecordingStudioDownloadable::NotifyDownloadJob)
  end

  def notifications_for(recording, notification_type)
    RecordingStudioNotifications::Notification.where(
      notification_type: notification_type,
      recording_id: recording.id
    )
  end

  def notification_count_for(recording)
    RecordingStudioNotifications::Notification.where(recording_id: recording.id).count
  end

  def latest_log(recording)
    RecordingStudioDownloadable::DownloadLog.where(recording_id: recording.id).order(:created_at).last
  end

  def register_custom_type!(key, category:)
    RecordingStudioNotifications.register_notification_type(
      key,
      label_key: "recording_studio.downloadable.notifications.downloaded.label",
      description_key: "recording_studio.downloadable.notifications.downloaded.description",
      title_key: "recording_studio.downloadable.notifications.downloaded.title",
      body_key: "recording_studio.downloadable.notifications.downloaded.body",
      trigger_key: "recording_studio.downloadable.notifications.downloaded.trigger",
      params: [:item],
      sample_params: { item: "Launch notes" },
      category: category,
      default_channels: [:in_app],
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :individual,
      scope: :root
    )
  end

  def without_fallback_type
    registry = RecordingStudioNotifications.notification_types
    types = registry.instance_variable_get(:@types)
    previous = types.delete(:downloadable_downloaded)
    yield
  ensure
    types[:downloadable_downloaded] = previous if previous
  end

  def restore_fallback_type!
    return if RecordingStudioNotifications.notification_types.registered?(:downloadable_downloaded)

    RecordingStudioDownloadable.configuration.register_fallback_notification_type = true
    RecordingStudioDownloadable::Notifications.register!
  end

  def record_child!(recordable, parent:)
    RecordingStudio.record!(
      action: "created",
      recordable: recordable,
      root_recording: parent.root_recording_or_self,
      parent_recording: parent,
      actor: @owner
    ).recording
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
