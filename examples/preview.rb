# Run from the repository root with bundle exec ruby examples/preview.rb.
# Only synthetic data is used. Fail immediately on any unexpected API request.
require "fastlane/plugin/app_accessibility/helper/declarations"

class OfflinePreview < Fastlane::AppAccessibility::Declarations
  private

  def request(path, method: Net::HTTP::Get, **)
    raise "Unexpected request" unless method == Net::HTTP::Get && path == "apps/123/accessibilityDeclarations"

    live = FEATURES.to_h { |key| [key, false] }
    [{ "attributes" => live.merge("deviceFamily" => "IPHONE", "state" => "PUBLISHED") }]
  end
end

config = OfflinePreview.template(["IPHONE"])
config["devices"]["IPHONE"]["supportsVoiceover"] = true
OfflinePreview.new(nil, "123").sync(config)
