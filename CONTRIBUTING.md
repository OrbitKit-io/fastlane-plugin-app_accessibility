# Contributing to OrbitKit App Accessibility

Open an issue with your Ruby and fastlane versions, the expected behavior and a minimal reproduction. Use invented app IDs and redacted responses. Never attach API keys, bearer tokens, customer data or private reports.

Use Ruby 3.3 and Bundler. Fork the repository and run these commands from the checkout.

```sh
bundle install
bundle exec ruby -e 'Dir["test/*_test.rb"].sort.each { |path| require_relative path }'
bundle exec fastlane run generate_app_accessibility config_path:generated.json
diff examples/accessibility_declarations.json generated.json
gem build fastlane-plugin-app_accessibility.gemspec --strict
```

Include offline tests and update the examples when changing the configuration format. Tests use synthetic records and require no Apple credentials. Keep check mode read-only and validate all configured devices before any mutation.

## Maintainers

Update VERSION and CHANGELOG.md together. After CI passes on main, publish a GitHub release tagged v followed by the exact gem version. The release workflow reruns tests, verifies the tag and pushes via RubyGems trusted publishing. Configure the publisher for OrbitKit-io/fastlane-plugin-app_accessibility, release.yml and the rubygems environment. For the first push, create a pending publisher and set RUBYGEMS_OWNER_ID to the publisher account’s numeric ID. Clear that variable after the first push. To retry an unpublished version, dispatch release.yml against its original tag.
