#!/bin/bash

# CI/CD Script for Android Testing in Google Cloud Shell
# Example usage for automated testing workflows

set -e  # Exit on error

# Configuration
AVD_NAME="CI_Android_Device"
ANDROID_API="35"
TIMEOUT=300  # 5 minutes timeout

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Check if emulator is running
is_emulator_running() {
    adb devices | grep -q "emulator-${EMULATOR_PORT:-5554}.*device"
}

# Wait for emulator to boot
wait_for_boot() {
    log "Waiting for emulator to boot..."
    
    local timeout=$1
    local elapsed=0
    
    while [ $elapsed -lt $timeout ]; do
        if is_emulator_running; then
            log "Emulator detected, waiting for system boot..."
            # Wait for boot complete
            adb wait-for-device shell 'while [[ -z $(getprop sys.boot_completed) ]]; do sleep 2; done'
            log "Emulator boot completed!"
            return 0
        fi
        sleep 5
        elapsed=$((elapsed + 5))
        echo -n "."
    done
    
    error "Timeout waiting for emulator to boot"
}

# Start emulator in background
start_emulator() {
    log "Starting Android emulator: $AVD_NAME"
    
    # Check if already running
    if is_emulator_running; then
        warn "Emulator already running"
        return 0
    fi
    
    # Start emulator
    nohup emulator -avd "$AVD_NAME" \
        -no-window \
        -no-boot-anim \
        -no-audio \
        -gpu off \
        -verbose \
        > emulator_ci.log 2>&1 &
    
    local pid=$!
    echo $pid > emulator_ci.pid
    
    log "Emulator started with PID: $pid"
    
    # Wait for boot
    wait_for_boot $TIMEOUT
}

# Stop emulator
stop_emulator() {
    log "Stopping emulator..."
    
    if [ -f emulator_ci.pid ]; then
        local pid=$(cat emulator_ci.pid)
        if kill -0 $pid 2>/dev/null; then
            kill $pid 2>/dev/null || true
            sleep 2
            kill -9 $pid 2>/dev/null || true
        fi
        rm -f emulator_ci.pid
    fi
    
    # Also try ADB kill
    adb emu kill 2>/dev/null || true
    
    log "Emulator stopped"
}

# Install APK
install_apk() {
    local apk_path=$1
    
    if [ ! -f "$apk_path" ]; then
        error "APK file not found: $apk_path"
    fi
    
    log "Installing APK: $apk_path"
    
    # Wait for device
    adb wait-for-device
    
    # Install APK
    adb install -r "$apk_path"
    
    log "APK installed successfully"
}

# Run tests
run_tests() {
    log "Running Android tests..."
    
    # Wait for device
    adb wait-for-device
    
    # Install test APK if provided
    if [ -n "$TEST_APK" ]; then
        install_apk "$TEST_APK"
    fi
    
    # Run test commands
    if [ -n "$TEST_COMMAND" ]; then
        log "Executing test command: $TEST_COMMAND"
        adb shell "$TEST_COMMAND"
    fi
    
    # Example: Run instrumented tests
    if [ -n "$INSTRUMENTED_TESTS" ]; then
        log "Running instrumented tests..."
        adb shell am instrument -w -e package "$INSTRUMENTED_TESTS" android.test.InstrumentationTestRunner
    fi
}

# Collect logs
collect_logs() {
    log "Collecting logs..."
    
    local log_dir="test_logs"
    mkdir -p "$log_dir"
    
    # Collect logcat
    adb logcat -d > "$log_dir/logcat.txt"
    
    # Collect system info
    adb shell getprop > "$log_dir/system_properties.txt"
    adb shell dumpsys meminfo > "$log_dir/memory_info.txt"
    
    # Collect package list
    adb shell pm list packages > "$log_dir/installed_packages.txt"
    
    log "Logs collected in $log_dir/"
}

# Setup environment
setup_environment() {
    log "Setting up test environment..."
    
    # Source Android environment
    if [ -f ~/.bashrc ]; then
        source ~/.bashrc
    fi
    
    # Check if Android SDK is available
    if ! command -v sdkmanager >/dev/null; then
        error "Android SDK not found. Please run setup first."
    fi
    
    # Check if AVD exists
    if ! emulator -list-avds | grep -q "$AVD_NAME"; then
        error "AVD $AVD_NAME not found. Please create it first."
    fi
}

# Main CI/CD workflow
main() {
    log "Starting Android CI/CD workflow"
    
    # Setup
    setup_environment
    
    # Cleanup function
    trap cleanup EXIT
    
    # Start emulator
    start_emulator
    
    # Run tests
    run_tests
    
    # Collect logs
    collect_logs
    
    log "CI/CD workflow completed successfully"
}

# Cleanup function
cleanup() {
    log "Cleaning up..."
    stop_emulator
}

# Usage
usage() {
    echo "Android CI/CD Script"
    echo ""
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -a, --apk FILE           APK file to install"
    echo "  -c, --command CMD        Shell command to run on device"
    echo "  -i, --instrumented PKG   Run instrumented tests for package"
    echo "  -t, --timeout SECONDS    Boot timeout (default: 300)"
    echo "  -h, --help               Show this help"
    echo ""
    echo "Environment Variables:"
    echo "  TEST_APK                 APK file to install"
    echo "  TEST_COMMAND             Shell command to run"
    echo "  INSTRUMENTED_TESTS       Package for instrumented tests"
    echo ""
    echo "Examples:"
    echo "  $0 -a app-debug.apk"
    echo "  $0 -c 'am start -n com.example/.MainActivity'"
    echo "  $0 -i com.example.test"
    echo ""
    echo "CI/CD Integration:"
    echo "  TEST_APK=app-debug.apk $0"
    echo "  TEST_COMMAND='pm list packages' $0"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--apk)
            TEST_APK="$2"
            shift 2
            ;;
        -c|--command)
            TEST_COMMAND="$2"
            shift 2
            ;;
        -i|--instrumented)
            INSTRUMENTED_TESTS="$2"
            shift 2
            ;;
        -t|--timeout)
            TIMEOUT="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            error "Unknown option: $1"
            ;;
    esac
done

# Run main function
main