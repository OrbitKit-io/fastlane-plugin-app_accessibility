# Writing about App Accessibility for fastlane

[Download the 1280 × 640 cover](social.png) · [Wide README banner](banner.png) · [OrbitKit icon](../orbitkit.png) · [Editable artwork](artwork.html)

![App Accessibility for fastlane by OrbitKit. An accessibility figure with a checkmark illustrates the check, draft and publish workflow.](social.png)

## Short description

OrbitKit’s open-source fastlane plugin lets teams review App Store Accessibility Nutrition Labels in version control. It compares per-device decisions with App Store Connect, stages drafts and publishes matching declarations after approval.

## Reproducible demo

Use the [offline preview](../../examples/preview.rb) to demonstrate a change to the iPhone VoiceOver label. Run it from a checkout with Bundler. The values are synthetic. No Apple credentials, real app identifiers or live changes are involved.

For a tutorial, walk through the [example Fastfile](../../examples/Fastfile) and [read-only workflow](../../examples/check.yml). Explain how human evaluation informs a decision, then show how the plugin protects against publishing a stale draft.

## Links and attribution

- [Project and install guide](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility)
- [RubyGems package](https://rubygems.org/gems/fastlane-plugin-app_accessibility)
- [Release history](https://github.com/OrbitKit-io/fastlane-plugin-app_accessibility/releases)
- [OrbitKit](https://orbitkit.io)

Use the name **App Accessibility for fastlane** and credit **OrbitKit**. This is a community plugin. Avoid suggesting that Apple or fastlane certifies the plugin or that it evaluates an app’s accessibility.
