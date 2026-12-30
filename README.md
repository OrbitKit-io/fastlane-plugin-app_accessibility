# App Accessibility for fastlane

![OrbitKit App Accessibility for fastlane. An accessibility figure in a blue orbit with a checkmark.](docs/media/banner.png)

[![RubyGems version](https://img.shields.io/gem/v/fastlane-plugin-app_accessibility?color=7357db&label=RubyGems)](https://rubygems.org/gems/fastlane-plugin-app_accessibility)
[![Test suite](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml/badge.svg)](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/actions/workflows/test.yml)
[![Ruby 3.2 and later](https://img.shields.io/badge/Ruby-3.2%2B-b53741)](#install)
[![MIT license](https://img.shields.io/badge/license-MIT-187d65)](LICENSE)

**Review App Store Accessibility Nutrition Labels in a pull request.** Keep a JSON checklist for each device family, compare it with App Store Connect, and publish the draft your team reviewed. Built by [OrbitKit](https://orbitkit.io).

[Install](#install) · [Try it offline](#try-it-offline) · [Connect to Apple](#connect-to-apple) · [Action reference](docs/actions.md) · [CI example](examples/check.yml) · [Release notes](CHANGELOG.md)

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

> [!IMPORTANT]
> Your team evaluates the app against [Apple’s accessibility criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/). The plugin manages the declarations. It cannot test your app or certify accessibility.

## Install

Use Ruby 3.2 or later, Bundler and a project with fastlane 2.232.1 or later in the 2.x series. From the project root, run

```sh
bundle exec fastlane add_plugin app_accessibility
```

Commit `Gemfile`, `Gemfile.lock` and `fastlane/Pluginfile` together. Run `bundle install` on other machines.

## Try it offline

Generate a checklist for the device families your app supports. No Apple account is needed.

```sh
bundle exec fastlane run generate_app_accessibility families:IPHONE,IPAD,MAC
```

The generator creates [fastlane/accessibility_declarations.json](examples/accessibility_declarations.json) and refuses to overwrite it. Omit `families` for iPhone and iPad. Choose from `IPHONE`, `IPAD`, `MAC`, `APPLE_WATCH`, `APPLE_TV` and `VISION`.

To reproduce the comparison above, clone this repository, run `bundle install`, then run the [offline example](examples/preview.rb).

```sh
bundle exec ruby examples/preview.rb
```

### Record the review

Each feature begins as `null` (unreviewed). Record `true` for supported or `false` for unsupported after testing common tasks on that device. Keep the field names exactly as generated.

<details>
<summary>All nine Apple feature keys</summary>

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

</details>

## Connect to Apple

Copy the [example lane](examples/Fastfile) into your Fastfile. The lane authenticates with [app_store_connect_api_key](https://docs.fastlane.tools/actions/app_store_connect_api_key/) and calls the plugin.

```ruby
upload_app_accessibility(
  app_id: ENV.fetch("ASC_APP_ID"),
  mode: options.fetch(:mode, "check"),
  report_path: "artifacts/accessibility-report.json"
)
```

Set `ASC_APP_ID` to the app’s numeric Apple ID. Keep `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_CONTENT` in your secret manager. The example expects a base64-encoded team API key. Never commit a signing key or paste credentials into an issue.

### From review to release

1. **Compare** with `bundle exec fastlane ios accessibility`. Differences alone do not fail the lane.
2. **Stage** with `bundle exec fastlane ios accessibility mode:draft`. Inspect each device family in App Store Connect.
3. **Publish** with `bundle exec fastlane ios accessibility mode:publish` after approval. This affects the live listing.

> [!WARNING]
> A configured HTTPS `accessibilityUrl` changes the app-wide URL on publish even when no labels change. Leave it null to keep the current URL. Apple processes writes individually. If a request fails, run check again before retrying.

## Use it in CI

The [GitHub Actions workflow](examples/check.yml) runs a read-only comparison on demand and uploads an internal JSON report. The action also returns a Ruby hash. Use it to enforce a team policy, such as requiring a complete review before release.

```ruby
report = upload_app_accessibility(app_id: ENV.fetch("ASC_APP_ID"))
pending = report.fetch("devices").select { |_, device| device.fetch("unreviewed").any? }
UI.user_error!("Review required for #{pending.keys.join(', ')}") if pending.any?
```

Starting in 0.2.0, later steps can retrieve the generated checklist and report paths through [fastlane lane context](docs/actions.md#lane-context). Only paths are shared automatically.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| fastlane cannot find the action | Run `bundle install` and use `bundle exec fastlane action upload_app_accessibility` from the project root. |
| Apple rejects authentication | Run the API key action first in the same lane. Confirm the key can access this app. |
| A draft is stale | Compare the remote draft with the reviewed file. Resolve edits, stage again and inspect the result. |
| A feature is unreviewed | Finish that device’s evaluation. Avoid filling unknown fields with false to unblock publication. |

## Project resources

[API reference](docs/actions.md) · [Apple API](https://developer.apple.com/documentation/appstoreconnectapi/accessibility-declarations) · [Writing about the plugin](docs/media/README.md)

[Contribute](CONTRIBUTING.md) · [Report a bug](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/issues/new/choose) · [Security policy](SECURITY.md) · [Code of conduct](https://github.com/OrbitKit-io/.github/blob/main/CODE_OF_CONDUCT.md)

An independent, community-maintained fastlane plugin from [OrbitKit](https://orbitkit.io). Released under the [MIT license](LICENSE).
