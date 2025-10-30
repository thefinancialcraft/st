# Call Log Uploader App

A Flutter mobile application that reads call logs from the device, uploads them to a Supabase table, and provides an integrated CRM interface with click-to-call functionality.

## Features

- Dual-Interface Mode:
  - CRM Interface: Web-based CRM with click-to-call functionality
  - Management Interface: Call log sync and statistics
- Automatic Call Log Sync:
  - Real-time background sync of new call logs
  - Batch upload capability for existing logs
  - Prevents duplicate entries
- Phone Integration:
  - Click-to-call functionality from CRM interface
  - Proper permission handling for phone calls
  - Support for tel: and whatsapp: links
- Monitoring and Stats:
  - Total logs count and missed calls tracking
  - Latest call timestamp display
  - Last sync time tracking
  - Real-time console logging

## Setup Instructions

1. **Supabase Setup**:

   - Create a Supabase project at https://app.supabase.io/
   - Get your project URL and anonymous key from Settings > API
   - Update `lib/constants.dart` with your Supabase credentials
   - Create tables:
     1. `call_logs`:
        - `id` (UUID, primary key)
        - `number` (TEXT)
        - `name` (TEXT, nullable)
        - `call_type` (TEXT)
        - `duration` (INTEGER)
        - `timestamp` (TIMESTAMPTZ)
        - `device_id` (TEXT)
        - `created_at` (TIMESTAMPTZ, default now())
     2. `sync_meta`:
        - `device_id` (TEXT, primary key)
        - `last_synced_at` (TIMESTAMPTZ)

2. **Dependencies**:

   - Run `flutter pub get` to install dependencies
   - Android minSdkVersion: 21
   - Kotlin version: 1.7.10
   - Gradle version: 7.5+

3. **Android Permissions**:
   Required permissions in AndroidManifest.xml:

   - `READ_CALL_LOG`: For accessing call history
   - `CALL_PHONE`: For click-to-call functionality
   - Additional queries for URL handling:
     ```xml
     <queries>
         <intent>
             <action android:name="android.intent.action.VIEW" />
             <data android:scheme="tel" />
         </intent>
         <intent>
             <action android:name="android.intent.action.VIEW" />
             <data android:scheme="whatsapp" />
         </intent>
     </queries>
     ```

4. **iOS Limitation**:
   - Call logs are not supported on iOS due to platform restrictions
   - Click-to-call functionality works on iOS
   - WhatsApp integration works on iOS

## Dependencies Used

- `supabase_flutter`: For Supabase integration and real-time sync
- `call_log`: For reading device call logs
- `permission_handler`: For managing call log and phone permissions
- `uuid`: For generating unique IDs
- `flutter_inappwebview`: For integrated CRM web interface
- `url_launcher`: For handling phone and WhatsApp links
- `flutter_background_service`: For automatic call log syncing
- `device_info_plus`: For device identification

## How It Works

1. Background Service:

   - Runs continuously to monitor new call logs
   - Automatically syncs new calls to Supabase
   - Maintains sync metadata to prevent duplicates

2. CRM Integration:

   - Displays web-based CRM interface
   - Intercepts tel: and whatsapp: links
   - Provides native calling experience
   - Shows call status notifications

3. Permission Handling:

   - Manages both call log and phone call permissions
   - Provides easy access to settings
   - Shows helpful error messages
   - Graceful handling of denied permissions

4. Error Handling and Monitoring:
   - Real-time console logging
   - Visual feedback for all operations
   - Network error handling
   - Permission state tracking
   - Sync status monitoring

## Note

This app combines call log syncing with a web-based CRM interface, providing:

- Real-time call log synchronization
- Click-to-call functionality
- WhatsApp integration
- Background sync capabilities
- Comprehensive error handling
