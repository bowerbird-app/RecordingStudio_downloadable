# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class SiteDownloadsAdminTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @site_admin = User.create!(email: "site-admin-#{SecureRandom.hex(4)}@example.com", password: "Password",
                               password_confirmation: "Password")
    @editor = User.create!(email: "site-editor-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @colleague = User.create!(email: "site-colleague-#{SecureRandom.hex(4)}@example.com", password: "Password",
                              password_confirmation: "Password")
    @stranger = User.create!(email: "site-stranger-#{SecureRandom.hex(4)}@example.com", password: "Password",
                             password_confirmation: "Password")

    Current.actor = @editor
    @north = workspace_recording("North Studio #{SecureRandom.hex(3)}")
    @south = workspace_recording("South Studio #{SecureRandom.hex(3)}")
    @ancient = workspace_recording("Ancient Studio #{SecureRandom.hex(3)}")
    kit = PressKit.create!(name: "Site Kit #{SecureRandom.hex(3)}")
    @kit = RecordingStudio.record!(
      action: "created",
      recordable: kit,
      root_recording: @north,
      parent_recording: @north,
      actor: @editor
    ).recording
    grant_edit!(@north, @editor)
    grant_edit!(@south, @editor)

    @admin_root = ensure_admin_root!(@site_admin)
    refute RecordingStudioDownloadable::Authorization.view_logs_allowed?(actor: @site_admin, recording: @north)
    assert RecordingStudioDownloadable::Authorization.view_logs_allowed?(actor: @editor, recording: @north)

    # More than the seeded history so this workspace stays the top item.
    [1, 2, 3, 4, 5, 6, 7, 8].each do |days|
      log!(@north, @editor, "workspaces.download", days.days.ago, ip: "198.51.100.77")
    end
    log!(@kit, @colleague, "press_kits.download", 1.day.ago)
    log!(@south, @colleague, "workspaces.download", 2.days.ago)
    log!(@south, @colleague, "workspaces.download", 35.days.ago)
    log!(@ancient, @editor, "workspaces.download", 80.days.ago, ip: "203.0.113.250")
  end

  teardown do
    Current.actor = nil
  end

  test "a site admin sees the section, widget values, and overview" do
    sign_in @site_admin

    get recording_studio_admin_admin.section_path("site_downloads")

    assert_response :success
    assert_select "h1", text: "Site downloads"
    assert_includes response.body, "See activity"
    assert_includes response.body, "Every download on the site."

    get widget_path("site_downloads.recent")

    assert_response :success
    current_count, previous_count = widget_counts
    assert_operator current_count, :>=, 8
    assert_includes response.body, "Recent downloads"
    assert_includes response.body, ">#{current_count}<"
    assert_includes response.body, RecordingStudioDownloadable::Admin::SiteDownloads.change_label(current_count, previous_count)
    assert_includes response.body, "Last 4 weeks"
    assert_includes response.body, "site_download_logs"

    get widget_path("site_downloads.total")

    assert_response :success
    assert_includes response.body, "Total downloads"
    assert_includes response.body, ">#{RecordingStudioDownloadable::DownloadLog.count}<"
    refute_includes response.body, "Last 4 weeks"

    get widget_path("site_downloads.top_items")

    assert_response :success
    north_count = RecordingStudioDownloadable::DownloadLog.where(recording_id: @north.id, occurred_at: widget_current_range).count
    assert_includes response.body, @north.recordable.name
    assert_includes response.body, %(class="flat-pack-list-item-trailing flex-shrink-0 ml-2">#{north_count}<)
    assert_includes response.body, "item=#{@north.id}"
    refute_includes response.body, "recording_id="
  end

  test "overview filters rows and never renders an ip address or metadata" do
    sign_in @site_admin

    get recording_studio_admin_admin.screen_path("site_download_logs")

    assert_response :success
    assert_select "h1", text: "Site downloads"
    assert_includes response.body, "Last 4 weeks"
    assert_includes response.body, 'name="person"'
    assert_includes response.body, 'name="workspace"'
    assert_includes response.body, 'name="download_action"'
    assert_includes response.body, 'name="kind"'
    assert_includes response.body, 'name="item"'
    assert_match(/value="week" selected="selected"/, response.body)
    refute_includes response.body, 'name="recording_id"'
    refute_includes response.body, 'name="scope"'
    refute_includes response.body, "198.51.100.77"
    refute_includes response.body, "zigzag-site-secret"
    refute_includes response.body, "SecretAgent/9"

    get table_path

    assert_response :success
    assert_includes response.body, @north.recordable.name
    assert_includes response.body, @kit.recordable.name
    assert_includes response.body, @south.recordable.name
    assert_includes response.body, @editor.email
    refute_includes response.body, @ancient.recordable.name
    refute_includes response.body, "198.51.100.77"
    refute_includes response.body, "203.0.113.250"
    refute_includes response.body, "zigzag-site-secret"
    refute_includes response.body, "SecretAgent/9"

    get table_path(workspace: @south.id)

    assert_response :success
    assert_includes response.body, @south.recordable.name
    refute_includes response.body, @north.recordable.name
    refute_includes response.body, @kit.recordable.name

    get table_path(person: @colleague.email)

    assert_response :success
    assert_includes response.body, @colleague.email
    assert_includes response.body, @kit.recordable.name
    refute_includes response.body, @editor.email

    get table_path(download_action: "press_kits.download")

    assert_response :success
    assert_includes response.body, @kit.recordable.name
    refute_includes response.body, @editor.email

    get table_path(kind: "PressKit")

    assert_response :success
    assert_includes response.body, @kit.recordable.name
    refute_includes response.body, @south.recordable.name

    get table_path(item: @kit.id)

    assert_response :success
    assert_includes response.body, @kit.recordable.name
    refute_includes response.body, @editor.email
    refute_includes response.body, "recording_id="

    get table_path(period: "all_time", workspace: @ancient.id)

    assert_response :success
    assert_includes response.body, @ancient.recordable.name
    refute_includes response.body, "203.0.113.250"

    get recording_studio_admin_admin.screen_chart_path("site_download_logs", group_by: "day"),
        headers: { "Turbo-Frame" => "screen-chart" }

    assert_response :success
    assert_includes response.body, "Downloads over time"
  end

  test "a workspace editor and a stranger cannot open site downloads" do
    sign_in @editor

    get recording_studio_admin_admin.section_path("site_downloads")
    assert_response :forbidden

    get recording_studio_admin_admin.screen_path("site_download_logs")
    assert_response :forbidden

    get recording_studio_admin_admin.screen_path("site_download_logs", recording_id: @north.id)
    assert_response :forbidden

    get recording_studio_admin_admin.screen_path("download_logs", recording_id: @north.id)
    assert_response :success
    assert_select "h1", text: "Downloads"

    sign_in @stranger
    get recording_studio_admin_admin.screen_path("site_download_logs")
    assert_response :forbidden

    sign_out @stranger
    get recording_studio_admin_admin.section_path("site_downloads")
    assert_response :redirect
  end

  private

  def workspace_recording(name)
    workspace = Workspace.create!(name: name)
    RecordingStudio.create_root_recording!(workspace, actor: @editor)
  end

  def ensure_admin_root!(actor)
    previous_actor = Current.actor
    Current.actor = actor
    recordable = AdminRoot.find_or_create_by!(name: "Admin")
    recording = RecordingStudio.create_root_recording!(recordable, actor: actor)
    return recording if RecordingStudioAccessible.authorized?(actor: actor, recording: recording, role: :view)

    bootstrapped = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
    return recording if bootstrapped.success?

    # Seeds name this root "Admin" and bootstrap admin@admin.com. A later
    # example has to be invited by that owner; a second bootstrap is refused.
    manager = RecordingStudioAccessible.actors_with_access(recording: recording, minimum_role: :admin).first&.actor
    raise bootstrapped.error if manager.nil?

    granted = RecordingStudioAccessible.grant_access(
      recording: recording, actor: actor, role: :admin, manager_actor: manager
    )
    raise granted.error if granted.failure?

    recording
  ensure
    Current.actor = previous_actor
  end

  def grant_edit!(recording, actor)
    return if RecordingStudioAccessible.authorized?(actor: actor, recording: recording, role: :edit)

    bootstrapped = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
    return if bootstrapped.success?

    granted = RecordingStudioAccessible.grant_access(
      recording: recording, actor: actor, role: :edit, manager_actor: @editor
    )
    raise granted.error if granted.failure?
  end

  def log!(recording, actor, action, occurred_at, ip: nil)
    RecordingStudioDownloadable::DownloadLog.record!(
      recording: recording,
      action: action,
      export_scope: "public",
      actor: actor,
      occurred_at: occurred_at,
      ip_address: ip,
      user_agent: ip ? "SecretAgent/9" : nil,
      metadata: ip ? { "note" => "zigzag-site-secret" } : nil
    )
  end

  def widget_current_range
    lookback = RecordingStudioAdmin::Period::LAST_4_WEEKS_LOOKBACK_DAYS
    (Date.current - lookback).beginning_of_day..Date.current.end_of_day
  end

  def widget_counts
    current = widget_current_range
    span = current.end.to_time - current.begin.to_time
    previous = (current.begin.to_time - span)...current.begin.to_time
    counts = RecordingStudioDownloadable::Admin::SiteDownloads
    [counts.count_between(current), counts.count_between(previous)]
  end

  def widget_path(key)
    recording_studio_admin_admin.section_widget_path("site_downloads", key)
  end

  def table_path(**extra)
    recording_studio_admin_admin.screen_table_path("site_download_logs", **extra)
  end
end
