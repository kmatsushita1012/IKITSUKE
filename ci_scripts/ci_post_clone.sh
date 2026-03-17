#!/bin/sh
set -eu

# Xcode Cloud: allow Swift macros from SPM packages in non-interactive CI builds.
defaults write com.apple.dt.Xcode IDESkipMacroFingerprintValidation -bool YES
defaults write com.apple.dt.Xcode IDESkipPackagePluginFingerprintValidation -bool YES

# Optional but helpful in CI to make SPM failures visible earlier.
xcodebuild -resolvePackageDependencies \
  -project IKITSUKE.xcodeproj \
  -scheme IKITSUKE
