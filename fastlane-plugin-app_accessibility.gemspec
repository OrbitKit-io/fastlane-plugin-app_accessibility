require_relative "lib/fastlane/plugin/app_accessibility/version"

Gem::Specification.new do |s|
  s.name = "fastlane-plugin-app_accessibility"
  s.version = Fastlane::AppAccessibility::VERSION
  s.authors = ["OrbitKit"]
  s.email = ["help@orbitkit.io"]
  s.homepage = "https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility"
  s.license = "MIT"
  s.summary = "Check, stage and publish App Store Accessibility Nutrition Labels with fastlane"
  s.description = "Manage App Store Accessibility Nutrition Labels with OrbitKit’s fastlane plugin. Generate a JSON checklist, compare all nine accessibility features with App Store Connect, and stage or publish reviewed declarations for each device family. Export a JSON report for CI."
  s.required_ruby_version = ">= 3.2"
  s.files = Dir["lib/**/*.rb"] + %w[
    README.md LICENSE CHANGELOG.md CONTRIBUTING.md SECURITY.md
    examples/accessibility_declarations.json examples/Fastfile examples/check.yml examples/preview.rb
    docs/actions.md docs/orbitkit.png docs/media/banner.png docs/media/social.png
    docs/media/artwork.html docs/media/README.md
  ]
  s.metadata = {
    "homepage_uri" => s.homepage,
    "documentation_uri" => "#{s.homepage}/blob/v#{s.version}/docs/actions.md",
    "source_code_uri" => "#{s.homepage}/tree/v#{s.version}",
    "changelog_uri" => "#{s.homepage}/blob/v#{s.version}/CHANGELOG.md",
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "allowed_push_host" => "https://rubygems.org"
  }
end
