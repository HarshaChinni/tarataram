#!/bin/sh
set -eu

# ML Kit 1.0.3 supplies this model, but its Swift package doesn't copy it.
plugin_path=$(/usr/bin/ruby -rjson -e '
  plugins = JSON.parse(File.read(ARGV.fetch(0))).fetch("plugins").fetch("ios")
  plugin = plugins.find { |entry| entry.fetch("name") == "google_mlkit_text_recognition" }
  abort "ML Kit plugin path is missing. Run flutter pub get." unless plugin
  puts plugin.fetch("path")
' "$SRCROOT/../.flutter-plugins-dependencies")

bundle=LatinOCRResources.bundle
/usr/bin/ditto "$plugin_path/ios/google_mlkit_text_recognition/Sources/google_mlkit_text_recognition/$bundle" \
  "$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/$bundle"
