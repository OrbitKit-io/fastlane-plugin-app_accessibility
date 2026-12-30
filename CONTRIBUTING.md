# Contributing to OrbitKit App Accessibility

Open an issue with your Ruby and fastlane versions, the expected behavior and a minimal reproduction. Use invented app IDs and redacted responses. Never attach API keys, bearer tokens, customer data or private reports.

## GitHub Flow

1. Fork the repository if you lack write access. Create a short-lived branch from the latest `main`, for example `git switch -c fix/report-path`.
2. Make one focused change, add tests and run the checks below. Push your branch with `git push -u origin HEAD`.
3. Open a pull request against `main`. Explain the user impact, how you tested it and any compatibility concerns. Use a draft PR for early feedback.
4. Address feedback on the same branch. Resolve conversations and bring the branch up to date with `main`. All required checks must pass on the latest revision.
5. A maintainer squash-merges the PR. GitHub removes merged branches in this repository. Sync your local `main` before starting another change.

## Local checks

Use Ruby 3.3 and Bundler. Run these commands from the checkout.

```sh
bundle install
bundle exec yard stats --fail-on-warning --list-undoc
bundle exec ruby examples/preview.rb
bundle exec ruby -e 'Dir["test/*_test.rb"].sort.each { |path| require_relative path }'
bundle exec fastlane run generate_app_accessibility config_path:generated.json
diff examples/accessibility_declarations.json generated.json
gem build fastlane-plugin-app_accessibility.gemspec --strict
```

Include offline tests and update the examples when changing the configuration format. Tests use synthetic records and require no Apple credentials. Keep check mode read-only and validate all configured devices before any mutation.

## OrbitKit review

Run Danger against your committed branch from the repository root with Ruby 3.3. Use your upstream remote in place of `origin` if you work from a fork.

```sh
git fetch origin main
BUNDLE_GEMFILE=.github/review/Gemfile bundle install
BUNDLE_GEMFILE=.github/review/Gemfile bundle exec danger dry_run --base=origin/main --head=HEAD
```

RuboCop checks Ruby files for lint and security issues. Fix those findings before merging. Danger also suggests tests, changelog entries and README updates when relevant. These reminders are advisory. The Actions summary includes details for all PRs. Internal branches also get a single updated comment, except for Dependabot.

## Where to start

| Change | File under lib/fastlane/plugin/app_accessibility |
| --- | --- |
| Fastfile arguments, help text or shared paths | actions/generate_app_accessibility.rb and actions/upload_app_accessibility.rb |
| Device families, feature flags or template validation | helper/configuration.rb |
| Authentication refresh and HTTP responses | helper/requests.rb |
| Comparison, planning and write verification | helper/declarations.rb |

Use [the action reference](docs/actions.md) for the integration contract. Preserve option names, shared values, report keys and read-only defaults across compatible releases. Add YARD documentation for public methods, including return types and side effects. Run `bundle exec yard doc` to browse the generated API locally in doc/index.html.

Use a focused pull request with the behavior change, tests and any compatibility implications. Follow the [OrbitKit code of conduct](https://github.com/OrbitKit-io/.github/blob/main/CODE_OF_CONDUCT.md) and report vulnerabilities [privately](SECURITY.md).

## Maintainers

Update VERSION and CHANGELOG.md together. After CI passes on the merged commit on `main`, publish a GitHub release from that commit tagged `v` followed by the exact gem version. Version tags cannot be moved or deleted. Only `v*` tags can deploy to the `rubygems` environment. The release workflow reruns tests, verifies the tag and pushes via RubyGems trusted publishing. Configure the publisher for OrbitKit-io/fastlane-plugin-app_accessibility, release.yml and the rubygems environment. For the first push, create a pending publisher and set RUBYGEMS_OWNER_ID to the publisher account’s numeric ID. Clear that variable after the first push. To retry an unpublished version, dispatch release.yml against its original tag.
