require "fileutils"
require_relative "../helper/declarations"

module Fastlane
  # Actions registered with the fastlane runner.
  module Actions
    # Shared file paths for subsequent steps in the lane.
    module SharedValues
      # Path of the new checklist.
      APP_ACCESSIBILITY_CONFIG_PATH = :APP_ACCESSIBILITY_CONFIG_PATH
    end

    # Create an offline checklist without replacing previously reviewed decisions.
    class GenerateAppAccessibilityAction < Action
      # @return [String] Short summary shown in the fastlane action list.
      def self.description
        "Generate an unreviewed Accessibility Nutrition Labels template offline"
      end

      # @return [Symbol] App Store Connect documentation category.
      def self.category
        :app_store_connect
      end

      # @return [String] Operational guidance for fastlane help.
      def self.details
        "Create a new JSON file with unreviewed values for every feature Apple offers on each device. Runs offline and never replaces an existing file."
      end

      # @return [Array<String>] Fastfile examples safe to try before publishing.
      def self.example_code
        ['generate_app_accessibility(families: "IPHONE,IPAD,MAC")']
      end

      # @return [String] Human-readable description of the action result.
      def self.return_value
        "Path to the generated JSON file"
      end

      # @return [Symbol] Type of the action result for fastlane tooling.
      def self.return_type
        :string
      end

      # @return [Array<Array<String>>] Lane context key and its meaning.
      def self.output
        [["APP_ACCESSIBILITY_CONFIG_PATH", "Path of the new checklist"]]
      end

      # Create an offline checklist without replacing previously reviewed decisions.
      # @param params [FastlaneCore::Configuration] Options from fastlane.
      # @return [String] New file path.
      # @raise [FastlaneCore::Interface::FastlaneError] If the destination already exists.
      def self.run(params)
        Actions.lane_context.delete(SharedValues::APP_ACCESSIBILITY_CONFIG_PATH)
        config = AppAccessibility::Declarations.template(params[:families].split(",", -1))
        path = params[:config_path]
        FileUtils.mkdir_p(File.dirname(path))
        File.open(path, "wx", 0o600) { |file| file.puts(JSON.pretty_generate(config)) }
        Actions.lane_context[SharedValues::APP_ACCESSIBILITY_CONFIG_PATH] = path
        UI.success("Review every null feature in #{path} before staging")
        path
      rescue Errno::EEXIST
        UI.user_error!("Refusing to overwrite #{path}")
      end

      # @return [Array<FastlaneCore::ConfigItem>] Accepted options and defaults.
      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :families, description: "Comma-separated device families", default_value: "IPHONE,IPAD"),
          FastlaneCore::ConfigItem.new(key: :config_path, description: "New JSON file", default_value: AppAccessibility::Declarations::CONFIG)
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
