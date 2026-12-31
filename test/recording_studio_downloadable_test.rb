# frozen_string_literal: true

require "test_helper"

class RecordingStudioDownloadableTest < Minitest::Test
  def test_version_matches_release
    assert_equal "0.21.0", ::RecordingStudioDownloadable::VERSION
  end

  def test_engine_exists
    assert_kind_of Class, ::RecordingStudioDownloadable::Engine
  end

  def test_gemspec_requires_recording_studio_7
    gemspec = File.read(File.expand_path("../recording_studio_downloadable.gemspec", __dir__))

    assert_includes gemspec, 'spec.add_dependency "recording_studio", ">= 7.9.1", "< 8.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_accessible", ">= 0.44.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_attachable", ">= 0.28.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_cache", ">= 0.5"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_logs", ">= 0.8.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_metrics", ">= 0.9.0"'
    refute_includes gemspec, '"recording_studio_cache", "~>"'
    refute_includes gemspec, '"recording_studio_logs", ">= 0.8.0", "<'
    assert_includes gemspec, 'spec.add_dependency "rubyzip"'
  end

  def test_gemspec_excludes_cursor_config
    spec = Gem::Specification.load(File.expand_path("../recording_studio_downloadable.gemspec", __dir__))
    cursor_files = spec.files.select { |path| path == ".cursor" || path.split("/").include?(".cursor") }

    assert_empty cursor_files, "gemspec must not package .cursor/ (got #{cursor_files.inspect})"
  end

  def test_cursor_environment_is_repo_managed_without_snapshot
    path = File.expand_path("../.cursor/environment.json", __dir__)
    json = JSON.parse(File.read(path))

    assert_equal "recording-studio-downloadable", json["name"]
    assert_equal ".cursor/install.sh", json["install"]
    assert_equal ".cursor/start.sh", json["start"]
    refute json.key?("snapshot"), "snapshot pins a Personal build and skips install"
    refute json.key?("agentCanUpdateSnapshot")
  end

  def test_cursor_install_still_fetches_skills
    install_script = File.read(File.expand_path("../.cursor/install.sh", __dir__))

    assert_includes install_script, "fetch-skills.sh"
  end

  def test_dummy_gemfile_pins_verified_github_tags
    gemfile = File.read(File.expand_path("dummy/Gemfile", __dir__))

    root_gemfile = File.read(File.expand_path("../Gemfile", __dir__))
    [
      ["recording_studio", "~> 7.17", "RecordingStudio", "v7.17.0"],
      ["recording_studio_accessible", "~> 0.71", "RecordingStudio_accessible", "v0.71.0"],
      ["recording_studio_attachable", "~> 0.50", "RecordingStudio_attachable", "v0.50.0"],
      ["recording_studio_cache", "~> 0.11", "RecordingStudio_cache", "v0.11.0"],
      ["recording_studio_logs", "~> 0.10", "RecordingStudio_logs", "v0.10.0"],
      ["recording_studio_metrics", "~> 0.12", "RecordingStudio_metrics", "v0.12.0"],
      ["recording_studio_trashable", "~> 1.4", "RecordingStudio_trashable", "v1.4.0", true],
      ["recording_studio_api", "~> 1.34", "RecordingStudio_api", "v1.34.0", true],
      ["recording_studio_mcp", "~> 0.58", "RecordingStudio_MCP", "v0.58.0", true],
      ["recording_studio_oauth", "~> 0.30", "RecordingStudio_Oauth", "v0.30.0", true],
      ["recording_studio_site_settings", "~> 0.7", "RecordingStudio_site_settings", "v0.7.1", true],
      ["recording_studio_admin", "~> 2.35", "RecordingStudio_admin", "v2.35.0", true],
      ["recording_studio_orderable", "~> 0.13", "RecordingStudio_orderable", "v0.13.0", true],
      ["recording_studio_icons", "~> 0.6", "RecordingStudio_icons", "v0.6.0", true],
      ["recording_studio_moveable", "~> 6.2", "RecordingStudio_moveable", "v6.2.0", true],
      ["recording_studio_notifications", "~> 0.33", "RecordingStudio_notifications", "v0.33.0", true],
      ["flat_pack", "~> 0.5", "flatpack", "v0.5.42"]
    ].each do |gem_name, constraint, repo, tag, require_false|
      assert_github_pin(root_gemfile, gem: gem_name, constraint: constraint, repo: repo, tag: tag,
                                      require_false: require_false)
    end
    [
      ["recording_studio", "~> 7.17", "RecordingStudio", "v7.17.0"],
      ["recording_studio_accessible", "~> 0.71", "RecordingStudio_accessible", "v0.71.0"],
      ["recording_studio_attachable", "~> 0.50", "RecordingStudio_attachable", "v0.50.0"],
      ["recording_studio_cache", "~> 0.11", "RecordingStudio_cache", "v0.11.0"],
      ["recording_studio_logs", "~> 0.10", "RecordingStudio_logs", "v0.10.0"],
      ["recording_studio_root_switchable", "~> 0.23", "RecordingStudio_root_switchable", "v0.23.0"],
      ["recording_studio_metrics", "~> 0.12", "RecordingStudio_metrics", "v0.12.0"],
      ["recording_studio_admin", "~> 2.35", "RecordingStudio_admin", "v2.35.0"],
      ["recording_studio_orderable", "~> 0.13", "RecordingStudio_orderable", "v0.13.0"],
      ["recording_studio_api", "~> 1.34", "RecordingStudio_api", "v1.34.0"],
      ["recording_studio_mcp", "~> 0.58", "RecordingStudio_MCP", "v0.58.0"],
      ["recording_studio_oauth", "~> 0.30", "RecordingStudio_Oauth", "v0.30.0"],
      ["recording_studio_site_settings", "~> 0.7", "RecordingStudio_site_settings", "v0.7.1"],
      ["recording_studio_moveable", "~> 6.2", "RecordingStudio_moveable", "v6.2.0"],
      ["recording_studio_icons", "~> 0.6", "RecordingStudio_icons", "v0.6.0"],
      ["recording_studio_notifications", "~> 0.33", "RecordingStudio_notifications", "v0.33.0"],
      ["recording_studio_trashable", "~> 1.4", "RecordingStudio_trashable", "v1.4.0", true],
      ["flat_pack", "~> 0.5", "flatpack", "v0.5.42"]
    ].each do |gem_name, constraint, repo, tag, require_false|
      assert_github_pin(gemfile, gem: gem_name, constraint: constraint, repo: repo, tag: tag,
                                 require_false: require_false)
    end
    refute_includes gemfile, 'tag: "v6.7.0"'
    refute_includes gemfile, "recording_studio/v3.0.0"
    refute_includes gemfile, 'tag: "v4.5.0"'
    refute_includes gemfile, 'tag: "v4.4.0"'
    refute_includes gemfile, 'tag: "v4.3.0"'
    refute_includes gemfile, 'tag: "v0.22.0"'
    refute_includes gemfile, 'tag: "v0.11.1"'
    refute_includes gemfile, 'tag: "v0.6.3"'
    refute_includes gemfile, 'tag: "v0.6.1"'
    refute_includes gemfile, 'tag: "v0.5.1"'
    refute_includes gemfile, 'tag: "v0.21.4"'
    refute_includes gemfile, 'tag: "v4.1.0"'
    refute_includes gemfile, 'tag: "v0.1.356"'
    refute_includes gemfile, 'tag: "v0.1.341"'
    refute_includes gemfile, 'tag: "v0.9.1"'
    refute_includes gemfile, 'tag: "v0.4.3"'
    refute_includes gemfile, 'tag: "v0.1.198"'
    refute_includes gemfile, 'tag: "v0.1.177"'
    refute_includes gemfile, 'tag: "v0.1.133"'
    refute_includes gemfile, 'tag: "0.3.1"'
  end

  def test_dummy_schema_includes_accessible_depends_on_recording_id
    schema = File.read(File.expand_path("dummy/db/schema.rb", __dir__))
    migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20260911024811_add_depends_on_recording_id_to_recording_studio_accesses.rb",
        __dir__
      )
    )

    assert_includes schema, 't.uuid "depends_on_recording_id"'
    assert_includes schema, "index_recording_studio_accesses_on_depends_on_recording_id"
    assert_includes migration, "add_column :recording_studio_accesses, :depends_on_recording_id, :uuid"
    assert_includes schema, 'create_table "recording_studio_access_invitations"'
    assert_includes schema, "idx_rs_access_invitations_token_digest"
    assert_includes schema, 't.string "action"'
    assert_includes schema, 't.string "export_scope"'
    assert_includes schema, "idx_rs_downloadable_packages_identity"
    assert_includes schema, 't.jsonb "metadata", default: {}, null: false'
    assert_includes schema, 't.uuid "root_recording_id"'
    assert_includes schema, "index_rs_events_on_root_and_timeline"
    assert_includes schema, "index_rs_events_on_impersonator_and_occurred_at"
    events_migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20261114090000_add_root_recording_id_to_recording_studio_events.recording_studio.rb",
        __dir__
      )
    )
    assert_includes events_migration, "add_column :recording_studio_events, :root_recording_id, :uuid"
    assert_includes events_migration, "change_column_null :recording_studio_events, :root_recording_id, false"
    refute_includes schema, "recording_studio_downloadable_download_day_summaries"
    assert_includes schema, 'create_table "recording_studio_logs_aggregation_runs"'
    assert_includes schema, 'create_table "recording_studio_logs_maintenance_runs"'
    metadata_migration = File.read(
      File.expand_path(
        "../db/migrate/20261015000004_add_metadata_to_recording_studio_downloadable_download_logs.rb",
        __dir__
      )
    )
    assert_includes metadata_migration, "add_column :recording_studio_downloadable_download_logs, :metadata, :jsonb"
    refute_includes metadata_migration, "gin"
    root_migration = File.read(
      File.expand_path(
        "../db/migrate/20261021000005_add_root_recording_id_to_recording_studio_downloadable_download_logs.rb",
        __dir__
      )
    )
    assert_includes root_migration, "RecordingStudioLogs::Cutover.add_root_column"
    assert_includes root_migration, "RecordingStudioLogs::Cutover.backfill_root"
    refute_includes root_migration, "PARTITION BY"
    assert_includes schema, 'create_table "recording_studio_access_constraints"'
    assert_includes schema, 'create_table "recording_studio_access_rules"'
    assert_includes schema, 'create_table "recording_studio_access_requests"'
    assert_includes schema, 't.datetime "purge_at"'
    assert_includes schema, 't.boolean "trash_root"'
    invitation_migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20261001000011_create_recording_studio_access_invitations.rb",
        __dir__
      )
    )
    assert_includes invitation_migration, "create_table :recording_studio_access_invitations"
  end

  def test_dummy_schema_includes_attachable_libraries_and_placements
    schema = File.read(File.expand_path("dummy/db/schema.rb", __dir__))
    libraries_migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20261009020000_create_recording_studio_attachable_libraries.rb",
        __dir__
      )
    )
    placements_migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20261009020001_create_recording_studio_attachable_placements.rb",
        __dir__
      )
    )

    assert_includes schema, 'create_table "recording_studio_attachable_libraries"'
    assert_includes schema, 'create_table "recording_studio_attachable_placements"'
    assert_includes schema, 't.string "key", default: "default", null: false'
    assert_includes schema, 't.uuid "attachment_recording_id", null: false'
    assert_includes libraries_migration, "create_table :recording_studio_attachable_libraries"
    assert_includes placements_migration, "create_table :recording_studio_attachable_placements"
  end

  def test_template_does_not_ship_copied_core_hooks_or_base_service
    refute File.exist?(File.expand_path("../lib/recording_studio_downloadable/hooks.rb", __dir__))
    refute File.exist?(File.expand_path("../lib/recording_studio_downloadable/services/base_service.rb", __dir__))
    refute File.exist?(File.expand_path("../lib/recording_studio_downloadable/services/example_service.rb", __dir__))
  end

  def test_downloadable_capability_wraps_include_for_and_is_not_enabled_globally
    source = File.read(File.expand_path("../lib/recording_studio/capabilities/downloadable.rb", __dir__))

    assert_includes source, "RecordingStudio::Capabilities.include_for(:downloadable, **options.compact)"
    refute_includes source, "enable_capability"
    refute_includes source, "set_capability_options"
    refute RecordingStudio.capability_enabled?(:downloadable, for: "Folder")
  end

  def test_dummy_app_uses_flat_pack_sidebar_layout
    application_controller_path = File.expand_path("dummy/app/controllers/application_controller.rb", __dir__)
    controller_source = File.read(application_controller_path)
    sidebar_layout = File.read(File.expand_path("dummy/app/views/layouts/flat_pack_sidebar.html.erb", __dir__))
    sidebar = File.read(File.expand_path("dummy/app/views/layouts/flat_pack/_sidebar.html.erb", __dir__))

    assert_includes controller_source, "recording_studio_layout { application_layout }"
    assert_includes controller_source, "devise_controller? ? \"application\""
    assert_includes controller_source, '"flat_pack_sidebar"'
    assert_includes sidebar_layout, "FlatPack::SidebarLayout::Component"
    assert_includes sidebar_layout, 'storage_key: "flat-pack-sidebar-layout"'
    assert_includes sidebar, "main_app.docs_install_path"
    assert_includes sidebar, "main_app.docs_methods_path"
    assert_includes sidebar, "main_app.pages_path"
    assert_includes sidebar, "main_app.root_path"
  end

  def test_dummy_pins_downloadable_package_stimulus_controller
    importmap = File.read(File.expand_path("dummy/config/importmap.rb", __dir__))
    index = File.read(File.expand_path("dummy/app/javascript/controllers/index.js", __dir__))
    controller = File.read(
      File.expand_path("../app/javascript/controllers/recording_studio_downloadable/package_controller.js", __dir__)
    )

    assert_includes importmap, "controllers/recording_studio_downloadable"
    assert_includes index, 'lazyLoadControllersFrom("controllers", application)'
    refute_includes index, 'lazyLoadControllersFrom("controllers/recording_studio_attachable"'
    refute_includes index, 'lazyLoadControllersFrom("controllers/recording_studio_downloadable"'
    refute_includes index, 'lazyLoadControllersFrom("controllers/recording_studio_admin"'
    assert_includes controller, "package/status"
    assert_includes controller, "triggerDownload"
    assert_includes controller, "canGenerate"
    assert_includes controller, "continuation_url"
    assert_includes controller, "recording-studio-downloadable:download-gate"
    assert_includes controller, "defaultPrevented"
    assert_includes controller, "window.top.location.assign"
    assert_includes controller, "data-downloadable-progress"
    assert_includes controller, "data-downloadable-started"
    assert_includes controller, "data-downloadable-progress-label"
    assert_includes controller, 'missing: [20, "Fetching your files…"]'
    assert_includes controller, 'pending: [35, "Boxing them up…"]'
    assert_includes controller, 'processing: [70, "Adding some bubble wrap…"]'
    assert_includes controller, 'ready: [100, "Writing you a sentimental note…"]'
    refute_includes controller, "data-downloadable-progress-ready"
    refute_includes controller, "Getting your files together."
    refute_includes controller, '"Preparing"'
    refute_includes controller, '"Ready."'
    assert_includes controller, "showProgress"
  end

  def test_packages_show_redirects_to_signed_blob_url_instead_of_buffering
    controller = File.expand_path("../app/controllers/recording_studio_downloadable/packages_controller.rb", __dir__)
    source = File.read(controller)

    assert_includes source, "blob.url("
    assert_includes source, "expires_in: archive_url_expires_in"
    assert_includes source, "SIGNED_URL_EXPIRES_IN"
    assert_includes source, "enqueue_generation_if_needed!"
    refute_includes source, "blob.download"
    refute_includes source, "send_data"
  end

  def test_dummy_login_layout_keeps_flatpack_assets_without_tight_main_offset
    application_layout = File.read(File.expand_path("dummy/app/views/layouts/application.html.erb", __dir__))

    assert_includes application_layout, '<html data-theme="rounded">'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/variables"'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/application"'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/rich_text"'
    assert_includes application_layout, "javascript_importmap_tags"
    assert_includes application_layout, "min-h-screen"
    refute_includes application_layout, "mt-28"
    refute_includes application_layout, "flat_pack_sidebar"
  end

  def test_dummy_tailwind_keeps_flatpack_theme_selection_in_flatpack
    tailwind_source = File.read(File.expand_path("dummy/app/assets/tailwind/application.css", __dir__))

    assert_includes tailwind_source, "../../../vendor/engines/flat_pack/app/components"
    assert_includes tailwind_source, "../../../vendor/engines/recording_studio/app/views"
    refute_includes tailwind_source, "vendor/bundle/**/flatpack/app/components"
    refute_includes tailwind_source, "recordingstudio-*"
    refute_includes tailwind_source, "@theme"
    refute_includes tailwind_source, ":root {"
    refute_includes tailwind_source, "--color-fp-primary"

    head_partial = File.read(
      File.expand_path("dummy/app/views/recording_studio/_default_layout_head.html.erb", __dir__)
    )
    assert_includes head_partial, 'stylesheet_link_tag "flat_pack/application"'

    rake_task = File.read(File.expand_path("dummy/lib/tasks/tailwindcss.rake", __dir__))
    assert_includes rake_task, "FlatPack::Engine.root"
    assert_includes rake_task, "RecordingStudio::Engine.root"
    assert_includes rake_task, "tailwindcss:link_engine_sources"
  end

  def test_recording_studio_keeps_strict_recordable_declarations_enabled
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "config.require_recordable_declarations = true"
    assert_includes initializer_source, "config.authorize_write = lambda { |**|"
    refute_includes initializer_source, "allow_unauthorized_writes"
    assert_includes(
      initializer_source,
      "config.recordable_types = ["
    )
    assert_includes initializer_source, '"PressKit"'
    assert_includes initializer_source, '"Workspace"'
    assert_includes initializer_source, '"Folder"'
    assert_includes initializer_source, '"Page"'
    assert_includes initializer_source, '"RecordingStudioAttachable::Attachment"'
    assert_includes initializer_source, '"AdminRoot"'
    assert_includes initializer_source, '"RecordingStudio::Access"'
    assert_includes initializer_source, '"RecordingStudioApi::ApiClient"'
    refute_includes initializer_source, '"RecordingStudioAttachable::Library"'
    refute_includes initializer_source, '"RecordingStudioAttachable::Placement"'
    assert_includes initializer_source, '"RecordingStudio::AccessConstraint"'
    assert_includes initializer_source, '"RecordingStudio::AccessRule"'
    refute_includes initializer_source, "config.include_children"
    refute_includes initializer_source, "config.features."
    refute_includes initializer_source, "v3"
  end

  def test_dummy_readme_explains_dummy_app_purpose
    readme_path = File.expand_path("dummy/README.md", __dir__)
    readme_source = File.read(readme_path)

    assert_includes readme_source, "This Rails app exists to validate the Recording Studio addon template"
    assert_includes readme_source, "/recording_studio"
    assert_includes readme_source, "redirects to `/`"
    assert_includes readme_source, "flat_pack_sidebar"
    assert_includes readme_source, "DUMMY_ACTIVE_STORAGE_SERVICE"
    assert_includes readme_source, "DUMMY_AWS_ACCESS_KEY_ID"
    assert_includes readme_source, "/press_kits"
  end

  def test_dummy_storage_yml_wires_r2_from_env_without_secrets
    storage = File.read(File.expand_path("dummy/config/storage.yml", __dir__))

    assert_includes storage, "cloudflare_r2:"
    assert_includes storage, "ENV[\"DUMMY_AWS_ACCESS_KEY_ID\"]"
    assert_includes storage, "ENV[\"DUMMY_AWS_SECRET_ACCESS_KEY\"]"
    assert_includes storage, "force_path_style: true"
    refute_includes storage, "AKIA"
    refute_includes storage, "cfut"
  end

  def test_product_readme_is_the_template_guide
    readme = File.read(File.expand_path("../README.md", __dir__))

    assert_includes readme, "RecordingStudio"
    assert_includes readme, "dummy GitHub tag `v7.17.0`"
    assert_includes readme, 'RecordingStudio.register_gate("downloadable.stats"'
    assert_includes readme, "RecordingStudioStripe::Billing.for_recording(recording).unlocked?(:download_stats)"
    assert_includes readme, "dummy GitHub tag `v0.5.42`"
    assert_includes readme, "dummy GitHub tag `v0.71.0`"
    assert_includes readme, "dummy GitHub tag `v1.4.0`"
    assert_includes readme, "dummy GitHub tag `v0.23.0`"
    assert_includes readme, "dummy GitHub tag `v0.11.0`"
    assert_includes readme, "Attachable `v0.50.0`"
    assert_includes readme, "dummy GitHub tag `v0.10.0`"
    assert_includes readme, "dummy GitHub tag `v0.12.0`"
    assert_includes readme, "Cache dummy GitHub tag `v0.11.0`"
    assert_includes readme, "dummy GitHub tag `v1.34.0`"
    assert_includes readme, "dummy GitHub tag `v0.58.0`"
    assert_includes readme, "download_press_kit"
    assert_includes readme, "~> 0.58"
    assert_includes readme, "Moveable `v6.2.0`"
    assert_includes readme, "Icons `v0.6.0`"
    refute_includes readme, "dummy GitHub tag `v4.5.0`"
    refute_includes readme, "dummy GitHub tag `v4.4.0`"
    refute_includes readme, "dummy GitHub tag `v4.3.0`"
    refute_includes readme, "dummy GitHub tag `v0.22.0`"
    refute_includes readme, "dummy GitHub tag `v0.5.1`"
    refute_includes readme, "dummy GitHub tag `v0.6.3`"
    refute_includes readme, "dummy GitHub tag `v0.6.1`"
    refute_includes readme, "dummy GitHub tag `v0.1.341`"
    refute_includes readme, "dummy GitHub tag `v0.21.4`"
    refute_includes readme, "Accessible dummy GitHub tag `v0.17.0`"
    refute_includes readme, "Accessible dummy GitHub tag `v0.15.0`"
    refute_includes readme, "Attachable `v0.13.0`"
    refute_includes readme, "v0.1.198"
    refute_includes readme, "v0.11.1"
    refute_includes readme, "v0.1.177"
    refute_includes readme, "v0.9.1"
    refute_includes readme, "Cache to `v0.5.0`"
    refute_includes readme, "v0.4.3"
    refute_includes readme, "v0.1.133"
    refute_includes readme, "v3 declarations"
    refute_includes readme, "RecordingStudio v3"
    refute_includes readme, "ExampleService"
    refute_includes readme, "recording_studio/v3.0.0"
    assert_includes readme, "blob.url"
    assert_includes readme, "does not call `blob.download`"
    assert_includes readme, "source: :manifest"
    assert_includes readme, "downloadable_manifest"
    assert_includes readme, "authorized_action?"
    assert_includes readme, "action_audiences"
    assert_includes readme, "bearer link"
    assert_includes readme, "downloadable_generate!(action:, export_scope:"
    refute_includes readme, "RecordingStudioDownloadable.download!"
    assert_includes readme, "builds or queues the ZIP and returns package status"
    assert_includes readme, "It does not return a download URL"
    assert_includes readme, "capability_actions"
    assert_includes readme, "downloadable_invalidate!"
    assert_includes readme, "published.recording_studio_publishable"
    assert_includes readme, "unpublished.recording_studio_publishable"
    assert_includes readme, "recording_studio_downloadable_download_logs"
    assert_includes readme, "downloadable.view_logs"
    assert_includes readme, "scope=subtree"
    assert_includes readme, "recordable_type"
    assert_includes readme, "register_access_denied_component"
    assert_includes readme, "register_download_gate"
    assert_includes readme, "continuation_url"
    assert_includes readme, "metadata_for"
    assert_includes readme, "[a-z0-9_]{1,40}"
    assert_includes readme, "MetricsRegistration.context_for"
    assert_includes readme, "recording_studio_logs:migrations"
    assert_includes readme, "Logs dummy GitHub tag `v0.10.0`"
    assert_includes readme, ">= 0.8.0"
    assert_includes readme, "ImageArchivesController"
    refute_includes readme, "Non-granted actors never enqueue"
  end

  def test_dummy_home_page_uses_demo_title_only
    view_path = File.expand_path("dummy/app/views/home/index.html.erb", __dir__)
    view_source = File.read(view_path)

    assert_includes view_source, 'title: "Downloadable Demo"'
    assert_includes view_source, "recording_studio_downloadable_button"
    assert_includes view_source, "press_kits_path"
    assert_includes view_source, "FlatPack::Card::Component"
    assert_includes view_source, "dummy_page_nav"
    refute_includes view_source, 'title: "Demo"'
    refute_includes view_source, "FlatPack::Breadcrumb::Component"
  end

  def test_dummy_docs_pages_use_minimal_flatpack_documentation_components
    docs_view_paths = Dir[File.expand_path("dummy/app/views/docs/*.html.erb", __dir__)].reject do |view_path|
      File.basename(view_path).start_with?("_")
    end
    refute_empty docs_view_paths

    docs_view_paths.each do |view_path|
      view_source = File.read(view_path)

      assert_includes view_source, "dummy_page_nav"
      assert_includes view_source, "subtitle:"
      refute_includes view_source, "FlatPack::PageTitle::Component"
      refute_includes view_source, "variant: :h1"
      refute_includes view_source, "FlatPack::Card::Component"
      refute_includes view_source, "FlatPack::Breadcrumb::Component"
    end

    methods_view = File.read(File.expand_path("dummy/app/views/docs/methods.html.erb", __dir__))
    assert_includes methods_view, "FlatPack::SectionTitle::Component"
    assert_includes methods_view, "FlatPack::CodeBlock::Component"

    gem_views_view = File.read(File.expand_path("dummy/app/views/docs/gem_views.html.erb", __dir__))
    assert_includes gem_views_view, "FlatPack::Table::Component"
    refute_includes gem_views_view, "FlatPack::List::Component"

    recordable_types_view = File.read(File.expand_path("dummy/app/views/docs/recordable_types.html.erb", __dir__))
    assert_includes recordable_types_view, "FlatPack::List::Component"
    refute_includes recordable_types_view, "v3 parent/root"

    recordings_tree_view = File.read(File.expand_path("dummy/app/views/docs/recordings_tree.html.erb", __dir__))
    assert_includes recordings_tree_view, "FlatPack::Tree::Component"
    refute_includes recordings_tree_view, "Current structure"
    refute_includes recordings_tree_view, "This tree is generated from RecordingStudio::Recording records"
  end

  def test_dummy_recordings_tree_view_omits_structure_section_copy
    recordings_tree_view = File.read(File.expand_path("dummy/app/views/docs/recordings_tree.html.erb", __dir__))

    assert_includes recordings_tree_view, 'title: "Recordings tree"'
    assert_includes recordings_tree_view, "FlatPack::Tree::Component"
    recording_tree_partial = File.read(File.expand_path("dummy/app/views/docs/_recording_tree_node.html.erb", __dir__))
    assert_includes recording_tree_partial, "parent_builder.node"
    refute_includes recordings_tree_view, "Current structure"
    refute_includes recordings_tree_view, "This tree is generated from RecordingStudio::Recording records"
  end

  def assert_github_pin(source, **pin)
    pieces = [
      %(gem "#{pin.fetch(:gem)}",),
      %("#{pin.fetch(:constraint)}",),
      %(github: "bowerbird-app/#{pin.fetch(:repo)}",),
      %(tag: "#{pin.fetch(:tag)}")
    ]
    pieces << ", require: false" if pin[:require_false]
    pattern = pieces.map { |piece| Regexp.escape(piece) }.join('\s*')

    assert_match(/#{pattern}/, source)
  end

  def test_engine_does_not_ship_a_home_view
    view_path = File.expand_path("../app/views/recording_studio_downloadable/home/index.html.erb", __dir__)

    refute File.exist?(view_path)
  end
end
