require "minitest/autorun"
require_relative "../lib/fastlane/plugin/app_accessibility/helper/declarations"

Declarations = Fastlane::AppAccessibility::Declarations

class AccessibilityTest < Minitest::Test
  class Stub < Declarations
    attr_reader :writes
    def initialize(rows)
      super(nil, "123")
      @rows = rows
      @writes = []
    end

    def request(path, method: Net::HTTP::Get, **options)
      return { "attributes" => {} } if method == Net::HTTP::Get && path == "apps/123"
      return @rows if method == Net::HTTP::Get && path == "apps/123/accessibilityDeclarations"
      data = JSON.parse(JSON.generate(options.fetch(:data)))
      @writes << [method, path, data]
      attrs = data.fetch("attributes")
      family = attrs["deviceFamily"] || @rows.find { |row| row["id"] == data["id"] }&.dig("attributes", "deviceFamily")
      { "attributes" => attrs.merge("deviceFamily" => family, "state" => attrs["publish"] ? "PUBLISHED" : "DRAFT") }
    end
  end

  def setup
    @template = JSON.parse(File.read(File.expand_path("../examples/accessibility_declarations.json", __dir__)))
    @flags = Declarations::FEATURES.to_h { |key| [key, key == "supportsVoiceover"] }
    @config = { "devices" => { "IPHONE" => @flags } }
  end

  def row(state, flags = @flags)
    { "id" => state.downcase, "attributes" => flags.merge("state" => state, "deviceFamily" => "IPHONE") }
  end

  def test_read_only_and_unreviewed
    client = Stub.new([])
    client.sync(@template)
    unreviewed = { "devices" => { "IPHONE" => @flags.merge("supportsCaptions" => nil) } }
    %w[draft publish].each { |mode| assert_raises(RuntimeError) { client.sync(unreviewed, mode: mode) } }
    assert_empty client.writes
  end

  def test_create_beside_published_and_ignore_replaced
    client = Stub.new([row("PUBLISHED", @flags.merge("supportsVoiceover" => false)), row("REPLACED")])
    client.sync(@config, mode: "draft")
    method, path, payload = client.writes.fetch(0)
    assert_equal Net::HTTP::Post, method
    assert_equal "accessibilityDeclarations", path
    assert_equal "123", payload.dig("relationships", "app", "data", "id")
    assert_equal @flags.merge("deviceFamily" => "IPHONE"), payload["attributes"]
  end

  def test_update_only_draft_and_reject_stale_publish
    client = Stub.new([row("PUBLISHED"), row("DRAFT", @flags.merge("supportsCaptions" => true))])
    assert_raises(RuntimeError) { client.sync(@config, mode: "publish") }
    assert_empty client.writes
    client.sync(@config, mode: "draft")
    method, path, payload = client.writes.fetch(0)
    assert_equal Net::HTTP::Patch, method
    assert_equal "accessibilityDeclarations/draft", path
    assert_equal @flags, payload["attributes"]
  end

  def test_explicit_publish_and_url
    client = Stub.new([row("DRAFT")])
    @config["accessibilityUrl"] = "https://example.org/support.html"
    client.sync(@config, mode: "draft")
    assert_empty client.writes
    client.sync(@config, mode: "publish")
    assert_equal @flags.merge("publish" => true), client.writes.first.last["attributes"]
    assert_equal "apps/123", client.writes.last[1]
  end

  def test_published_no_op
    client = Stub.new([row("PUBLISHED")])
    %w[check draft publish].each { |mode| client.sync(@config, mode: mode) }
    assert_empty client.writes
  end

  def test_validate_all_families_before_writing
    client = Stub.new([row("DRAFT")])
    @config["devices"]["IPAD"] = @flags
    assert_raises(RuntimeError) { client.sync(@config, mode: "publish") }
    @config["devices"]["IPAD"] = @flags.merge("supportsVoiceOver" => true)
    assert_raises(RuntimeError) { client.sync(@config, mode: "draft") }
    assert_empty client.writes
  end
end

class AccessibilityTest
  def test_template_all_devices_and_flags
    config = Declarations.template(%w[iphone ipad apple_tv apple_watch mac vision])
    assert_equal Declarations::FAMILIES.sort, config["devices"].keys.sort
    config["devices"].each_value do |values|
      assert_equal 9, values.size
      assert values.values.all?(&:nil?)
    end
    assert_equal @template, Declarations.template(%w[IPHONE IPAD])
    assert_raises(RuntimeError) { Declarations.template(%w[mac MAC]) }
    assert_raises(RuntimeError) { Declarations.template(%w[unknown]) }
  end

  def test_diff_and_report
    client = Stub.new([row("PUBLISHED", @flags.merge("supportsCaptions" => true))])
    output, = capture_io do
      report = client.sync(@config)
      assert_equal true, report.dig("devices", "IPHONE", "published", "supportsCaptions")
      assert_equal false, report.dig("devices", "IPHONE", "desired", "supportsCaptions")
      assert_nil report.dig("devices", "IPHONE", "draft")
    end
    assert_includes output, "published supportsCaptions: true -> false"
    assert_empty client.writes
  end

  def test_invalid_inputs_never_write
    client = Stub.new([])
    assert_raises(RuntimeError) { Declarations.new(nil, "com.example.app") }
    assert_raises(RuntimeError) { client.sync(@config, mode: "push") }
    ["http://example.org", "https://user@example.org"].each do |url|
      assert_raises(RuntimeError) { client.sync(@config.merge("accessibilityUrl" => url), mode: "draft") }
    end
    assert_raises(RuntimeError) { Stub.new([row("DRAFT"), row("DRAFT")]).sync(@config, mode: "publish") }
    assert_empty client.writes
  end

  def test_http_refresh_and_incomplete_result
    token = Object.new
    def token.expired? = true
    def token.refresh! = @refreshed = true
    def token.text = @refreshed ? "fresh" : "expired"
    client = Declarations.new(token, "123")
    response = Net::HTTPOK.new("1.1", "200", "OK")
    response.stub(:body, '{"data":[],"links":{"next":"more"}}') do
      connection = Object.new
      connection.define_singleton_method(:request) do |req|
        raise "Missing refreshed token" unless req["Authorization"] == "Bearer fresh"
        response
      end
      Net::HTTP.stub(:start, ->(*_, &block) { block.call(connection) }) do
        error = assert_raises(RuntimeError) { client.sync(@config) }
        assert_match(/Incomplete response/, error.message)
      end
    end
  end
end
