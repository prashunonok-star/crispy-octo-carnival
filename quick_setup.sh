#!/bin/bash

# Quick Start Script for Android Emulator in Google Cloud Shell
# Simplified version for faster deployment

echo "🚀 Android Emulator Quick Setup for Google Cloud Shell"
echo "======================================================"

# Install Java
echo "📦 Installing Java JDK 11..."
sudo apt-get update -qq
sudo apt-get install -y openjdk-11-jdk

# Setup Android SDK
echo "📱 Setting up Android SDK..."
mkdir -p ~/Android/sdk
cd ~/Android/sdk

# Download command line tools
echo "⬇️ Downloading Android SDK tools..."
wget -q https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
unzip -q commandlinetools-linux-11076708_latest.zip
rm commandlinetools-linux-11076708_latest.zip

# Organize tools
mkdir -p cmdline-tools/latest
mv cmdline-tools/* cmdline-tools/latest/ 2>/dev/null || true

# Setup environment
export ANDROID_HOME=~/Android/sdk
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin

# Add to bashrc
echo "" >> ~/.bashrc
echo "# Android SDK" >> ~/.bashrc
echo "export ANDROID_HOME=\$HOME/Android/sdk" >> ~/.bashrc
echo "export PATH=\$PATH:\$ANDROID_HOME/cmdline-tools/latest/bin" >> ~/.bashrc

# Accept licenses
echo "✅ Accepting licenses..."
yes | sdkmanager --licenses 2>/dev/null

# Install packages
echo "📦 Installing Android packages..."
sdkmanager --update
sdkmanager "platform-tools" "build-tools;35.0.0" "emulator" "platforms;android-35" "system-images;android-35;google_apis;x86_64"

# Create AVD
echo "🔧 Creating Android Virtual Device..."
avdmanager create avd -n QuickAndroid -k "system-images;android-35;google_apis;x86_64" -d pixel --force

# Configure for headless
echo "⚙️ Configuring for headless operation..."
echo "hw.keyboard=yes" >> ~/.android/avd/QuickAndroid.avd/config.ini
echo "hw.gpu.enabled=no" >> ~/.android/avd/QuickAndroid.avd/config.ini

echo ""
echo "✅ Setup complete!"
echo ""
echo "To start the emulator:"
echo "  emulator -avd QuickAndroid -no-window -no-audio -no-boot-anim &"
echo ""
echo "To install an APK:"
echo "  adb install your-app.apk"
echo ""
echo "To check devices:"
echo "  adb devices"
echo ""
echo "To stop the emulator:"
echo "  adb emu kill"
echo ""
echo "📚 Full documentation available in README.md"