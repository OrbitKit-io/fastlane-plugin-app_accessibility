require "net/http"
require "json"

module Fastlane
  module AppAccessibility
    # Internal transport for authenticated App Store Connect JSON requests.
    module Requests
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
    end
  end
end
