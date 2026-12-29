- Generate the Xcode project after changing `project.yml` or adding files: `xcodegen generate`
- Test: `xcodebuild test -scheme __NAME__ -destination 'platform=iOS Simulator,name=<installed iPhone>'`
- List installed simulators: `xcrun simctl list devices available`

`project.yml` is the source of truth. The `.xcodeproj` is generated and not committed.
