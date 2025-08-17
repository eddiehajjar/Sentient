# iOS Setup Guide

This guide helps you set up the Sentient iOS client in Xcode.

## Prerequisites

- Xcode 15.0+
- iOS 17.0+ deployment target
- Physical device for HealthKit and BLE testing (simulator has limited functionality)

## Setup Steps

### 1. Create New Xcode Project

1. Open Xcode
2. File → New → Project
3. Choose "iOS" → "App"
4. Set Product Name: `Sentient`
5. Interface: `SwiftUI`
6. Language: `Swift`
7. Save to your desired location

### 2. Add Source Files

1. In Xcode, right-click on your project folder
2. "Add Files to Sentient"
3. Navigate to `ios/Sentient/` and add all files:
   - `App/` folder (all Swift files)
   - `Core/` folder (all Swift files)

### 3. Configure Capabilities

1. Select your project in the navigator
2. Select your target
3. Go to "Signing & Capabilities"
4. Click "+ Capability" and add:
   - **HealthKit** (for reading health data)
   - **Background Modes** (optional: Background fetch)
   - **Bluetooth** (Always - for BLE heart rate)

### 4. Configure Info.plist

Add these keys to your `Info.plist`:

```xml
<key>NSHealthShareUsageDescription</key>
<string>Sentient needs access to your health data to provide personalized insights and recommendations.</string>

<key>NSBluetoothAlwaysUsageDescription</key>
<string>Sentient uses Bluetooth to connect to heart rate monitors for real-time data.</string>

<key>API_BASE</key>
<string>http://127.0.0.1:8000</string>

<key>API_TOKEN</key>
<string>your_secret_token_here</string>

<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### API Authentication

The app uses bearer token authentication for protected endpoints:

- **Protected Endpoints**: `/v1/ingest` and `/v1/report/pdf`
- **Token Source Priority**: 
  1. Settings app configuration (via @AppStorage)
  2. Info.plist API_TOKEN key
  3. No authentication (will fail for protected endpoints)

To set up authentication:
1. Add your API token to Info.plist as `API_TOKEN`
2. Or configure it in the app's Settings view
3. The app will automatically include `Authorization: Bearer <token>` headers for protected endpoints

### 5. Update Deployment Target

1. Select your project
2. Set iOS Deployment Target to 17.0 or higher

## Running the App

### Local Development

1. Start your backend server:
   ```bash
   make api PORT=8000
   ```

2. For device testing (recommended):
   - Connect your iPhone to the same Wi-Fi as your Mac
   - Find your Mac's IP address: System Preferences → Network
   - Update `API_BASE` in Info.plist to use your Mac's IP instead of 127.0.0.1
   - Example: `http://192.168.1.100:8000`

3. Build and run on device

### Simulator Testing

The app will work on simulator with mock data:
- HealthKit calls are stubbed
- BLE heart rate is disabled
- Mock insights are provided for UI testing

## Features

### HealthKit Integration
- Reads heart rate, HRV, respiratory rate, temperature, sleep data
- Automatically uploads to backend via `/v1/ingest`
- Background delivery where supported

### BLE Heart Rate (Device Only)
- Scans for heart rate monitors
- Real-time BPM updates
- Circulation animation speed tied to current BPM

### Living Body UI
- Interactive organ visualization
- Color-coded health status (green/amber/red)
- 24-hour playback scrubber
- System layer toggles (Cardio/Neuro/Metabolic)

### Micro-Coach
- Simple rule-based recommendations
- ETA to recovery estimates
- Actionable steps based on current vitals

## Troubleshooting

### HealthKit Permissions
- If HealthKit data isn't loading, check Settings → Privacy → Health → Sentient
- Ensure all required data types are enabled

### BLE Connection
- BLE only works on physical devices
- Ensure heart rate monitor is in pairing mode
- Check Bluetooth permissions in Settings

### API Connection
- Verify backend is running: `curl http://127.0.0.1:8000/v1/health`
- For device testing, use your Mac's IP address in API_BASE
- Check network connectivity between device and Mac

### Build Issues
- Ensure iOS deployment target is 17.0+
- Verify all capabilities are properly configured
- Check that Info.plist keys are correctly formatted

## Development Notes

- The app gracefully handles missing HealthKit permissions
- BLE functionality is safely disabled on simulator
- Mock data is provided for UI development
- All API calls include proper error handling and retry logic
