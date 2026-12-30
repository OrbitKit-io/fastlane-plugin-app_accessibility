require_relative "lib/fastlane/plugin/app_accessibility/version"

Gem::Specification.new do |s|
  s.name = "fastlane-plugin-app_accessibility"
  s.version = Fastlane::AppAccessibility::VERSION
  s.authors = ["OrbitKit"]
  s.homepage = "https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility"
  s.license = "MIT"
  s.summary = "Check, stage and publish App Store Accessibility Nutrition Labels with fastlane"
  s.description = "Manage device-specific App Store Connect declarations in JSON with reviewed drafts, change previews and CI reports."
  s.required_ruby_version = ">= 3.2"
  s.files = Dir["lib/**/*.rb"] + %w[README.md LICENSE CHANGELOG.md examples/accessibility_declarations.json]
  s.metadata = {
    "source_code_uri" => s.homepage,
    "changelog_uri" => "#{s.homepage}/blob/main/CHANGELOG.md",
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "allowed_push_host" => "https://rubygems.org"
  }
end
