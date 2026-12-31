# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in recording_studio_downloadable.gemspec
gemspec

# Private Recording Studio gems are not published to RubyGems.
# flatpack v0.5.42. view_component stays on Flatpack's ">= 4.14", "< 5".
gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"
gem "recording_studio", "~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"
gem "recording_studio_accessible", "~> 0.71", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.71.0"
gem "recording_studio_attachable", "~> 0.50", github: "bowerbird-app/RecordingStudio_attachable", tag: "v0.50.0"
gem "recording_studio_cache", "~> 0.11", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.11.0"
gem "recording_studio_logs", "~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"
# Required by attachable >= 0.14 (not on RubyGems)
gem "recording_studio_metrics", "~> 0.12", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.12.0"
# Required by accessible >= 0.17 (query-only; not on RubyGems)
gem "recording_studio_trashable", "~> 1.4",
    github: "bowerbird-app/RecordingStudio_trashable", tag: "v1.4.0", require: false
# Attachable 0.50 requires Recording Studio API (git-only, with Moveable and Icons).
gem "recording_studio_api", "~> 1.34",
    github: "bowerbird-app/RecordingStudio_api", tag: "v1.34.0", require: false
# Optional at runtime. Named tools need Recording Studio MCP ~> 0.58.
# MCP needs Admin, Oauth, and Site Settings. None of these are required to boot the gem.
gem "recording_studio_admin", "~> 2.35",
    github: "bowerbird-app/RecordingStudio_admin", tag: "v2.35.0", require: false
gem "recording_studio_icons", "~> 0.6", github: "bowerbird-app/RecordingStudio_icons", tag: "v0.6.0", require: false
gem "recording_studio_mcp", "~> 0.58",
    github: "bowerbird-app/RecordingStudio_MCP", tag: "v0.58.0", require: false
gem "recording_studio_moveable", "~> 6.2",
    github: "bowerbird-app/RecordingStudio_moveable", tag: "v6.2.0", require: false
# Optional at runtime. Dummy integration tests load this gem.
gem "recording_studio_notifications", "~> 0.33",
    github: "bowerbird-app/RecordingStudio_notifications", tag: "v0.33.0", require: false
gem "recording_studio_oauth", "~> 0.30",
    github: "bowerbird-app/RecordingStudio_Oauth", tag: "v0.30.0", require: false
# Admin 2.33+ stores home widgets with Orderable.
gem "recording_studio_orderable", "~> 0.13",
    github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0", require: false
gem "recording_studio_site_settings", "~> 0.7",
    github: "bowerbird-app/RecordingStudio_site_settings", tag: "v0.7.1", require: false
gem "redis", "~> 5.3", require: false

gem "devise"
gem "puma", "~> 8.2"
gem "sprockets-rails"

group :development, :test do
  gem "debug"
  gem "minitest-mock"
  gem "simplecov", require: false
end

group :development do
  gem "rubocop", require: false
  gem "rubocop-rails", require: false
end
