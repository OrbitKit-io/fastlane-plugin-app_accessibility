# Run with the isolated review bundle. No GitHub credentials are needed.
require "open3"
require "json"

changed = (git.added_files + git.modified_files + git.deleted_files).uniq
notes = []
if changed.any? { |path| path.start_with?("lib/") }
  notes << "Add regression tests or explain why existing coverage is sufficient." unless changed.any? { |p| p.start_with?("test/") }
  notes << "Consider adding a changelog entry for this plugin change." unless changed.include?("CHANGELOG.md")
  if changed.any? { |p| p.include?("/actions/") } && !changed.include?("README.md")
    notes << "Check the README action reference for changes to options, defaults or return values."
  end
end

output, status = Open3.capture2("bundle", "exec", "rubocop", "--only", "Lint,Security", "--format", "json")
raise "RuboCop could not run" unless [0, 1].include?(status.exitstatus)

files = JSON.parse(output).fetch("files")
findings = files.flat_map do |file|
  file.fetch("offenses").map do |issue|
    "#{file.fetch('path')}:#{issue.dig('location', 'start_line')} #{issue.fetch('message')}"
  end
end
raise "RuboCop returned no usable results" if files.empty? || (!status.success? && findings.empty?)

heading = "OrbitKit · App Accessibility for fastlane"
summary = "RuboCop checked #{files.size} files for lint and security issues. Findings — #{findings.size}."
message(summary)
notes.each { |note| warn(note) }
findings.first(20).each { |finding| failure(finding) }

if ENV["GITHUB_STEP_SUMMARY"]
  logo = "https://raw.githubusercontent.com/OrbitKit-io/fastlane-plugin-app_accessibility/main/docs/orbitkit.png"
  lines = [%(<img src="#{logo}" width="32" alt="">), "## #{heading}", "", summary, ""]
  notes.each { |note| lines << "- #{note}" }
  # Indent diagnostics as literal code so source text cannot inject markup.
  findings.each { |finding| lines << "" << "    #{finding.gsub(/\s+/, ' ')}" }
  File.write(ENV.fetch("GITHUB_STEP_SUMMARY"), lines.join("\n") + "\n", mode: "a")
end
if ENV["GITHUB_OUTPUT"]
  counts = "issues=#{findings.size}\nnotes=#{notes.size}\nfiles=#{files.size}\n"
  File.write(ENV.fetch("GITHUB_OUTPUT"), counts, mode: "a")
end
