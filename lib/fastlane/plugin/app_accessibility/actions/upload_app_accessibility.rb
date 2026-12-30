require "fileutils"
require_relative "../helper/declarations"

module Fastlane
  module Actions
    class UploadAppAccessibilityAction < Action
      def self.run(params)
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
        report
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :app_id, description: "Numeric App Store Connect app ID as a string"),
          FastlaneCore::ConfigItem.new(key: :config_path, description: "Device family declarations JSON",
                                       default_value: AppAccessibility::Declarations::CONFIG),
          FastlaneCore::ConfigItem.new(key: :mode, description: "check, draft or publish", default_value: "check"),
          FastlaneCore::ConfigItem.new(key: :report_path, description: "Output JSON report path", optional: true)
        ]
      end

      def self.description
        "Inspect, stage or publish Accessibility Nutrition Labels per device family"
      end

      def self.authors
        ["OrbitKit"]
      end

      def self.is_supported?(platform)
        %i[ios mac].include?(platform)
      end
    end
  end
end
