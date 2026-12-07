#!/bin/bash
# Animation VERSUS - Local Android APK Build Script
# Run this on a desktop machine with Godot 4.7+ and Android SDK installed

set -e

GODOT_VERSION="4.7.2-stable"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${PROJECT_DIR}/builds"
EXPORT_NAME="AnimationVERSUS"

echo "=========================================="
echo "Animation VERSUS - Android APK Builder"
echo "=========================================="
echo "Project: ${PROJECT_DIR}"
echo "Build dir: ${BUILD_DIR}"
echo ""

# Check for Godot
if ! command -v godot &> /dev/null; then
    echo "ERROR: Godot not found in PATH"
    echo "Install Godot ${GODOT_VERSION} from https://godotengine.org/download"
    exit 1
fi

GODOT_VER=$(godot --version | head -1)
echo "Found Godot: ${GODOT_VER}"

# Check for Android SDK
if [ -z "${ANDROID_HOME}" ] && [ -z "${ANDROID_SDK_ROOT}" ]; then
    echo "WARNING: ANDROID_HOME not set. Godot will try to find Android SDK automatically."
fi

# Create build directory
mkdir -p "${BUILD_DIR}"

# Build type
BUILD_TYPE="${1:-debug}"

if [ "${BUILD_TYPE}" = "release" ]; then
    echo "Building RELEASE APK..."
    if [ ! -f "${PROJECT_DIR}/release.keystore" ]; then
        echo "ERROR: release.keystore not found!"
        echo "Create one with: keytool -genkeypair -v -keystore release.keystore -alias release -keyalg RSA -keysize 2048 -validity 10000"
        exit 1
    fi
    godot --headless --export-release "Android" "${BUILD_DIR}/${EXPORT_NAME}-release.apk"
    APK_PATH="${BUILD_DIR}/${EXPORT_NAME}-release.apk"
else
    echo "Building DEBUG APK..."
    # Create debug keystore if needed
    if [ ! -f "${PROJECT_DIR}/debug.keystore" ]; then
        echo "Creating debug keystore..."
        keytool -genkeypair -v \
            -keystore "${PROJECT_DIR}/debug.keystore" \
            -alias androiddebugkey \
            -keyalg RSA \
            -keysize 2048 \
            -validity 10000 \
            -storepass android \
            -keypass android \
            -dname "CN=Android Debug,O=Android,C=US"
    fi
    godot --headless --export-debug "Android" "${BUILD_DIR}/${EXPORT_NAME}-debug.apk"
    APK_PATH="${BUILD_DIR}/${EXPORT_NAME}-debug.apk"
fi

# Verify APK
if command -v apksigner &> /dev/null; then
    echo "Verifying APK..."
    apksigner verify --print-certs "${APK_PATH}"
fi

if command -v aapt2 &> /dev/null; then
    echo "APK info:"
    aapt2 dump badging "${APK_PATH}" | head -30
fi

echo ""
echo "=========================================="
echo "Build successful!"
echo "APK: ${APK_PATH}"
echo "Size: $(du -h "${APK_PATH}" | cut -f1)"
echo "=========================================="

# Offer to install if device connected
if command -v adb &> /dev/null; then
    DEVICES=$(adb devices | grep -v "List" | grep "device$" | wc -l)
    if [ "${DEVICES}" -gt 0 ]; then
        read -p "Install on connected device? (y/N) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            adb install -r "${APK_PATH}"
            echo "Installed! Launching..."
            adb shell monkey -p com.avgs.animationversus -c android.intent.category.LAUNCHER 1
        fi
    fi
fi
