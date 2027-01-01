require_relative "configuration"
require_relative "requests"

module Fastlane
  module AppAccessibility
    # Compare and reconcile one app’s accessibility declarations.
    class Declarations
      include Configuration
      include Requests

      # App Store Connect resource type and endpoint.
      RESOURCE = "accessibilityDeclarations"

      # Generate an offline template using the same rules as fastlane.
      # @param families [Array<String>] Device family identifiers.
      # @return [Hash] A new configuration ready for review.
      def self.template(families)
        Configuration.template(families)
      end

      # Check a configuration without contacting Apple.
      # @param config [Hash] Parsed JSON configuration.
      # @param mode [String] One of check, draft or publish.
      # @return [nil] On successful validation.
      # @see Configuration.validate!
      def self.validate!(config, mode)
        Configuration.validate!(config, mode)
      end

      # @param token [Spaceship::ConnectAPI::Token] Refreshable API token.
      # @param app_id [String, Integer] Numeric App Store Connect app identifier.
      # @raise [RuntimeError] If the identifier is not numeric.
      def initialize(token, app_id)
        @token = token
        @app_id = app_id.to_s
        raise "Expected a numeric App Store app ID" unless @app_id.match?(/\A\d+\z/)
      end

      # Plan all device changes before writing. Apple applies each write separately.
      # @param config [Hash] Desired declarations and optional HTTPS accessibility URL.
      # @param mode [String] Read-only check by default, draft to stage or publish to go live.
      # @return [Hash] Original states, desired flags, unreviewed keys and verified writes.
      # @raise [RuntimeError] On stale drafts, invalid decisions or unexpected API responses.
      def sync(config, mode: "check")
        self.class.validate!(config, mode)
        report = { "mode" => mode, "devices" => {} }
        url = config["accessibilityUrl"]
        if url
          current_url = request("apps/#{@app_id}", query: { "fields[apps]" => "accessibilityUrl" }).dig("attributes", "accessibilityUrl")
          report["urlChanged"] = current_url != url
          puts "Accessibility URL would change" if report["urlChanged"]
        end
        rows = request("apps/#{@app_id}/#{RESOURCE}", query: { "filter[state]" => "DRAFT,PUBLISHED", "limit" => 200 })
        # Plan every family before writing. Never publish an unreviewed or stale draft.
        devices = config.fetch("devices").to_h { |family, flags| [family, flags.slice(*Configuration.features(family))] }
        plans = plan_changes(devices, rows, mode, report)
        plans.each do |family, flags, draft|
          state = write_declaration(family, flags, draft, mode)
          report["devices"][family]["verified"] = state
          puts "#{family} verified #{state}"
        end

        if mode == "publish" && report["urlChanged"]
          request("apps/#{@app_id}", method: Net::HTTP::Patch,
                  data: { type: "apps", id: @app_id, attributes: { accessibilityUrl: url } })
          report["urlUpdated"] = true
        end
        report
      end

      private

      def plan_changes(devices, rows, mode, report)
        devices.filter_map do |family, flags|
          current = rows.select { |row| row.dig("attributes", "deviceFamily") == family }
          draft = find_state(current, "DRAFT")
          live = find_state(current, "PUBLISHED")
          entry = report["devices"][family] = {
            "published" => live&.fetch("attributes")&.slice(*flags.keys),
            "draft" => draft&.fetch("attributes")&.slice(*flags.keys),
            "desired" => flags,
            "unreviewed" => flags.keys.select { |key| flags[key].nil? }
          }
          print_comparison(family, entry, flags)
          next if mode == "check"
          next if !draft && matches?(live, flags)
          if mode == "publish"
            raise "Stage and verify the exact #{family} draft first" unless matches?(draft, flags)
          elsif matches?(draft, flags)
            next
          end
          [family, flags, draft]
        end
      end

      def print_comparison(family, entry, flags)
        puts "#{family} draft=#{!entry["draft"].nil?} published=#{!entry["published"].nil?} unreviewed=#{entry['unreviewed'].size}"
        %w[published draft].each do |state|
          next unless entry[state]
          flags.each do |key, target|
            old = entry[state][key]
            puts "  #{state} #{key}: #{old.inspect} -> #{target}" unless target.nil? || old == target
          end
        end
        puts "  New declaration" unless entry["draft"] || entry["published"]
      end

      def write_declaration(family, flags, draft, mode)
        if draft
          attributes = mode == "publish" ? flags.merge("publish" => true) : flags
          id = draft.fetch("id")
          result = request("#{RESOURCE}/#{id}", method: Net::HTTP::Patch,
                           data: { type: RESOURCE, id: id, attributes: attributes })
        else
          result = request(RESOURCE, method: Net::HTTP::Post, data: {
            type: RESOURCE, attributes: flags.merge("deviceFamily" => family),
            relationships: { app: { data: { type: "apps", id: @app_id } } }
          })
        end
        state = mode == "publish" ? "PUBLISHED" : "DRAFT"
        unless result.dig("attributes", "state") == state && result.dig("attributes", "deviceFamily") == family && matches?(result, flags)
          raise "Unexpected App Store response for #{family}. Check declarations before retrying."
        end
        state
      end

      def find_state(rows, state)
        found = rows.select { |row| row.dig("attributes", "state") == state }
        raise "Multiple #{state} declarations for one device family" if found.size > 1
        found.first
      end

      def matches?(row, flags)
        row && row.fetch("attributes").slice(*flags.keys) == flags
      end
    end
  end
end
