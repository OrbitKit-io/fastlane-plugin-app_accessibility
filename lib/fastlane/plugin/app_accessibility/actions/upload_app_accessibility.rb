require "fileutils"
require_relative "../helper/declarations"

module Fastlane
  # Actions registered with the fastlane runner.
  module Actions
    # Shared file paths for subsequent steps in the lane.
    module SharedValues
      # Path of the saved JSON report, if requested.
      APP_ACCESSIBILITY_REPORT_PATH = :APP_ACCESSIBILITY_REPORT_PATH
    end

    # Compare declarations, stage decisions or publish reviewed drafts.
    class UploadAppAccessibilityAction < Action
      # @return [String] Short summary shown in the fastlane action list.
      def self.description
        "Inspect, stage or publish Accessibility Nutrition Labels per device family"
      end

      # @return [Symbol] App Store Connect documentation category.
      def self.category
        :app_store_connect
      end

      # @return [String] Operational guidance for fastlane help.
      def self.details
        "Run app_store_connect_api_key first. Check is read-only. Draft stages reviewed booleans. Publish requires matching drafts for changes and can update the accessibility URL."
      end

      # @return [Array<String>] Fastfile examples safe to try before publishing.
      def self.example_code
        ['upload_app_accessibility(app_id: ENV.fetch("ASC_APP_ID"), mode: "check", report_path: "artifacts/accessibility.json")']
      end

      # @return [String] Human-readable description of the action result.
      def self.return_value
        "Report containing mode and per-device draft, published, desired and unreviewed feature values"
      end

      # @return [Symbol] Type of the action result for fastlane tooling.
      def self.return_type
        :hash
      end

      # @return [Array<Array<String>>] Lane context key and its meaning.
      def self.output
        [["APP_ACCESSIBILITY_REPORT_PATH", "Path of the saved JSON report, if requested"]]
      end

      # Compare declarations, stage decisions or publish reviewed drafts.
      # @param params [FastlaneCore::Configuration] Options from fastlane.
      # @return [Hash] Comparison report for each configured device.
      # @raise [FastlaneCore::Interface::FastlaneError] For missing authentication or conflicting paths.
      def self.run(params)
        Actions.lane_context.delete(SharedValues::APP_ACCESSIBILITY_REPORT_PATH)
        token = Spaceship::ConnectAPI.token
        UI.user_error!("Run app_store_connect_api_key first") unless token
        config = JSON.parse(File.read(params[:config_path]))
        client = AppAccessibility::Declarations.new(token, params[:app_id])
        path = params[:report_path]
        if path
          UI.user_error!("Choose a separate report path") if File.identical?(path, params[:config_path])
          FileUtils.mkdir_p(File.dirname(path))
        end
        report = client.sync(config, mode: params[:mode])
        File.write(path, JSON.pretty_generate(report) + "\n") if path
        Actions.lane_context[SharedValues::APP_ACCESSIBILITY_REPORT_PATH] = path if path
        report
      end

      # @return [Array<FastlaneCore::ConfigItem>] Accepted options and defaults.
      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :app_id, description: "Numeric App Store Connect app ID as a string"),
          FastlaneCore::ConfigItem.new(key: :config_path, description: "Device family declarations JSON",
                                       default_value: AppAccessibility::Declarations::CONFIG),
          FastlaneCore::ConfigItem.new(key: :mode, description: "check, draft or publish", default_value: "check"),
          FastlaneCore::ConfigItem.new(key: :report_path, description: "Output JSON report path", optional: true)
        ]
      end

      # @return [Array<String>] Maintainers shown in fastlane help.
      def self.authors
        ["OrbitKit"]
      end

      # @param platform [Symbol] Platform supplied by fastlane.
      # @return [Boolean] Whether the action supports this fastlane platform.
      def self.is_supported?(platform)
        %i[ios mac].include?(platform)
      end
    end
  end
end
