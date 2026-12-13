# Suno to YouTube

A free Android app by Optimist Creative Studio. Pick a Suno song, pick a cover,
tap **Make video**, then share it to the YouTube app.

## How it works

1. **Pick your song**: the MP3 you downloaded from Suno (WAV and M4A work too).
2. **Pick your cover**: any picture. Choose *Blur fill* (blurred cover fills the
   sides, great for square Suno covers) or *Black bars*.
3. **Make video**: the phone builds a 1080p MP4 using FFmpeg. Nothing is uploaded
   to any server.
4. **Share to YouTube**: opens Android's share menu. Pick YouTube, and the official
   YouTube app takes it from there (title, description, public/private).

Uploading through the official YouTube app means videos are not locked to
private, which happens to uploads from unverified YouTube API apps.

## Getting the app

Every push to `main` builds a new APK in GitHub Actions. Open **Releases** on the
repo page and download the newest `.apk`.

## Code map

| File | What it does |
|---|---|
| `lib/main.dart` | Starts the app |
| `lib/app.dart` | Theme and first screen |
| `lib/screens/home_screen.dart` | The one screen and its steps |
| `lib/services/picker_service.dart` | Opens the file picker |
| `lib/services/video_maker.dart` | Builds the video with FFmpeg |
| `lib/services/share_service.dart` | Opens the share menu |
| `lib/widgets/step_card.dart` | A numbered step box |
| `lib/widgets/cover_preview.dart` | 16:9 preview of the cover |
| `lib/widgets/render_panel.dart` | Make / progress / share buttons |
| `lib/utils/file_names.dart` | Title and file name helpers |

## Licence note

The app uses the GPL build of FFmpeg (for the H.264 video encoder), so if the app
is ever distributed publicly, its source code must be released under the GPL too.
