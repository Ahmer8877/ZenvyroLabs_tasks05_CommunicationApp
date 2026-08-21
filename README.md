# Chronicle 🕰️ — Chat now. Unlock later.

Chronicle is a real-time chat app built for **friends and communities** who
want more than just instant messaging. Alongside everything you'd expect
from a modern chat app, it introduces a feature you won't find anywhere
else: the **Time Capsule** 🔒 — lock a message (text, photo, or video) so it
stays completely hidden until a future date and time you choose. Write a
birthday wish months in advance, leave a note for your future self, or
surprise a friend on an anniversary — the message simply doesn't exist for
the receiver until the moment you decided it should.

Built as a communication project under **[Logitrix Solutions](#)**.

## ✨ Features

- Real-time 1:1 messaging (Postgres Realtime subscriptions)
- Passwordless email OTP authentication (6-digit code via EmailJS - no passwords to remember)
- User profiles with avatar, bio, online status
- Media sharing (images, videos, documents/files)
- Voice notes (record, send, and play back in-chat - WhatsApp style)
- Status/Stories (text or image/video, disappears after 24 hours, shows who has viewed it)
- 🔒 **Time Capsule messages** — the standout feature. Lock any message so
  it unlocks automatically at a future date/time; the receiver only sees a
  countdown until then, perfect for delayed surprises between friends
- Delete for me / delete for everyone (WhatsApp-style message deletion)
- Push notifications (OneSignal) - delivered even when the app is closed
- Light / dark mode with a custom "Dusk to Dawn" gradient theme
- Read receipts

## 🎨 Design

Custom color scheme called **"Dusk to Dawn"** — a gradient from midnight
indigo through twilight violet and dusky rose to ember amber, symbolizing
the passage of time (ties into the Time Capsule concept). Deliberately
different from WhatsApp green / Telegram blue / Messenger-Instagram
purple-pink-orange — ours is more muted and moody.

| Role | Hex |
|---|---|
| Midnight indigo | `#12082B` |
| Twilight violet | `#3B1E5E` |
| Dusky rose | `#8C3F6B` |
| Ember amber | `#FF9B54` |

## 🏗️ Architecture

- **Frontend:** Flutter (Dart)
- **State management:** Provider
- **Backend:** Supabase (Postgres database, Auth, Storage, Realtime) —
  fully serverless, no custom backend server to maintain

```
lib/
├── main.dart
├── models/        # UserModel, ChatModel, MessageModel
├── services/       # supabase_service, auth_service, chat_service,
│                    # storage_service, capsule_service, notification_service
├── providers/      # AuthProvider, ChatProvider, ThemeProvider
├── screens/        # splash, auth, home (chats/capsules/profile tabs),
│                    # chat, capsule, profile
└── widgets/         # message_bubble, chat_tile, capsule_card, gradient_button

supabase/
└── schema.sql      # tables + RLS policies + storage buckets
```

## 📦 Packages used

| Package | Purpose |
|---|---|
| supabase_flutter | Auth, Postgres DB, Storage, Realtime |
| provider | State management |
| cached_network_image | Image caching |
| timeago | Relative timestamps |
| intl | Date formatting |
| flutter_svg | SVG rendering |
| image_picker | Camera/gallery photo & video picking |
| video_player | In-chat video playback + status videos |
| photo_view | Pinch-zoom images |
| flutter_local_notifications | Local notifications |
| onesignal_flutter | Push notifications (no Firebase needed) |
| record | Voice note recording |
| audioplayers | Voice note playback |
| file_selector | Document/file picking (any file type) |
| url_launcher | Opening shared documents in their default app |
| uuid | Unique ID generation |
| shared_preferences | Persist theme choice |
| permission_handler | Runtime permissions |

## 🔐 Authentication

Chronicle uses **passwordless email OTP login** (not email/password):
1. User enters their email
2. A 6-digit code is generated server-side and emailed via **EmailJS**
3. User enters the code; a Supabase Edge Function verifies it and issues
   a real Supabase session
4. First-time users are asked to pick a display name

### Manual setup for OTP login (required)

**1. Create the OTP table** - run `supabase/otp_table.sql` in the SQL Editor.

**2. Create an EmailJS account** at [emailjs.com](https://emailjs.com):
- Add an Email Service (e.g. connect your Gmail) - note its **Service ID**
- Create an Email Template with a `{{otp_code}}` variable in the body
  and `{{to_email}}` as the recipient - note its **Template ID**
- Go to Account -> General to get your **Public Key**, and Account ->
  Security to get your **Private Key** (needed for server-side sending)

**3. Set Edge Function secrets:**
```bash
supabase secrets set EMAILJS_SERVICE_ID=xxx EMAILJS_TEMPLATE_ID=xxx EMAILJS_PUBLIC_KEY=xxx EMAILJS_PRIVATE_KEY=xxx
```

**4. Deploy both new Edge Functions:**
```bash
supabase functions deploy send-otp --no-verify-jwt
supabase functions deploy verify-otp --no-verify-jwt
```

## 📱 Push Notifications (OneSignal)

- `supabase/add_onesignal_column.sql` - adds the player id column (optional now, kept for reference)
- `supabase/webhook_trigger.sql` - Postgres trigger that calls the notify Edge Function on every new message
- `supabase/functions/notify-new-message` - Edge Function that pushes via OneSignal, targeting by `external_id` (set client-side via `OneSignal.login(user.id)`)
- Requires `ONESIGNAL_APP_ID` and `ONESIGNAL_REST_API_KEY` secrets (`supabase secrets set ...`)
- In `lib/utils/constants.dart`, set `OneSignalConfig.appId` to your OneSignal App ID

## 🔧 Setup instructions (manual steps required)

This repo contains the full `lib/` source code and `pubspec.yaml`, but a
few things can only be done on your own machine / accounts because they
need the Flutter SDK, Android tooling, and your own free cloud accounts:

### 1. Create a Supabase project (manual)
1. Go to [supabase.com](https://supabase.com) → New project (free tier).
2. Go to **Project Settings → API** and copy the **Project URL** and
   **anon public key**.
3. Open `lib/utils/constants.dart` and replace the placeholder values:
   ```dart
   static const String url = 'https://YOUR_PROJECT_REF.supabase.co';
   static const String anonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```

### 2. Run the database schema (manual)
1. In Supabase Dashboard → **SQL Editor** → New query.
2. Paste the entire contents of `supabase/schema.sql` and click **Run**.
   This creates all tables, Row Level Security policies, and storage buckets.

### 3. (Optional) Set up push notifications (manual)
1. Create a free account at [onesignal.com](https://onesignal.com).
2. Create a new app, get your **OneSignal App ID**.
3. In `lib/main.dart`, initialize OneSignal with your App ID (see
   `onesignal_flutter` package docs for the exact init call).
4. If you skip this, the app still works fully — you'll just only get
   local notifications instead of push notifications when the app is closed.

### 4. Generate the platform folders (manual — required)
This repo ships only the `lib/` Dart code, not the generated
`android/`/`ios/` folders (those are large, machine-specific, and
regenerated automatically). On your machine, with Flutter installed:

```bash
cd chronicle_app
flutter create . --org com.yourname --project-name chronicle_app
flutter pub get
```

This scaffolds `android/` and `ios/` without touching your `lib/` code.

### 5. Add microphone permission for voice notes (manual — required)
Open `android/app/src/main/AndroidManifest.xml` and add this line inside
the `<manifest>` tag, above `<application>`:

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

Without this, tapping the mic button will show a "permission denied"
message instead of recording. (`INTERNET` permission is usually already
present by default and is needed for Supabase - no change needed there.)

For iOS, open `ios/Runner/Info.plist` and add:
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Chronicle needs microphone access to record voice notes.</string>
```

### 6. Run the app
```bash
flutter run
```

### 7. Build the release APK
```bash
flutter build apk --release
```
The APK will be at `build/app/outputs/flutter-apk/app-release.apk`.

### 8. Push to GitHub (manual)
```bash
git init
git add .
git commit -m "Initial commit - Chronicle chat app"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/chronicle-app.git
git push -u origin main
```

### 9. Take screenshots (manual)
Run the app on an emulator or real device and screenshot: splash screen,
login, chat list, an open chat, and the time capsule creation screen.

## 🗺️ Roadmap

This is an evolving project — a lot more is planned for future releases:
- Group chats with multiple participants
- Capsule reactions and reminders ("notify me when it unlocks")
- Rich text formatting and message replies/threads
- End-to-end encryption for private chats
- Web and desktop companion apps
- Custom themes beyond "Dusk to Dawn"
- Community/group channels for larger friend circles

## 🙏 Acknowledgments

Built as a communication-focused project under **Logitrix Solutions**, with
the goal of giving friends and communities a chat app that goes beyond
"send and forget" - one that lets people hold onto a moment and deliver it
exactly when it matters.

## 📝 Notes

- Row Level Security (in `schema.sql`) ensures only chat participants can
  read/write messages — this is enforced at the database level, not just
  in the app.
- The Time Capsule "lock" is currently enforced on the client
  (`MessageModel.canReveal()`); for production you'd add a Postgres view
  or Edge Function that strips `text`/`media_url` for capsules whose
  `unlock_time` is still in the future before the row is even sent to
  the receiver's device.
