# Suno to YouTube

A free Android app by Optimist Creative Studio. Pick a Suno song, pick a cover,
tap **Make video**, then share it to the YouTube app.

## How it works

1. **Pick your song**: the MP3 you downloaded from Suno (WAV and M4A work too).
2. **Pick your cover and layout**: choose the video shape (Same as photo, 16:9, 9:16, 1:1, 4:5) and how empty space is filled (*Blur fill*, *Black bars* or *Zoom to fill*). *Same as photo* (the default) gives no bars at all. Blur fill (blurred cover fills the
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
| `lib/theme/brand.dart` | Brand colours (Suno orange, YouTube red, black) and gradient |
| `lib/screens/wizard_screen.dart` | Holds your choices and moves between the 3 steps |
| `lib/screens/steps/song_step.dart` | Step 1: song and title |
| `lib/screens/steps/cover_step.dart` | Step 2: cover and layout |
| `lib/screens/steps/publish_step.dart` | Step 3: make video and slide to publish |
| `lib/services/picker_service.dart` | Opens the file picker |
| `lib/services/video_maker.dart` | Builds the video with FFmpeg |
| `lib/services/frame_options.dart` | Video shapes (16:9, 9:16...) and fill styles |
| `lib/services/frame_filter.dart` | Turns shape + fill into the FFmpeg picture recipe |
| `lib/services/share_service.dart` | Opens the share menu |
| `lib/widgets/step_header.dart` | Progress bars and step title |
| `lib/widgets/pick_tile.dart` | Big tap-to-choose box |
| `lib/widgets/gradient_button.dart` | Orange-to-red button |
| `lib/widgets/slide_to_publish.dart` | The slide-to-publish control |
| `lib/widgets/cover_preview.dart` | Preview of the cover in the chosen shape |
| `lib/widgets/layout_picker.dart` | Shape chips and fill buttons |
| `lib/utils/file_names.dart` | Title and file name helpers |

## Licence note

The app uses the GPL build of FFmpeg (for the H.264 video encoder), so if the app
is ever distributed publicly, its source code must be released under the GPL too.
