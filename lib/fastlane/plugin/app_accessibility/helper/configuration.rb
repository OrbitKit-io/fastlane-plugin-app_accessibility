require "uri"

module Fastlane
  module AppAccessibility
    # Offline configuration rules shared by both actions.
    module Configuration
      # Apple feature keys. Spelling and case must match the API.
      FEATURES = %w[
        supportsVoiceover supportsVoiceControl supportsLargerText supportsDarkInterface
        supportsDifferentiateWithoutColorAlone supportsSufficientContrast supportsReducedMotion
        supportsCaptions supportsAudioDescriptions
      ].freeze
      # Device families supported by App Store Connect.
      FAMILIES = %w[IPHONE IPAD MAC APPLE_TV APPLE_WATCH VISION].freeze
      # Default configuration path relative to the project root.
      CONFIG = "fastlane/accessibility_declarations.json"

      # Build a separate unreviewed checklist for each device.
      # @param families [Array<String>] Unique family names, case insensitive.
      # @return [Hash] String-keyed configuration with nil for each decision.
      # @raise [RuntimeError] For empty, repeated or unsupported families.
      def self.template(families)
        names = families.map { |name| name.strip.upcase }
        raise "Duplicate device families" unless names.uniq == names
        devices = names.to_h { |family| [family, FEATURES.to_h { |key| [key, nil] }] }
        config = { "devices" => devices, "accessibilityUrl" => nil }
        validate!(config, "check")
        config
      end

      # Validate every family before making network requests.
      # @param config [Hash] Parsed declarations with string keys.
      # @param mode [String] Only check allows nil feature values.
      # @return [nil] When validation succeeds.
      # @raise [RuntimeError, KeyError, URI::InvalidURIError] For invalid input.
      def self.validate!(config, mode)
        raise "Expected check, draft or publish" unless %w[check draft publish].include?(mode)
        raise "Unexpected configuration keys" unless config.is_a?(Hash) && (config.keys - %w[devices accessibilityUrl]).empty?
        devices = config.fetch("devices")
        raise "Missing device declarations" unless devices.is_a?(Hash) && !devices.empty?
        devices.each do |family, flags|
          raise "Unknown device family #{family}" unless FAMILIES.include?(family)
          raise "Expected all nine flags for #{family}" unless flags.is_a?(Hash) && flags.keys.sort == FEATURES.sort
          flags.each do |key, value|
            next if [true, false].include?(value) || (mode == "check" && value.nil?)
            raise "Review #{family} #{key} and set a boolean before writing"
          end
        end
        url = config["accessibilityUrl"]
        return if url.nil?
        uri = URI.parse(url)
        raise "Expected an HTTPS accessibility URL" unless uri.is_a?(URI::HTTPS) && uri.host && !uri.userinfo
      end
    end
  end
end
