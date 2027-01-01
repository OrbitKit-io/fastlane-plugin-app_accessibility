# App Accessibility for fastlane

![OrbitKit App Accessibility for fastlane. An accessibility figure in a blue orbit with a checkmark.](docs/media/banner.png)

[![RubyGems version](https://img.shields.io/gem/v/fastlane-plugin-app_accessibility?color=7357db&label=RubyGems)](https://rubygems.org/gems/fastlane-plugin-app_accessibility)
[![Test suite](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml/badge.svg)](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml)
[![Ruby 3.3 and later](https://img.shields.io/badge/Ruby-3.3%2B-b53741)](#install)
[![MIT license](https://img.shields.io/badge/license-MIT-187d65)](LICENSE)

**Review App Store Accessibility Nutrition Labels in a pull request.** Keep a JSON checklist for each device family, compare it with App Store Connect, and publish only a draft that matches the file. Built by [OrbitKit](https://orbitkit.io).

[Install](#install) · [Try it offline](#try-it-offline) · [Connect to Apple](#connect-to-apple) · [Action reference](#action-reference) · [Checklist](#record-the-review) · [Reports](#read-the-report) · [CI](#use-it-in-ci) · [Troubleshooting](#troubleshooting) · [Release notes](CHANGELOG.md)

## What changes on the App Store?

Suppose your team has verified VoiceOver support on iPhone. You change one line in the iPhone checklist.

```diff
- "supportsVoiceover": null,
+ "supportsVoiceover": true,
```

The default check compares that decision with Apple’s records. Here’s the output for an example app with eight features still awaiting review.

```text
IPHONE draft=false published=true unreviewed=8
  published supportsVoiceover: false -> true
```

The live label still says `false`. Your team can review the change now and finish testing before it creates a draft.

| Mode | What happens | Writes to Apple |
| --- | --- | --- |
| **check** · default | Compare local decisions with published and draft values. Unreviewed fields are allowed. | None |
| **draft** | Stage changed families after every configured feature has a decision. | Drafts only |
| **publish** | Verify every required draft matches the file before sending the first update. Skip matching live records without a draft. | Live labels and optional accessibility URL |

Apple publishes labels only for devices that have a live version of your app on the App Store. You can change a published label later, but Apple only lets you delete drafts.

> [!IMPORTANT]
> Your team evaluates the app against [Apple’s accessibility criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/). The plugin manages the declarations. It cannot test your app or certify accessibility.

## Install

Use Ruby 3.3 or later, Bundler and a project with fastlane 2.232.1 or later in the 2.x series. fastlane 2.243 and later need Ruby 3.3. With Ruby 3.2, Bundler installs an older fastlane. From the project root, run

```sh
bundle exec fastlane add_plugin app_accessibility
```

Commit `Gemfile`, `Gemfile.lock` and `fastlane/Pluginfile` together. Run `bundle install` on other machines.

Both actions support fastlane’s `ios` and `mac` platforms. A lane’s platform does not select the device families. The checklist does.

To update an existing installation, run `bundle update fastlane-plugin-app_accessibility` and review the lockfile changes. To see help for the version installed in your project, run

```sh
bundle exec fastlane action generate_app_accessibility
bundle exec fastlane action upload_app_accessibility
```

## Try it offline

From your app’s project root, generate a checklist once. No Apple account is needed.

```sh
bundle exec fastlane run generate_app_accessibility families:IPHONE,IPAD,MAC
```

Open `fastlane/accessibility_declarations.json` and review each device separately. Commit your checklist so reviewers can see exactly which claims change. Keep generated reports out of source control.

To reproduce the comparison above, clone this repository, run `bundle install`, then run the [offline example](examples/preview.rb).

```sh
bundle exec ruby examples/preview.rb
```

## Record the review

Here is a complete, valid **check** input for the opening example. VoiceOver has been reviewed on iPhone. The remaining eight decisions are open.

```json
{
  "devices": {
    "IPHONE": {
      "supportsVoiceover": true,
      "supportsVoiceControl": null,
      "supportsLargerText": null,
      "supportsDarkInterface": null,
      "supportsDifferentiateWithoutColorAlone": null,
      "supportsSufficientContrast": null,
      "supportsReducedMotion": null,
      "supportsCaptions": null,
      "supportsAudioDescriptions": null
    }
  },
  "accessibilityUrl": null
}
```

- **Devices** — Include at least one of `IPHONE`, `IPAD`, `MAC`, `APPLE_TV`, `APPLE_WATCH` or `VISION`. Use the exact uppercase names in JSON. Leave out `MAC` and `VISION` if your app only runs there as an iPhone or iPad app, because [Apple shows your iPhone or iPad labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/). Omitted families are untouched. Removing a family from the file leaves its remote declarations in place.
- **Features** — Include every key Apple offers on that device. That’s nine on iPhone, iPad and Apple Vision Pro, and eight on Mac, Apple TV and Apple Watch. The generator writes the right list for each. Set `true` for supported or `false` for unsupported after evaluating common tasks. Use literal JSON booleans. A `null` decision is allowed only in `check` and is excluded from comparisons. Both write modes require decisions for every configured family.
- **Accessibility URL** — Optionally set `accessibilityUrl` to a full HTTPS address with a host and no embedded credentials, such as `https://example.org/accessibility`. Omit it or leave it `null` to skip URL comparison and preserve the current value. The plugin has no URL removal operation.

Only `devices` and `accessibilityUrl` are accepted at the top level. Keep review notes in the pull request. See the [default two-family checklist](examples/accessibility_declarations.json).

<details>
<summary>All nine Apple feature keys and the devices that have them</summary>

| Feature | JSON field | Devices |
| --- | --- | --- |
| VoiceOver | supportsVoiceover | All |
| Voice Control | supportsVoiceControl | All except Apple TV and Apple Watch |
| Larger Text | supportsLargerText | All except Mac |
| Dark Interface | supportsDarkInterface | All |
| Differentiate Without Color Alone | supportsDifferentiateWithoutColorAlone | All |
| Sufficient Contrast | supportsSufficientContrast | All |
| Reduced Motion | supportsReducedMotion | All |
| Captions | supportsCaptions | All |
| Audio Descriptions | supportsAudioDescriptions | All |

The list comes from [Apple’s compatibility table](https://developer.apple.com/documentation/appstoreconnectapi/configuring-accessibility-declarations). App Store Connect refuses a feature the device doesn’t have, whatever its value.

</details>

## Connect to Apple

Set these variables in the environment running fastlane. The example reads them explicitly. You can use your own variable names in your Fastfile.

| Variable | Value |
| --- | --- |
| `ASC_APP_ID` | The app’s numeric Apple ID as a string, such as `"1234567890"`. A bundle identifier will fail validation. |
| `ASC_KEY_ID` | Key ID for an App Store Connect team API key with access to the app and the requested operation. |
| `ASC_ISSUER_ID` | Issuer ID for that team. |
| `ASC_KEY_CONTENT` | Base64 encoding of the entire private `.p8` file. Treat this value like the original key. |

Keep the key settings in a secret manager. Never commit a key or paste it into an issue. Copy this [complete example](examples/Fastfile) into `fastlane/Fastfile`. If you already have an iOS platform block, add just the lane inside it.

```ruby
default_platform(:ios)

platform :ios do
  desc "Compare, stage or publish reviewed accessibility declarations"
  lane :accessibility do |options|
    app_store_connect_api_key(
      key_id: ENV.fetch("ASC_KEY_ID"),
      issuer_id: ENV.fetch("ASC_ISSUER_ID"),
      key_content: ENV.fetch("ASC_KEY_CONTENT"),
      is_key_content_base64: true
    )
    upload_app_accessibility(
      app_id: ENV.fetch("ASC_APP_ID"),
      mode: options.fetch(:mode, "check"),
      config_path: "fastlane/accessibility_declarations.json",
      report_path: "artifacts/accessibility-report.json"
    )
  end
end
```

The upload action reads the active Spaceship token, including in read-only mode. Run [app_store_connect_api_key](https://docs.fastlane.tools/actions/app_store_connect_api_key/) in the same lane with token setup enabled. The plugin refreshes an expired token before a request.

### From review to release

1. **Compare** with `bundle exec fastlane ios accessibility`. Differences alone do not fail the lane.
2. **Stage** with `bundle exec fastlane ios accessibility mode:draft`. Inspect each device family in App Store Connect. The plugin’s tests use a stand-in for Apple’s API, not a live account, so don’t skip this before your first publish.
3. **Publish** with `bundle exec fastlane ios accessibility mode:publish` after approval. This affects the live listing.

> [!WARNING]
> A configured HTTPS `accessibilityUrl` changes the app-wide URL on publish even when no labels change. Leave it null to keep the current URL. Apple processes writes individually. If a request fails, run check again before retrying.

## Action reference

All options are strings. Relative paths resolve from the project root when fastlane runs an action. When opening a returned path in Ruby inside `fastlane/Fastfile`, use `File.expand_path(path, "..")` for a standard project layout, or pass absolute paths throughout.

### generate_app_accessibility

Create a new checklist offline. The action creates parent directories and opens a new file with owner-only permissions. It refuses to overwrite existing work. To add a device later, generate a separate template and copy the new family into the reviewed file.

```ruby
path = generate_app_accessibility(
  families: "APPLE_TV,VISION",
  config_path: "tmp/new-families.json"
)
```

| Option | Default | Behavior |
| --- | --- | --- |
| `families` | `"IPHONE,IPAD"` | Comma-separated list. The generator trims whitespace and uppercases each name. Empty, unknown and duplicate entries fail. |
| `config_path` | `"fastlane/accessibility_declarations.json"` | Destination for the new checklist. |

Returns the output path as a Ruby `String`. All feature values and the URL start as `null`. Keep generation out of recurring release lanes.

### upload_app_accessibility

Compare the checklist with App Store Connect, optionally stage or publish, and return a Ruby `Hash` with string keys. The shortest read-only call after authentication is

```ruby
report = upload_app_accessibility(app_id: ENV.fetch("ASC_APP_ID"))
```

| Option | Default | Behavior |
| --- | --- | --- |
| `app_id` | **Required** | Numeric Apple ID for the target app, supplied as a string. |
| `config_path` | `"fastlane/accessibility_declarations.json"` | Existing [checklist](#record-the-review) to read. |
| `mode` | `"check"` | Accepts exactly `"check"`, `"draft"` or `"publish"`. |
| `report_path` | Omitted | Write the returned report as formatted JSON after success. Creates parent directories and replaces an existing report. Must be separate from the checklist. |

#### How the plugin decides what to write

`check` always reads remote declarations without changing them. For each configured family, the two write modes compare every flag Apple offers on that device against the file.

| Remote state | `draft` | `publish` |
| --- | --- | --- |
| No draft, published values match | Skip | Skip |
| No draft, published values differ or are missing | Create a draft | Stop before writing |
| Draft matches | Skip | Publish the draft |
| Draft differs, even if published values match | Replace the draft’s flags | Stop before writing |

The plugin plans all families before writing. Review any edits made in App Store Connect before staging again. Each declaration response must match the expected device, state and flags. A changed URL is sent last during publication. There is no automatic rollback or retry.

## Read the report

The return value and optional JSON file have the same structure. In the opening output, `draft=false` means there is no draft and `published=true` means a published record exists. Neither value describes VoiceOver support.

| Field | Meaning |
| --- | --- |
| `mode` | Requested mode. |
| `devices` | Map keyed by configured device family. Each entry has the fields below. |
| `urlChanged` | Present when a URL is configured. Compares the requested URL with the value **before** writes. |
| `urlUpdated` | Present and true only after a successful URL update. |

| Field inside each device | Meaning |
| --- | --- |
| `published` and `draft` | Feature maps from Apple **before** the run’s writes, or `null` for a missing declaration. |
| `desired` | Feature map from the local checklist, including any undecided values. |
| `unreviewed` | Array of feature keys still set to `null`. An empty array means every feature has a decision. |
| `verified` | Appears only for a declaration written and verified in this run. Either `"DRAFT"` or `"PUBLISHED"`. |

Run `check` again to capture a fresh snapshot after publication. A failed run can leave a previous report on disk. Only consume an artifact from a successful run.

### Lane context

Since v0.2.0 each action clears its own path at the start and sets it after successfully writing the file. The contents stay out of lane context.

| Key in `lane_context` | Value |
| --- | --- |
| `SharedValues::APP_ACCESSIBILITY_CONFIG_PATH` | Path returned by the generator. |
| `SharedValues::APP_ACCESSIBILITY_REPORT_PATH` | Saved report path. Unset when `report_path` is omitted. |

```ruby
path = lane_context[SharedValues::APP_ACCESSIBILITY_REPORT_PATH]
UI.message("Report saved to #{path}") if path
```

## Use it in CI

The default comparison succeeds even when flags differ or reviews are incomplete. To block a release on missing decisions, use this read-only check after authentication in a separate review lane.

```ruby
report = upload_app_accessibility(
  app_id: ENV.fetch("ASC_APP_ID"),
  mode: "check",
  report_path: "artifacts/accessibility-report.json"
)
pending = report.fetch("devices").select { |_, device| device.fetch("unreviewed").any? }
UI.user_error!("Review required for #{pending.keys.join(', ')}") if pending.any?
```

<details>
<summary>GitHub Actions workflow for the original Fastfile</summary>

Save this as `.github/workflows/accessibility.yml`. Set `ASC_APP_ID` as a repository variable and the three key settings as secrets. Run it manually on `main` from the Actions tab. Only use trusted code with these credentials. The report includes unpublished decisions, so check who can download workflow artifacts before enabling uploads.

```yaml
name: Check accessibility labels
on: workflow_dispatch
permissions:
  contents: read
jobs:
  compare:
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - uses: ruby/setup-ruby@v1
        with:
          ruby-version: '3.3'
          bundler-cache: true
      - run: bundle exec fastlane ios accessibility mode:check
        env:
          ASC_APP_ID: ${{ vars.ASC_APP_ID }}
          ASC_KEY_ID: ${{ secrets.ASC_KEY_ID }}
          ASC_ISSUER_ID: ${{ secrets.ASC_ISSUER_ID }}
          ASC_KEY_CONTENT: ${{ secrets.ASC_KEY_CONTENT }}
      - uses: actions/upload-artifact@v4
        with:
          name: accessibility-report
          path: artifacts/accessibility-report.json
          if-no-files-found: error
          retention-days: 7
```

[Download the workflow](examples/check.yml)

</details>

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| fastlane cannot find the action | Run `bundle install` and use `bundle exec fastlane action upload_app_accessibility` from the project root. |
| Apple rejects authentication | Run the API key action first in the same lane. Confirm the key can access this app. |
| A draft is stale | Compare the remote draft with the reviewed file. Resolve edits, stage again and inspect the result. |
| A feature is unreviewed | Finish that device’s evaluation. Avoid filling unknown fields with false to unblock publication. |
| The generator refuses to overwrite a file | Reuse your existing checklist or choose a new `config_path`. |
| Validation fails | Check the family spelling, the exact feature keys for that device, boolean types and HTTPS URL. Use the generated template as a reference. |
| Apple has no label for that device | Delete the line from that device. Mac has no Larger Text label. Apple TV and Apple Watch have no Voice Control label. |
| Apple refuses to publish a device | Confirm that the app has a live version on the App Store for that device. |
| Multiple declarations or an incomplete response | The plugin stops on duplicate states or more pages of results. Inspect App Store Connect before proceeding. |
| A write times out or verification fails | Run `check` against the same app and checklist. Review what changed before retrying. Earlier writes may have succeeded. |
| No JSON report appears | Supply a writable `report_path` distinct from the checklist and confirm the action completed. |

## Project resources

[Step-by-step tutorial](https://orbitkit.io/blog/app-store-accessibility-labels-fastlane/) · [API reference](docs/actions.md) · [Apple API](https://developer.apple.com/documentation/appstoreconnectapi/accessibility-declarations) · [Writing about the plugin](docs/media/README.md)

[Contribute](CONTRIBUTING.md) · [Report a bug](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/issues/new/choose) · [Security policy](SECURITY.md) · [Code of conduct](https://github.com/OrbitKit-io/.github/blob/main/CODE_OF_CONDUCT.md)

An independent, community-maintained fastlane plugin from [OrbitKit](https://orbitkit.io). Released under the [MIT license](LICENSE).

<p align="center"><strong>Made with 🌲🌲🌲 in Cascadia</strong></p>
