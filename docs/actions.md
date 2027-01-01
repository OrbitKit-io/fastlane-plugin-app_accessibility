# OrbitKit App Accessibility · Action reference

[Install](../README.md#install) · [Fastfile](../examples/Fastfile) · [GitHub Actions](../examples/check.yml) · [Apple’s evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/)

## generate_app_accessibility

Create an [unreviewed configuration](../examples/accessibility_declarations.json) offline. This action creates missing directories and refuses to overwrite a file.

```ruby
generate_app_accessibility(families: "IPHONE,IPAD,MAC")
```

| Option | Default | Meaning |
| --- | --- | --- |
| families | IPHONE,IPAD | Comma-separated device families. Also accepts MAC, APPLE_TV, APPLE_WATCH and VISION. |
| config_path | fastlane/accessibility_declarations.json | Destination relative to the project root. |

Returns the path as a string. The checklist includes the features Apple offers on each device. Mac has no Larger Text label, and Apple TV and Apple Watch have no Voice Control label. Test all common tasks on each device, then replace every unreviewed feature with a boolean. Leave accessibilityUrl null to keep the existing URL.

## upload_app_accessibility

Authenticate with fastlane’s [app_store_connect_api_key](https://docs.fastlane.tools/actions/app_store_connect_api_key/) in the same lane. Start with a read-only comparison.

```ruby
report = upload_app_accessibility(
  app_id: ENV.fetch("ASC_APP_ID"),
  report_path: "artifacts/accessibility.json"
)

report.fetch("devices").each do |family, device|
  UI.message("#{family} has #{device.fetch('unreviewed').size} unreviewed features")
end
```

| Option | Default | Meaning |
| --- | --- | --- |
| app_id | Required | Numeric Apple ID as a string, distinct from the bundle identifier. |
| mode | check | One of check, draft or publish. |
| config_path | fastlane/accessibility_declarations.json | Local review decisions. |
| report_path | Omitted | Optional output file, separate from the configuration. |

The returned hash and optional JSON file contain the mode and a devices map. Each entry includes the draft and published values before changes, desired values and unreviewed keys. Missing declarations appear as null. Successful writes include the verified state.

### Release sequence

1. Run check to compare local decisions with Apple. Differences alone do not fail CI.
2. Run draft once every flag for every configured family is reviewed. Inspect the resulting drafts in App Store Connect.
3. Run publish explicitly to change the live listing. Each device needs a live version of the app on the App Store. A stale draft blocks the plan before writes. The app-wide HTTPS accessibilityUrl can change even if the labels already match.

Writes are separate requests. If a request fails, inspect the current state with check before retrying. Keep reports and credentials private.

## Terminal help

```sh
bundle exec fastlane action generate_app_accessibility
bundle exec fastlane action upload_app_accessibility
```

## Lane context

Since 0.2.0, successful actions expose paths for later steps in the same lane. Each action clears its own previous path before running. A check without a report path leaves the report key unset.

| SharedValues key | Set by | Value |
| --- | --- | --- |
| APP_ACCESSIBILITY_CONFIG_PATH | generate_app_accessibility | Path of the newly created checklist |
| APP_ACCESSIBILITY_REPORT_PATH | upload_app_accessibility | Path of the JSON file after a successful write |

```ruby
path = lane_context[SharedValues::APP_ACCESSIBILITY_REPORT_PATH]
UI.message("Report saved to #{path}") if path
```

The return value from upload_app_accessibility remains the report hash. Use it directly in the calling lane. The plugin keeps its contents out of shared lane context.
