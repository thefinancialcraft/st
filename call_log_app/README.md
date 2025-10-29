# Call Log Uploader App

A Flutter mobile application that reads call logs from the device and uploads them to a Supabase table.

## Features

- Simple UI with a blank white screen and a single "Start" button
- Requests permission to read call logs (Android only)
- Reads all available call logs (number, name, type, duration, timestamp)
- Uploads call logs to Supabase in batches
- Shows appropriate messages for iOS (not supported)
- Handles permission denial with a snackbar

## Setup Instructions

1. **Supabase Setup**:
   - Create a Supabase project at https://app.supabase.io/
   - Get your project URL and anonymous key from Settings > API
   - Update `lib/constants.dart` with your Supabase credentials
   - Create a table named `call_logs` with the following columns:
     - `id` (UUID, primary key)
     - `number` (TEXT)
     - `name` (TEXT, nullable)
     - `call_type` (TEXT)
     - `duration` (INTEGER)
     - `timestamp` (TIMESTAMPTZ)
     - `device_id` (TEXT)
     - `created_at` (TIMESTAMPTZ, default now())

2. **Dependencies**:
   - Run `flutter pub get` to install dependencies

3. **Android Permissions**:
   - The app automatically requests READ_CALL_LOG permission on Android
   - The permission is already added to AndroidManifest.xml

4. **iOS Limitation**:
   - Call logs are not supported on iOS due to platform restrictions
   - The app will show a message when the Start button is pressed on iOS

## Dependencies Used

- `supabase_flutter`: For Supabase integration
- `call_log`: For reading device call logs
- `permission_handler`: For requesting permissions
- `uuid`: For generating unique IDs

## How It Works

1. When the user taps the "Start" button:
   - On Android: Requests permission to read call logs
   - On iOS: Shows a message that call logs are not supported

2. If permission is granted (Android):
   - Reads all available call logs from the device
   - Uploads them to the Supabase `call_logs` table in a single batch request

3. Error Handling:
   - Shows a snackbar if permission is denied
   - Prints status messages to the console for debugging

## Note

This app is designed to be minimalistic with only the requested functionality. No additional UI elements, navigation, or features are included.