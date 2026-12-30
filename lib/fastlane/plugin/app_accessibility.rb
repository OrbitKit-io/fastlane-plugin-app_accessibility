require_relative "app_accessibility/version"

# Host namespace provided by fastlane.
module Fastlane
  # OrbitKit plugin discovery and declaration management.
  module AppAccessibility
    # @return [Array<String>] Absolute source paths used by fastlane plugin discovery.
    def self.all_classes
      Dir[File.join(__dir__, "app_accessibility", "{actions,helper}", "*.rb")].sort
    end

    all_classes.each { |path| require path }
  end
end
