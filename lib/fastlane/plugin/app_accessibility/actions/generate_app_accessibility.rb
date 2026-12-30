require "fileutils"
require_relative "../helper/declarations"

module Fastlane
  module Actions
    class GenerateAppAccessibilityAction < Action
      def self.description
        "Generate an unreviewed Accessibility Nutrition Labels template offline"
      end

      def self.category
        :app_store_connect
      end

      def self.details
        "Create a new JSON file with unreviewed values for every feature. Runs offline and never replaces an existing file."
      end

      def self.example_code
        ['generate_app_accessibility(families: "IPHONE,IPAD,MAC")']
      end

      def self.return_value
        "Path to the generated JSON file"
      end

      def self.return_type
        :string
      end

      def self.run(params)
        config = AppAccessibility::Declarations.template(params[:families].split(",", -1))
        path = params[:config_path]
        FileUtils.mkdir_p(File.dirname(path))
        File.open(path, "wx", 0o600) { |file| file.puts(JSON.pretty_generate(config)) }
        UI.success("Review every null feature in #{path} before staging")
        path
      rescue Errno::EEXIST
        UI.user_error!("Refusing to overwrite #{path}")
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :families, description: "Comma-separated device families", default_value: "IPHONE,IPAD"),
          FastlaneCore::ConfigItem.new(key: :config_path, description: "New JSON file", default_value: AppAccessibility::Declarations::CONFIG)
        ]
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
