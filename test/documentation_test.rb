require "minitest/autorun"
require "open3"
require "rbconfig"

class DocumentationTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_readme_reproduces_offline_comparison
    output, err, status = Open3.capture3(RbConfig.ruby, "examples/preview.rb", chdir: ROOT)
    assert status.success?, err
    assert_includes File.read(File.join(ROOT, "README.md")), "```text\n#{output}```"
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
