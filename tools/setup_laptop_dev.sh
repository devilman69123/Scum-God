#!/usr/bin/env bash
# Install dependencies to playtest Scum God on a Linux laptop.
set -euo pipefail

GODOT_VERSION="4.4-stable"
GODOT_RELEASE="4.4-stable"
GODOT_DIR="${GODOT_DIR:-$HOME/bin}"
GODOT_BIN="$GODOT_DIR/godot"
TEMPLATE_VERSION="4.4.stable"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/$TEMPLATE_VERSION"
ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> Scum God laptop dev setup"
echo "    Project: $PROJECT_ROOT"

echo "==> Installing Linux runtime libraries for Godot..."
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends \
  libasound2t64 libpulse0 libfontconfig1 libxi6 libxcursor1 libxinerama1 \
  libxrandr2 libxrender1 libxext6 libxfixes3 libdbus-1-3 libudev1 \
  libgl1 libglx-mesa0 libvulkan1 mesa-vulkan-drivers \
  openjdk-17-jdk wget unzip curl ca-certificates \
  git

echo "==> Installing Godot $GODOT_VERSION..."
mkdir -p "$GODOT_DIR"
if [[ ! -x "$GODOT_BIN" ]]; then
  TMP="$(mktemp -d)"
  wget -q "https://github.com/godotengine/godot/releases/download/${GODOT_RELEASE}/Godot_v${GODOT_RELEASE}_linux.x86_64.zip" -O "$TMP/godot.zip"
  unzip -q "$TMP/godot.zip" -d "$TMP"
  install -m 755 "$TMP/Godot_v${GODOT_RELEASE}_linux.x86_64" "$GODOT_BIN"
  rm -rf "$TMP"
  echo "    Installed $GODOT_BIN"
else
  echo "    Godot already present at $GODOT_BIN"
fi
"$GODOT_BIN" --version

echo "==> Installing Godot export templates..."
mkdir -p "$TEMPLATE_DIR"
if [[ ! -f "$TEMPLATE_DIR/android_debug.apk" ]]; then
  TMP="$(mktemp -d)"
  wget -q "https://github.com/godotengine/godot/releases/download/${GODOT_RELEASE}/Godot_v${GODOT_RELEASE}_export_templates.tpz" -O "$TMP/templates.tpz"
  unzip -q "$TMP/templates.tpz" -d "$TMP"
  cp -a "$TMP/templates/." "$TEMPLATE_DIR/"
  rm -rf "$TMP"
  echo "    Templates installed to $TEMPLATE_DIR"
else
  echo "    Export templates already installed"
fi

echo "==> Installing Android SDK (for APK export / adb)..."
mkdir -p "$ANDROID_HOME/cmdline-tools"
if [[ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]]; then
  TMP="$(mktemp -d)"
  wget -q "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip" -O "$TMP/cmdline-tools.zip"
  unzip -q "$TMP/cmdline-tools.zip" -d "$TMP"
  rm -rf "$ANDROID_HOME/cmdline-tools/latest"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  mv "$TMP/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
  rm -rf "$TMP"
fi

export ANDROID_HOME
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$GODOT_DIR:$PATH"
yes | sdkmanager --licenses >/dev/null 2>&1 || true
sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"

echo "==> Configuring Godot editor settings for Android export..."
EDITOR_SETTINGS="$HOME/.config/godot/editor_settings-4.4.tres"
mkdir -p "$HOME/.config/godot"
if [[ ! -f "$EDITOR_SETTINGS" ]]; then
  godot --headless --path "$PROJECT_ROOT" --quit-after 1 >/dev/null 2>&1 || true
fi
if [[ -f "$EDITOR_SETTINGS" ]]; then
  sed -i "s|export/android/java_sdk_path = \".*\"|export/android/java_sdk_path = \"/usr/lib/jvm/java-17-openjdk-amd64\"|" "$EDITOR_SETTINGS"
  sed -i "s|export/android/android_sdk_path = \".*\"|export/android/android_sdk_path = \"$ANDROID_HOME\"|" "$EDITOR_SETTINGS"
else
  echo "    Warning: could not find $EDITOR_SETTINGS — set Java/Android SDK paths in Godot Editor Settings"
fi

echo "==> Installing Android build template in project..."
cd "$PROJECT_ROOT"
"$GODOT_BIN" --headless --path . --install-android-build-template 2>&1 | tail -3 || true

PROFILE="$HOME/.scumgod_dev_env"
cat > "$PROFILE" <<EOF
# Scum God dev environment — source this before playtesting/exporting
export GODOT_BIN="$GODOT_BIN"
export ANDROID_HOME="$ANDROID_HOME"
export JAVA_HOME="\${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk-amd64}"
export PATH="$GODOT_DIR:\$ANDROID_HOME/cmdline-tools/latest/bin:\$ANDROID_HOME/platform-tools:\$PATH"
EOF

echo "==> Verifying headless project load..."
cd "$PROJECT_ROOT"
"$GODOT_BIN" --headless --path . --script res://tools/startup_check.gd

echo ""
echo "Setup complete."
echo ""
echo "Desktop playtest:"
echo "  source $PROFILE"
echo "  cd $PROJECT_ROOT"
echo "  godot --path ."
echo "  # or open project.godot in Godot and press F5"
echo ""
echo "Headless smoke test:"
echo "  godot --headless --path . --script res://tools/startup_check.gd"
echo ""
echo "Export Android APK (optional):"
echo "  godot --headless --path . --export-release Android build/scum_god.apk"
echo "  adb install -r build/scum_god.apk"
