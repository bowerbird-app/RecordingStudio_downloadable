# frozen_string_literal: true

require_relative "lib/recording_studio_downloadable/version"

Gem::Specification.new do |spec|
  spec.name        = "recording_studio_downloadable"
  spec.version     = RecordingStudioDownloadable::VERSION
  spec.authors     = ["Bowerbird"]
  spec.homepage    = "https://github.com/bowerbird-app/RecordingStudio_downloadable"
  spec.summary     = "Optional Recording Studio addon for packaging recording files into a ZIP"
  spec.description = "Reusable Recording Studio addon that collects a recording's files from " \
                     "attachments or a host manifest, packages them into a ZIP, and serves the " \
                     "archive through an authorized engine route."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    extra = %w[CHANGELOG.md MIT-LICENSE Rakefile README.md UPGRADING.md]
    Dir["{app,config,db,lib}/**/*", *extra].reject do |path|
      path == ".cursor" || path.start_with?(".cursor/")
    end
  end

  spec.add_dependency "rails", "~> 8.1.0"
  spec.add_dependency "recording_studio", ">= 7.9.1", "< 8.0"
  spec.add_dependency "recording_studio_accessible", ">= 0.44.0"
  spec.add_dependency "recording_studio_attachable", ">= 0.28.0"
  spec.add_dependency "recording_studio_cache", ">= 0.5"
  spec.add_dependency "recording_studio_logs", ">= 0.8.0"
  spec.add_dependency "recording_studio_metrics", ">= 0.9.0"
  spec.add_dependency "rubyzip", ">= 2.3"
  # recording_studio_mcp stays optional. Hosts that load it get the named tools
  # from McpCopy. This gem does not depend on it.
  # recording_studio_notifications stays optional. Hosts that load it get
  # download notices. This gem does not depend on it.
end
