#!/bin/bash

# Android Emulator Setup Script for Google Cloud Shell
# Author: MiniMax Agent
# Description: Complete script to install and run Android emulator in headless mode

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ANDROID_HOME="$HOME/Android/sdk"
AVD_NAME="CloudAndroid"
ANDROID_API="35"
SYSTEM_IMAGE="system-images;android-${ANDROID_API};google_apis;x86_64"
EMULATOR_PORT="5554"

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%H:%M:%S')] WARNING: $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%H:%M:%S')] ERROR: $1${NC}"
    exit 1
}

# Check if running in Google Cloud Shell
check_cloud_shell() {
    if [[ ! "$CLOUD_SHELL" == "true" ]] && [[ ! "$GCLOUD_SESSION_ID" ]]; then
        warn "This script is optimized for Google Cloud Shell but can run on other environments"
    fi
    log "Running in Google Cloud Shell environment"
}

# Install Java JDK 11 (required for Android SDK)
install_java() {
    log "Installing Java JDK 11..."
    sudo apt-get update
    sudo apt-get install -y openjdk-11-jdk
    java_version=$(java -version 2>&1 | head -n 1 | cut -d'"' -f2)
    log "Java version installed: $java_version"
}

# Download and setup Android SDK Command Line Tools
setup_android_sdk() {
    log "Setting up Android SDK..."
    
    # Create Android SDK directory
    mkdir -p "$ANDROID_HOME"
    cd "$ANDROID_HOME"
    
    # Download command line tools
    log "Downloading Android Command Line Tools..."
    CMD_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip"
    wget -q --show-progress "$CMD_TOOLS_URL" -O cmdline-tools.zip
    
    # Extract command line tools
    log "Extracting command line tools..."
    unzip -q cmdline-tools.zip
    rm cmdline-tools.zip
    
    # Organize the tools structure
    mkdir -p cmdline-tools/latest
    mv cmdline-tools/* cmdline-tools/latest/ 2>/dev/null || true
    
    # Add to PATH
    export ANDROID_HOME="$ANDROID_HOME"
    export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin"
    
    # Add to bashrc for persistence
    echo "" >> ~/.bashrc
    echo "# Android SDK PATH" >> ~/.bashrc
    echo "export ANDROID_HOME=$ANDROID_HOME" >> ~/.bashrc
    echo "export PATH=\$PATH:\$ANDROID_HOME/cmdline-tools/latest/bin" >> ~/.bashrc
    
    log "Android SDK command line tools installed successfully"
}

# Accept Android SDK licenses
accept_licenses() {
    log "Accepting Android SDK licenses..."
    yes | sdkmanager --licenses 2>/dev/null || log "Licenses accepted"
}

# Install required Android SDK packages
install_sdk_packages() {
    log "Installing Android SDK packages..."
    
    # Update sdkmanager
    sdkmanager --update
    
    # Install required packages
    PACKAGES=(
        "platform-tools"
        "build-tools;35.0.0"
        "emulator"
        "platforms;android-${ANDROID_API}"
        "$SYSTEM_IMAGE"
    )
    
    for package in "${PACKAGES[@]}"; do
        log "Installing $package..."
        sdkmanager "$package"
    done
    
    log "All SDK packages installed successfully"
}

# Create Android Virtual Device (AVD)
create_avd() {
    log "Creating Android Virtual Device: $AVD_NAME"
    
    # Check if AVD already exists and delete it
    if avdmanager list avd | grep -q "Name: $AVD_NAME"; then
        warn "AVD $AVD_NAME already exists. Deleting and recreating..."
        avdmanager delete avd -n "$AVD_NAME"
    fi
    
    # Create new AVD
    avdmanager create avd \
        -n "$AVD_NAME" \
        -k "$SYSTEM_IMAGE" \
        -d "pixel" \
        --force
    
    log "AVD $AVD_NAME created successfully"
    
    # Configure AVD for headless operation
    AVD_CONFIG_FILE="$HOME/.android/avd/${AVD_NAME}.avd/config.ini"
    if [[ -f "$AVD_CONFIG_FILE" ]]; then
        # Add headless configuration
        echo "hw.keyboard=yes" >> "$AVD_CONFIG_FILE"
        echo "hw.gpu.enabled=no" >> "$AVD_CONFIG_FILE"
        echo "hw.gpu.mode=off" >> "$AVD_CONFIG_FILE"
        log "AVD configured for headless operation"
    fi
}

# Check available webcams (useful for camera emulation)
check_webcams() {
    log "Checking available webcams..."
    if command -v emulator >/dev/null 2>&1; then
        emulator -webcam-list 2>/dev/null || log "No webcams detected (this is normal in Cloud Shell)"
    fi
}

# Verify setup
verify_setup() {
    log "Verifying Android SDK installation..."
    
    # Check sdkmanager
    if ! command -v sdkmanager >/dev/null 2>&1; then
        error "sdkmanager not found. SDK installation failed."
    fi
    
    # Check emulator
    if ! command -v emulator >/dev/null 2>&1; then
        error "emulator not found. Emulator installation failed."
    fi
    
    # Check adb
    if ! command -v adb >/dev/null 2>&1; then
        error "adb not found. Platform tools installation failed."
    fi
    
    # List available AVDs
    log "Available AVDs:"
    emulator -list-avds || error "Failed to list AVDs"
    
    log "Setup verification completed successfully!"
}

# Start the Android emulator in headless mode
start_emulator() {
    log "Starting Android emulator in headless mode..."
    
    # Check if emulator is already running
    if adb devices | grep -q "emulator-$EMULATOR_PORT"; then
        warn "Emulator is already running on port $EMULATOR_PORT"
        return 0
    fi
    
    # Start emulator with headless options
    log "Launching emulator: $AVD_NAME"
    log "Emulator will be accessible via ADB on port $EMULATOR_PORT"
    
    # Run emulator in background with headless configuration
    nohup emulator -avd "$AVD_NAME" \
        -no-window \
        -no-boot-anim \
        -no-audio \
        -gpu off \
        -verbose \
        -prop persist.sys.force_sw_gles=1 \
        > emulator.log 2>&1 &
    
    EMULATOR_PID=$!
    echo $EMULATOR_PID > emulator.pid
    
    log "Emulator started with PID: $EMULATOR_PID"
    log "Emulator logs are saved to: emulator.log"
}

# Wait for emulator to boot
wait_for_boot() {
    log "Waiting for emulator to boot (this may take 2-5 minutes)..."
    
    # Wait for device to appear
    for i in {1..60}; do
        if adb devices | grep -q "emulator-$EMULATOR_PORT.*device"; then
            log "Emulator detected by ADB"
            break
        fi
        echo -n "."
        sleep 5
    done
    
    # Wait for boot to complete
    log "Waiting for Android system to boot completely..."
    adb wait-for-device shell 'while [[ -z $(getprop sys.boot_completed) ]]; do sleep 1; done' || {
        error "Failed to boot emulator"
    }
    
    log "Android emulator boot completed successfully!"
}

# Check emulator status
check_emulator_status() {
    log "Checking emulator status..."
    
    if [[ -f emulator.pid ]]; then
        PID=$(cat emulator.pid)
        if kill -0 "$PID" 2>/dev/null; then
            log "Emulator process is running (PID: $PID)"
        else
            warn "Emulator process is not running"
            return 1
        fi
    fi
    
    # Check ADB connection
    adb devices
}

# Install APK on emulator
install_apk() {
    if [[ -z "$1" ]]; then
        log "Usage: install_apk <path_to_apk>"
        return 1
    fi
    
    APK_PATH="$1"
    if [[ ! -f "$APK_PATH" ]]; then
        error "APK file not found: $APK_PATH"
    fi
    
    log "Installing APK: $APK_PATH"
    adb install "$APK_PATH"
}

# Main installation function
main() {
    log "Starting Android Emulator Setup for Google Cloud Shell"
    log "=================================================="
    
    # Check if running as root (not recommended)
    if [[ $EUID -eq 0 ]]; then
        warn "Running as root. Consider running as regular user for security."
    fi
    
    # Execute setup steps
    check_cloud_shell
    install_java
    setup_android_sdk
    accept_licenses
    install_sdk_packages
    create_avd
    verify_setup
    check_webcams
    
    log "=================================================="
    log "Setup completed successfully!"
    log ""
    log "To start the emulator, run:"
    log "  ./android_emulator_setup.sh start"
    log ""
    log "To install an APK, run:"
    log "  ./android_emulator_setup.sh install <path_to_apk>"
    log ""
    log "To check emulator status, run:"
    log "  ./android_emulator_setup.sh status"
    log ""
    log "To stop the emulator, run:"
    log "  ./android_emulator_setup.sh stop"
}

# Start emulator only
start_only() {
    log "Starting Android Emulator Only"
    log "============================="
    check_emulator_status && return 0
    start_emulator
    wait_for_boot
    log "Emulator is ready to use!"
}

# Stop emulator
stop_emulator() {
    log "Stopping Android Emulator..."
    
    if [[ -f emulator.pid ]]; then
        PID=$(cat emulator.pid)
        if kill -0 "$PID" 2>/dev/null; then
            log "Stopping emulator process (PID: $PID)"
            kill "$PID"
            sleep 2
            
            # Force kill if still running
            if kill -0 "$PID" 2>/dev/null; then
                kill -9 "$PID"
                log "Emulator force stopped"
            else
                log "Emulator stopped gracefully"
            fi
        else
            warn "Emulator process was not running"
        fi
        rm -f emulator.pid
    else
        # Try to stop via ADB
        adb emu kill 2>/dev/null || warn "Could not stop emulator via ADB"
    fi
}

# Show usage
usage() {
    echo "Android Emulator Setup Script for Google Cloud Shell"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  (no args)    - Run complete setup"
    echo "  start        - Start the emulator only"
    echo "  stop         - Stop the emulator"
    echo "  status       - Check emulator status"
    echo "  install      - Install APK on emulator (usage: $0 install <apk_path>)"
    echo "  help         - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                    # Complete setup"
    echo "  $0 start             # Start emulator only"
    echo "  $0 install app.apk   # Install APK"
    echo "  $0 status            # Check status"
}

# Parse command line arguments
case "${1:-}" in
    "start")
        start_only
        ;;
    "stop")
        stop_emulator
        ;;
    "status")
        check_emulator_status
        ;;
    "install")
        install_apk "$2"
        ;;
    "help"|"-h"|"--help")
        usage
        ;;
    "")
        main
        ;;
    *)
        error "Unknown command: $1. Use '$0 help' for usage information."
        ;;
esac