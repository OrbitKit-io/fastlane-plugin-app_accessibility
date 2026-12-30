require "net/http"
require "json"

module Fastlane
  module AppAccessibility
    class Declarations

      RESOURCE = "accessibilityDeclarations"
      FEATURES = %w[
        supportsVoiceover supportsVoiceControl supportsLargerText supportsDarkInterface
        supportsDifferentiateWithoutColorAlone supportsSufficientContrast supportsReducedMotion
        supportsCaptions supportsAudioDescriptions
      ].freeze
      FAMILIES = %w[IPHONE IPAD MAC APPLE_TV APPLE_WATCH VISION].freeze
      CONFIG = "fastlane/accessibility_declarations.json"

      def self.template(families)
        names = families.map { |name| name.strip.upcase }
        raise "Duplicate device families" unless names.uniq == names
        devices = names.to_h { |family| [family, FEATURES.to_h { |key| [key, nil] }] }
        config = { "devices" => devices, "accessibilityUrl" => nil }
        validate!(config, "check")
        config
      end

      def initialize(token, app_id)
        @token = token
        @app_id = app_id.to_s
        raise "Expected a numeric App Store app ID" unless @app_id.match?(/\A\d+\z/)
      end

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
        plans = config.fetch("devices").map do |family, flags|
          current = rows.select { |row| row.dig("attributes", "deviceFamily") == family }
          draft = find_state(current, "DRAFT")
          live = find_state(current, "PUBLISHED")
          entry = report["devices"][family] = {
            "published" => live&.fetch("attributes")&.slice(*FEATURES),
            "draft" => draft&.fetch("attributes")&.slice(*FEATURES),
            "desired" => flags,
            "unreviewed" => flags.keys.select { |key| flags[key].nil? }
          }
          puts "#{family} draft=#{!draft.nil?} published=#{!live.nil?} unreviewed=#{entry['unreviewed'].size}"
          %w[published draft].each do |state|
            next unless entry[state]
            flags.each do |key, target|
              old = entry[state][key]
              puts "  #{state} #{key}: #{old.inspect} -> #{target}" unless target.nil? || old == target
            end
          end
          puts "  New declaration" unless draft || live
          next if mode == "check"
          next if !draft && matches?(live, flags)
          if mode == "publish"
            raise "Stage and verify the exact #{family} draft first" unless matches?(draft, flags)
          elsif matches?(draft, flags)
            next
          end
          [family, flags, draft]
        end.compact

        plans.each do |family, flags, draft|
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

      def request(path, method: Net::HTTP::Get, query: {}, data: nil)
        uri = URI("https://api.appstoreconnect.apple.com/v1/#{path}")
        uri.query = URI.encode_www_form(query) unless query.empty?
        @token.refresh! if @token.expired?
        call = method.new(uri)
        call["Authorization"] = "Bearer #{@token.text}"
        call["Content-Type"] = "application/json"
        call.body = JSON.generate({ data: data }) if data
        response = Net::HTTP.start(uri.host, 443, use_ssl: true, open_timeout: 15, read_timeout: 60) { |http| http.request(call) }
        raise "Empty response for #{path}" if response.body.to_s.empty?
        result = JSON.parse(response.body)
        unless response.is_a?(Net::HTTPSuccess)
          raise "App Store Connect #{response.code} #{Array(result['errors']).map { |e| e['detail'] || e['code'] }.join(', ')}"
        end
        raise "Incomplete response for #{path}" if result.dig("links", "next")
        result.fetch("data")
      end

      def find_state(rows, state)
        found = rows.select { |row| row.dig("attributes", "state") == state }
        raise "Multiple #{state} declarations for one device family" if found.size > 1
        found.first
      end

      def matches?(row, flags)
        row && row.fetch("attributes").slice(*FEATURES) == flags
      end

    end
  end
end
