# frozen_string_literal: true

require "bundler/gem_tasks"
require "rake/testtask"

DUMMY_TEST_FILES = [
  File.expand_path("test/controllers/docs_controller_test.rb", __dir__),
  File.expand_path("test/recording_studio_declarations_test.rb", __dir__),
  File.expand_path("test/file_discovery_test.rb", __dir__),
  File.expand_path("test/manifest_source_test.rb", __dir__),
  File.expand_path("test/package_lifecycle_test.rb", __dir__),
  File.expand_path("test/packages_controller_test.rb", __dir__),
  File.expand_path("test/helpers/downloadable_button_helper_test.rb", __dir__),
  File.expand_path("test/package_identity_test.rb", __dir__),
  File.expand_path("test/anonymous_generation_test.rb", __dir__),
  File.expand_path("test/invalidation_test.rb", __dir__),
  File.expand_path("test/rate_limit_test.rb", __dir__),
  File.expand_path("test/domain_hook_test.rb", __dir__),
  File.expand_path("test/locales_test.rb", __dir__),
  File.expand_path("test/download_logs_test.rb", __dir__),
  File.expand_path("test/download_gate_test.rb", __dir__),
  File.expand_path("test/download_history_test.rb", __dir__),
  File.expand_path("test/stats_gate_test.rb", __dir__),
  File.expand_path("test/logs_registration_test.rb", __dir__),
  File.expand_path("test/recording_extension_test.rb", __dir__),
  File.expand_path("test/downloadable_api_actions_test.rb", __dir__),
  File.expand_path("test/package_status_cost_test.rb", __dir__),
  File.expand_path("test/download_notifications_test.rb", __dir__),
  File.expand_path("test/download_notification_mapping_delivery_test.rb", __dir__)
].freeze
DUMMY_GEMFILE = File.expand_path("test/dummy/Gemfile", __dir__)
DUMMY_APP_ROOT = File.expand_path("test/dummy", __dir__)
TEST_ROOT = File.expand_path("test", __dir__)
ROOT_TEST_EXCLUSIONS = %w[
  test/controllers/docs_controller_test.rb
  test/dummy/**/*_test.rb
  test/recording_studio_declarations_test.rb
  test/file_discovery_test.rb
  test/manifest_source_test.rb
  test/package_lifecycle_test.rb
  test/packages_controller_test.rb
  test/helpers/downloadable_button_helper_test.rb
  test/package_identity_test.rb
  test/anonymous_generation_test.rb
  test/invalidation_test.rb
  test/rate_limit_test.rb
  test/domain_hook_test.rb
  test/locales_test.rb
  test/download_logs_test.rb
  test/download_gate_test.rb
  test/download_history_test.rb
  test/stats_gate_test.rb
  test/logs_registration_test.rb
  test/recording_extension_test.rb
  test/downloadable_api_actions_test.rb
  test/package_status_cost_test.rb
  test/download_notifications_test.rb
  test/download_notification_mapping_delivery_test.rb
  test/rename_verification_test.rb
].freeze
DUMMY_BUNDLE_CLEARED_ENV = {
  "BUNDLE_APP_CONFIG" => nil,
  "BUNDLE_BIN_PATH" => nil,
  "BUNDLE_GEMFILE" => DUMMY_GEMFILE,
  "BUNDLE_LOCKFILE" => nil,
  "BUNDLER_SETUP" => nil,
  "BUNDLER_VERSION" => nil,
  "RUBYLIB" => nil,
  "RUBYOPT" => nil
}.freeze

def run_command!(env, *command)
  return if Bundler.with_unbundled_env { system(env, *command) }

  raise "Command failed (#{Process.last_status.exitstatus}): #{command.join(' ')}"
end

def dummy_bundle_env
  dummy_bundle_base_env.merge(DUMMY_BUNDLE_CLEARED_ENV).tap do |env|
    env["BUNDLE_PATH"] = ENV["BUNDLE_PATH"] if ENV["BUNDLE_PATH"]
  end
end

def dummy_bundle_base_env
  {
    "BUNDLE_GEMFILE" => DUMMY_GEMFILE,
    "DISABLE_SIMPLECOV" => "true"
  }
end

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.test_files = FileList["test/**/*_test.rb"].exclude(*ROOT_TEST_EXCLUSIONS)
  t.verbose = false
end

namespace :test do
  desc "Run rename verification tests to validate gem naming consistency"
  task :rename_verification do
    ruby "test/rename_verification_test.rb", verbose: true
  end

  desc "Run rename verification tests in verbose mode"
  task :rename_verification_verbose do
    ruby "test/rename_verification_test.rb", "--verbose", verbose: true
  end

  desc "Run dummy app integration tests under the dummy app bundle"
  task :dummy do
    Dir.chdir(DUMMY_APP_ROOT) do
      env = dummy_bundle_env

      run_command!(env.merge("RAILS_ENV" => "test"), "bundle", "exec", "bin/rails", "db:prepare")
      run_command!(env, "bundle", "exec", "bin/rails", "test")
      DUMMY_TEST_FILES.each do |test_file|
        run_command!(env, "bundle", "exec", "ruby", "-I#{TEST_ROOT}", test_file)
      end
    end
  end

  desc "Run gem and dummy app tests"
  task all: %i[test dummy]
end

namespace :app do
  desc "Run all tests for the gem"
  task test: "test:all"
end

namespace :recording_studio do
  desc "Fail when app/controllers hard-code layout \"recording_studio/...\""
  task :check_layouts do
    require "recording_studio/layout"

    roots = [__dir__, File.expand_path("test/dummy", __dir__)]
    paths = roots.flat_map { |root| RecordingStudio::Layout.hardcoded_layout_paths(root) }
    next if paths.empty?

    abort <<~MESSAGE
      Hard-coded Recording Studio layout. Call recording_studio_layout on the controller instead.
      #{paths.join("\n")}
    MESSAGE
  end
end

task default: :test
