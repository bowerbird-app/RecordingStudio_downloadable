# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class RecordingDownloadsWidgetsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @owner = User.create!(email: "dl-owner-#{SecureRandom.hex(4)}@example.com", password: "Password",
                          password_confirmation: "Password")
    @editor = User.create!(email: "dl-editor-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @viewer = User.create!(email: "dl-viewer-#{SecureRandom.hex(4)}@example.com", password: "Password",
                           password_confirmation: "Password")
    @page_editor = User.create!(email: "dl-page-#{SecureRandom.hex(4)}@example.com", password: "Password",
                                password_confirmation: "Password")

    Current.actor = @owner
    @workspace = workspace_recording("Counted Studio #{SecureRandom.hex(3)}")
    @other = workspace_recording("Other Studio #{SecureRandom.hex(3)}")
    @page = child_recording(Page.create!(title: "Visible brief #{SecureRandom.hex(3)}"), @workspace)
    @press_kit = child_recording(PressKit.create!(name: "Hidden kit #{SecureRandom.hex(3)}"), @workspace)
    grant_role!(@workspace, @editor, :edit)
    grant_role!(@workspace, @viewer, :view)
    grant_role!(@page, @page_editor, :edit)

    @page_count = 2
    @kit_count = 6
    @workspace_count = 1
    @other_count = 4
    @page_count.times { |index| log!(@page, index.days.ago) }
    @kit_count.times { |index| log!(@press_kit, index.days.ago) }
    log!(@workspace, 3.days.ago)
    log!(@workspace, 80.days.ago)
    @other_count.times { |index| log!(@other, index.days.ago) }
  end

  teardown do
    Current.actor = nil
  end

  test "widgets on a stats surface count only the access recording subtree" do
    sign_in @editor

    get stats_section_path(@workspace)

    assert_response :success
    assert_select "h1", text: "Downloads"

    get stats_widget_path("downloads.recent", @workspace)

    assert_response :success
    assert_includes response.body, "Recent downloads"
    assert_includes response.body, ">#{subtree_recent_count}<"
    assert_includes response.body, "/stats/screens/download_logs_rollup"
    assert_includes response.body, "recording_id=#{@workspace.id}"
    refute_includes response.body, "/admin/screens/"
    refute_includes response.body, @other.recordable.name

    get stats_widget_path("downloads.total", @workspace)

    assert_response :success
    assert_includes response.body, "Total downloads"
    assert_includes response.body, ">#{subtree_all_time_count}<"
    assert_includes response.body, "period=all_time"
    refute_includes response.body, ">#{RecordingStudioDownloadable::DownloadLog.count}<"

    get stats_widget_path("downloads.top_items", @workspace)

    assert_response :success
    assert_includes response.body, @press_kit.name
    assert_includes response.body, @page.name
    assert_includes response.body, ">#{@kit_count}<"
    refute_includes response.body, @other.recordable.name
  end

  test "the same widgets on a descendant recording stay inside that recording" do
    sign_in @editor

    get stats_section_path(@page)
    assert_response :success

    get stats_widget_path("downloads.recent", @page)

    assert_response :success
    assert_includes response.body, ">#{@page_count}<"
    assert_includes response.body, "recording_id=#{@page.id}"
    refute_includes response.body, ">#{subtree_recent_count}<"
    refute_includes response.body, @press_kit.name

    get stats_widget_path("downloads.top_items", @page)

    assert_response :success
    assert_includes response.body, @page.name
    refute_includes response.body, @press_kit.name
    refute_includes response.body, @other.recordable.name
  end

  test "a person without view_logs sees no download data" do
    sign_in @viewer
    refute RecordingStudioDownloadable::Authorization.view_logs_allowed?(actor: @viewer, recording: @workspace)

    get stats_widget_path("downloads.recent", @workspace)

    assert_response :success
    assert_includes response.body, ">0<"
    refute_includes response.body, ">#{subtree_recent_count}<"
    refute_includes response.body, @press_kit.name
    refute_includes response.body, "download_logs_rollup"

    get stats_widget_path("downloads.total", @workspace)

    assert_response :success
    assert_includes response.body, ">0<"
    refute_includes response.body, ">#{subtree_all_time_count}<"

    get stats_widget_path("downloads.top_items", @workspace)

    assert_response :success
    refute_includes response.body, @press_kit.name
    refute_includes response.body, @page.name
    refute_includes response.body, @workspace.name
  end

  test "top items omit a recording the actor cannot view" do
    refute RecordingStudioAccessible.authorized?(actor: @page_editor, recording: @press_kit, role: :view)
    assert_operator @kit_count, :>, @page_count
    sign_in @page_editor

    get stats_section_path(@page)
    assert_response :success

    get stats_widget_path("downloads.top_items", @page)

    assert_response :success
    assert_includes response.body, @page.name
    refute_includes response.body, @press_kit.name
    refute_includes response.body, ">#{@kit_count}<"

    get stats_widget_path("downloads.recent", @workspace)
    assert_response :forbidden
  end

  test "history on the stats surface opens for the access recording" do
    sign_in @editor

    get recording_studio_admin_stats.screen_path("download_logs_rollup", recording_id: @page.id)

    assert_response :success
    assert_select "h1", text: "Downloads"
    assert_includes response.body, @page.name
    refute_includes response.body, @press_kit.name
  end

  private

  def workspace_recording(name)
    workspace = Workspace.create!(name: name)
    recording = RecordingStudio.create_root_recording!(workspace, actor: @owner)
    RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: @owner)
    recording
  end

  def child_recording(recordable, parent)
    RecordingStudio.record!(
      action: "created",
      recordable: recordable,
      root_recording: parent.root_recording || parent,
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

  def log!(recording, occurred_at)
    RecordingStudioDownloadable::DownloadLog.record!(
      recording: recording,
      action: "items.download",
      export_scope: "public",
      actor: @owner,
      occurred_at: occurred_at
    )
  end

  def subtree_recent_count
    @page_count + @kit_count + @workspace_count
  end

  def subtree_all_time_count
    subtree_recent_count + 1
  end

  def stats_section_path(recording)
    recording_studio_admin_stats.section_path("downloads", recording_id: recording.id)
  end

  def stats_widget_path(key, recording)
    recording_studio_admin_stats.section_widget_path("downloads", key, recording_id: recording.id)
  end
end
