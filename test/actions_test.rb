require "minitest/autorun"
require "tmpdir"
require "fastlane"
require "spaceship"
require "fastlane/plugin/app_accessibility"

class ActionsTest < Minitest::Test
  def test_generate_check_and_protect_config
    Dir.mktmpdir do |dir|
      path = File.join(dir, "nested", "labels.json")
      report = File.join(dir, "report.json")
      generate = Fastlane::Actions::GenerateAppAccessibilityAction
      upload = Fastlane::Actions::UploadAppAccessibilityAction
      context = Fastlane::Actions.lane_context
      config_key = Fastlane::Actions::SharedValues::APP_ACCESSIBILITY_CONFIG_PATH
      report_key = Fastlane::Actions::SharedValues::APP_ACCESSIBILITY_REPORT_PATH
      generate.run(config_path: path, families: "mac, iphone")
      assert_equal path, context[config_key]
      assert_raises(FastlaneCore::Interface::FastlaneError) { generate.run(config_path: path, families: "ipad") }
      assert_nil context[config_key]
      client = Fastlane::AppAccessibility::Declarations.new(nil, "123")
      Spaceship::ConnectAPI.stub(:token, Object.new) do
        Fastlane::AppAccessibility::Declarations.stub(:new, client) do
          client.stub(:request, []) do
            input = { config_path: path, app_id: "123", mode: "check" }
            assert_raises(FastlaneCore::Interface::FastlaneError) { upload.run(input.merge(report_path: path)) }
            result = upload.run(input.merge(report_path: report))
            assert_equal report, context[report_key]
            upload.run(input)
            assert_nil context[report_key]
            assert_equal result, JSON.parse(File.read(report))
            assert_equal %w[MAC IPHONE], result["devices"].keys
            assert_equal 9, result.dig("devices", "MAC", "unreviewed").size
          end
        end
      end
    end
  end
end

class PluginDiscoveryTest < Minitest::Test
  def test_fastlane_help
    [Fastlane::Actions::GenerateAppAccessibilityAction, Fastlane::Actions::UploadAppAccessibilityAction].each do |action|
      assert_equal :app_store_connect, action.category
      assert_includes Fastlane::Action::RETURN_TYPES, action.return_type
      refute_empty action.return_value
      refute_empty action.details
      refute_empty action.example_code
    end
  end

  def test_registry_links
    spec = Gem::Specification.load(File.expand_path("../fastlane-plugin-app_accessibility.gemspec", __dir__))
    assert_equal spec.homepage, spec.metadata.fetch("homepage_uri")
    assert_equal "#{spec.homepage}/blob/v#{spec.version}/docs/actions.md", spec.metadata.fetch("documentation_uri")
    assert_includes spec.files, "docs/actions.md"
  end
end
