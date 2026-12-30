# OrbitKit · App Accessibility for fastlane

[![Test](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml/badge.svg)](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

Manage [App Store Accessibility Nutrition Labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/) from your fastlane workflow. Keep decisions in version control, review changes by device and publish the exact drafts you approved. Built by [OrbitKit](https://orbitkit.io).

## Install

Use Ruby 3.2 or later with Bundler and fastlane 2.232.1 or later. To install directly from GitHub, add this line to your project's `fastlane/Pluginfile`.

```ruby
gem "fastlane-plugin-app_accessibility", github: "OrbitKit-io/fastlane-plugin-app_accessibility", tag: "v0.1.0"
```

Ensure your Gemfile includes `eval_gemfile "fastlane/Pluginfile"`, then run `bundle install`. Commit the lockfile. Once the gem is available on RubyGems, you can instead run `bundle exec fastlane add_plugin app_accessibility`.

## Start offline

From the project root, generate a template for the devices you support.

```sh
bundle exec fastlane run generate_app_accessibility families:IPHONE,IPAD,MAC
```

The generator creates [fastlane/accessibility_declarations.json](examples/accessibility_declarations.json) and refuses to overwrite an existing file. It defaults to IPHONE and IPAD. Other choices include MAC, APPLE_TV, APPLE_WATCH and VISION.

Evaluate your app's common tasks against Apple's criteria on each device family. The plugin records your findings and cannot determine compliance. Each feature starts as `null` (unreviewed). Set each to `true` or `false` after testing.

| Feature | JSON field |
| --- | --- |
| VoiceOver | supportsVoiceover |
| Voice Control | supportsVoiceControl |
| Larger Text | supportsLargerText |
| Dark Interface | supportsDarkInterface |
| Differentiate Without Color Alone | supportsDifferentiateWithoutColorAlone |
| Sufficient Contrast | supportsSufficientContrast |
| Reduced Motion | supportsReducedMotion |
| Captions | supportsCaptions |
| Audio Descriptions | supportsAudioDescriptions |

## Connect to Apple

Copy the lane from [examples/Fastfile](examples/Fastfile). Set ASC_APP_ID to the numeric App Store ID, ASC_KEY_ID and ASC_ISSUER_ID to the team API key identifiers and ASC_KEY_CONTENT to the base64-encoded key. Keep credentials in a secret manager. The plugin uses the token set by `app_store_connect_api_key`.

```sh
bundle exec fastlane ios accessibility
```

| Mode | Behavior |
| --- | --- |
| check (default) | Reads draft and live values, prints differences and counts unreviewed fields. Differences alone do not fail the lane. |
| draft | Creates or updates drafts for changed devices. Requires all nine booleans for every configured device. |
| publish | Publishes only matching drafts. Skips matching live records with no draft. A missing or stale required draft stops the entire plan before writing. |

Run `bundle exec fastlane ios accessibility mode:draft` and inspect each draft in App Store Connect. When ready to change the live listing, run `bundle exec fastlane ios accessibility mode:publish`. An optional HTTPS `accessibilityUrl` is applied to the app only during publish, even when no device changes. Leave it null to preserve the existing URL.

Apple processes writes individually. If a request fails, rerun check and inspect the current state before retrying. Avoid concurrent edits.

## CI and reports

[Example GitHub workflow](examples/check.yml) runs a read-only comparison on demand. Copy it into .github/workflows and configure the variable and secrets referenced there. The example assumes main is your trusted branch.

`upload_app_accessibility` takes a required string `app_id`, optional `mode`, `config_path` and `report_path`. It returns a hash and optionally writes the same JSON on success. Each device includes the original published and draft values, desired flags, unreviewed keys and the verified state after a write. Treat reports as internal review material.

[Apple API reference](https://developer.apple.com/documentation/appstoreconnectapi/accessibility-declarations) · [Contribute](CONTRIBUTING.md) · [Release notes](CHANGELOG.md) · [MIT license](LICENSE)
