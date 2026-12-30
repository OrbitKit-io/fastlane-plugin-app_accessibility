require "minitest/autorun"
require "open3"
require "rbconfig"
require_relative "../lib/fastlane/plugin/app_accessibility/helper/declarations"

class DocumentationTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_readme_reproduces_offline_comparison
    output, err, status = Open3.capture3(RbConfig.ruby, "examples/preview.rb", chdir: ROOT)
    assert status.success?, err
    assert_includes File.read(File.join(ROOT, "README.md")), "```text\n#{output}```"
  end

  def test_readme_examples_match_the_packaged_files
    readme = File.read(File.join(ROOT, "README.md"))
    { "Fastfile" => "ruby", "check.yml" => "yaml" }.each do |file, language|
      example = File.read(File.join(ROOT, "examples", file))
      assert_includes readme, "```#{language}\n#{example}```"
    end
  end

  def test_readme_checklist_matches_the_opening_example
    readme = File.read(File.join(ROOT, "README.md"))
    checklist = JSON.parse(readme[/```json\n(.*?)\n```/m, 1])
    expected = Fastlane::AppAccessibility::Declarations.template(["IPHONE"])
    expected["devices"]["IPHONE"]["supportsVoiceover"] = true
    assert_equal expected, checklist
    Fastlane::AppAccessibility::Declarations.validate!(checklist, "check")
  end

  def test_documentation_links_resolve_inside_the_gem
    spec = Gem::Specification.load(File.join(ROOT, "fastlane-plugin-app_accessibility.gemspec"))
    spec.files.grep(/\.md$/).each do |page|
      File.read(File.join(ROOT, page)).scan(/\]\(([^)]+)\)/).flatten.each do |link|
        next if link.start_with?("https://", "#", "mailto:")

        target = File.expand_path(link.split("#").first, File.dirname(File.join(ROOT, page)))
        assert_includes spec.files, target.delete_prefix("#{ROOT}/"), "#{page} links to #{link}"
      end
    end
  end
end
