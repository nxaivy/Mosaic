# Mosaic

A native iOS MobileGestalt property-list editor.

## Requirements

- iOS 27.0 or later
- Xcode with the iOS 27 SDK
- XcodeGen

## Current scope

Mosaic currently edits a property-list file that the user explicitly imports through the iOS document picker. It can browse top-level keys, search values, edit supported scalar values, and export the result as an XML property list.

It does not access protected system files or apply changes directly to iOS. The app is designed around explicit file import/export while the editing interface and compatibility layer are developed.

## Build

Generate the Xcode project:

```sh
brew install xcodegen
cp images/App_Icon.png Assets.xcassets/AppIcon.appiconset/AppIcon.png
xcodegen generate
xcodebuild -project Mosaic.xcodeproj -scheme Mosaic -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO build
```

## GitHub Actions

Every push and pull request to `main`, as well as manual dispatches, runs the iOS build workflow. The workflow uploads an unsigned IPA as the `Mosaic-unsigned-ipa` artifact. The IPA must be signed before installation.

## License

Apache-2.0. See [LICENSE](LICENSE).
