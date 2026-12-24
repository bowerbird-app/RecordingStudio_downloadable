# frozen_string_literal: true

require "test_helper"

class DownloadNotificationTypesTest < Minitest::Test
  Download = Struct.new(:action, keyword_init: true)
  Item = Struct.new(:recordable_type, keyword_init: true)

  def setup
    @configuration = RecordingStudioDownloadable::Configuration.new
  end

  def test_defaults_keep_the_generic_fallback
    assert_equal true, @configuration.register_fallback_notification_type
    assert_empty @configuration.download_notification_types
    assert_equal :downloadable_downloaded, resolve("Page", "pages.download")
  end

  def test_separate_callers_register_without_overwriting_each_other
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @configuration.register_download_notification_type(:folder_downloaded, recordable_type: "Folder")

    assert_equal :page_downloaded, resolve("Page", "pages.download")
    assert_equal :folder_downloaded, resolve("Folder", "folders.download")
    assert_equal :downloadable_downloaded, resolve("Document", "documents.download")
  end

  def test_recordable_type_matching_accepts_a_class_or_a_name
    page_class = Class.new
    page_class.define_singleton_method(:name) { "Page" }
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: page_class)

    assert_equal :page_downloaded, resolve("Page", "pages.download")
    assert_equal :downloadable_downloaded, resolve("Folder", "folders.download")
  end

  def test_download_action_matching_is_independent_of_recordable_type
    @configuration.register_download_notification_type(:asset_downloaded, action: :"assets.download")

    assert_equal :asset_downloaded, resolve("Page", "assets.download")
    assert_equal :asset_downloaded, resolve("Folder", "assets.download")
    assert_equal :downloadable_downloaded, resolve("Page", "pages.download")
  end

  def test_type_and_action_together_beat_a_broader_mapping
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @configuration.register_download_notification_type(:asset_downloaded, action: :"assets.download")
    @configuration.register_download_notification_type(
      :page_asset_downloaded,
      recordable_type: "Page",
      action: :"assets.download"
    )

    assert_equal :page_asset_downloaded, resolve("Page", "assets.download")
    assert_equal :page_downloaded, resolve("Page", "pages.download")
    assert_equal :asset_downloaded, resolve("Folder", "assets.download")
  end

  def test_recordable_type_beats_download_action_when_both_match
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @configuration.register_download_notification_type(:asset_downloaded, action: :"assets.download")

    assert_equal :page_downloaded, resolve("Page", "assets.download")
  end

  def test_registering_the_same_key_again_replaces_the_mapping
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")
    @configuration.register_download_notification_type(:asset_downloaded, recordable_type: "Page")

    assert_equal 1, @configuration.download_notification_types.size
    assert_equal :asset_downloaded, resolve("Page", "pages.download")
  end

  def test_a_matcher_that_returns_nil_falls_through
    @configuration.register_download_notification_type(
      ->(download_log:, **) { download_log.action == "assets.download" ? :asset_downloaded : nil },
      recordable_type: "Page"
    )

    assert_equal :asset_downloaded, resolve("Page", "assets.download")
    assert_equal :downloadable_downloaded, resolve("Page", "pages.download")
  end

  def test_fallback_opt_out_leaves_unmapped_downloads_untyped
    @configuration.register_fallback_notification_type = false
    @configuration.register_download_notification_type(:page_downloaded, recordable_type: "Page")

    assert_equal :page_downloaded, resolve("Page", "pages.download")
    assert_nil resolve("Folder", "folders.download")
  end

  def test_registration_requires_a_type_and_a_matcher
    assert_raises(ArgumentError) { @configuration.register_download_notification_type(nil, recordable_type: "Page") }
    assert_raises(ArgumentError) { @configuration.register_download_notification_type(:page_downloaded) }
    assert_raises(ArgumentError) do
      @configuration.register_download_notification_type(:page_downloaded, recordable_type: "page")
    end
  end

  private

  def resolve(recordable_type, action)
    @configuration.notification_type_for(
      download_log: Download.new(action: action),
      recording: Item.new(recordable_type: recordable_type)
    )
  end
end
