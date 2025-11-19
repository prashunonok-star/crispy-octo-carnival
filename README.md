# Android Emulator for Google Cloud Shell

A comprehensive script to install and run Android emulator in Google Cloud Shell environment.

## Features

- ✅ Complete headless Android emulator setup
- ✅ No GUI dependencies - runs entirely in terminal
- ✅ Automatic Java JDK installation
- ✅ Command-line Android SDK management
- ✅ Customizable AVD configurations
- ✅ Background emulator process management
- ✅ ADB integration for app installation
- ✅ Comprehensive error handling and logging

## Quick Start

### 1. Initial Setup (Run Once)

```bash
# Make script executable (if needed)
chmod +x android_emulator_setup.sh

# Run complete setup
./android_emulator_setup.sh
```

This will:
- Install Java JDK 11
- Download and configure Android SDK
- Install required Android packages
- Create a virtual Android device
- Set up the environment

### 2. Start the Emulator

```bash
./android_emulator_setup.sh start
```

The emulator will start in headless mode and be accessible via ADB on port 5554.

### 3. Install APK Files

```bash
# Install an APK on the running emulator
./android_emulator_setup.sh install /path/to/your/app.apk
```

### 4. Check Status

```bash
./android_emulator_setup.sh status
```

### 5. Stop the Emulator

```bash
./android_emulator_setup.sh stop
```

## Configuration

### Default Settings

- **AVD Name**: `CloudAndroid`
- **Android API Level**: 35
- **System Image**: `google_apis;android-35;x86_64`
- **Emulator Port**: 5554
- **Memory**: Configured via AVD settings
- **Display**: Headless (no GUI)

### Customizing Configuration

Edit these variables at the top of the script:

```bash
AVD_NAME="CloudAndroid"                    # Change AVD name
ANDROID_API="35"                          # Change API level
SYSTEM_IMAGE="system-images;android-${ANDROID_API};google_apis;x86_64"
EMULATOR_PORT="5554"                      # Change port if needed
```

## System Requirements

- Google Cloud Shell or similar Linux environment
- Internet connection for downloading packages
- At least 8GB RAM recommended
- Sufficient disk space (3-5GB for Android SDK + system images)

## What's Installed

### Java Components
- OpenJDK 11

### Android SDK Components
- Platform Tools (ADB)
- Build Tools 35.0.0
- Android Emulator
- Android Platform API 35
- Google APIs System Image (x86_64)

### Environment Variables
```bash
export ANDROID_HOME=$HOME/Android/sdk
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
```

## Usage Examples

### 1. Development Workflow

```bash
# 1. Setup once
./android_emulator_setup.sh

# 2. Start emulator
./android_emulator_setup.sh start

# 3. Wait for boot (2-5 minutes)
# Check status
./android_emulator_setup.sh status

# 4. Install your app
./android_emulator_setup.sh install my-app.apk

# 5. Use ADB commands
adb shell pm list packages
adb logcat

# 6. Stop when done
./android_emulator_setup.sh stop
```

### 2. Continuous Integration

```bash
#!/bin/bash
# CI script example

# Start emulator
./android_emulator_setup.sh start

# Wait for boot
while ! adb devices | grep -q "emulator-5554.*device"; do
    echo "Waiting for emulator..."
    sleep 10
done

# Run tests
./gradlew connectedAndroidTest

# Cleanup
./android_emulator_setup.sh stop
```

### 3. Manual ADB Commands

```bash
# Once emulator is running, you can use standard ADB commands:

# List devices
adb devices

# Install APK
adb install app-debug.apk

# Launch app
adb shell am start -n com.example/.MainActivity

# View logs
adb logcat

# Access shell
adb shell

# Screenshot
adb exec-out screencap -p /sdcard/screenshot.png

# Pull files from device
adb pull /sdcard/example.txt ./

# Push files to device
adb push local-file.txt /sdcard/
```

## Troubleshooting

### Emulator won't start
```bash
# Check logs
tail -f emulator.log

# Check if port is in use
netstat -tulpn | grep 5554

# Verify installation
sdkmanager --list
emulator -list-avds
```

### Emulator boots slowly
- This is normal for the first boot
- Use snapshots for faster startup in the future
- Check available memory

### ADB connection issues
```bash
# Restart ADB server
adb kill-server
adb start-server

# Check device connection
adb devices -l

# If emulator appears offline
adb reconnect
```

### Out of memory errors
- Increase system memory in AVD configuration
- Close other applications
- Use a smaller system image

### Permission errors
```bash
# Ensure proper permissions
chmod +x android_emulator_setup.sh

# Check file ownership
ls -la android_emulator_setup.sh

# Run with proper user (not root)
whoami
```

## Advanced Features

### Custom AVD Creation

```bash
# List available system images
sdkmanager --list | grep system-images

# Create custom AVD
avdmanager create avd \
    -n "CustomDevice" \
    -k "system-images;android-34;google_apis;arm64-v8a" \
    -d "pixel_6_pro"
```

### Emulator with Custom Options

```bash
# Start with specific options
emulator -avd CloudAndroid \
    -no-window \
    -no-boot-anim \
    -memory 4096 \
    -accel off \
    -gpu swiftshader_indirect
```

### Multiple Emulators

```bash
# Create additional AVDs
avdmanager create avd -n "Android34" -k "system-images;android-34;google_apis;x86_64"

# Start on different ports
emulator -avd CloudAndroid -port 5554
emulator -avd Android34 -port 5556
```

## Cleanup

### Remove Android SDK

```bash
# Stop emulator
./android_emulator_setup.sh stop

# Remove SDK directory
rm -rf ~/Android

# Remove from PATH
# Edit ~/.bashrc and remove Android SDK lines
```

### Reset AVD

```bash
# Delete AVD
avdmanager delete avd -n CloudAndroid

# Recreate
./android_emulator_setup.sh
```

## File Locations

- **SDK Directory**: `~/Android/sdk/`
- **AVD Directory**: `~/.android/avd/`
- **Emulator Logs**: `emulator.log`
- **Process ID**: `emulator.pid`
- **Configuration**: `~/.bashrc` (PATH additions)

## Performance Tips

1. **Memory**: Use `-memory 4096` for better performance
2. **Snapshots**: Enable quick boot for faster startup
3. **Hardware Acceleration**: Use `-accel auto` on supported systems
4. **GPU**: Use `-gpu swiftshader_indirect` for software rendering
5. **Network**: Use `-netfast` for faster operations

## Security Notes

- Run as non-root user for security
- Emulator runs in isolated environment
- No direct internet access (can be configured)
- ADB access is local only

## Support

For issues with:
- **Android SDK**: Check [Android Developer Documentation](https://developer.android.com/studio)
- **Google Cloud Shell**: Check [Cloud Shell Documentation](https://cloud.google.com/shell)
- **ADB Commands**: Use `adb --help` or `adb <command> --help`

---

**Author**: MiniMax Agent  
**Last Updated**: 2025-11-20  
**Version**: 1.0