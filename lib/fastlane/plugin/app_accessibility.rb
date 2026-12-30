require_relative "app_accessibility/version"

module Fastlane
  module AppAccessibility
    def self.all_classes
      Dir[File.join(__dir__, "app_accessibility", "{actions,helper}", "*.rb")].sort
    end

    all_classes.each { |path| require path }
  end
end
