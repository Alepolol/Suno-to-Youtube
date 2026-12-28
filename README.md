# OptiRender (repo: suno-to-youtube)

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

Builds are started by hand: Actions > Build APK > Run workflow. `launch-paid` and `main` make real builds,
other branches make PREVIEW builds. Open **Releases** on the
repo page and download the newest `.apk`.

## Code map

| Folder | What's in it |
|---|---|
| `lib/models/` | The data: your choices (`video_draft`), the render recipe (`render_job`), shapes, lyric lines |
| `lib/screens/steps/` | The 4 steps: song, cover, extras (Pro), publish |
| `lib/screens/lyrics/` | Paste lyrics, tap-to-sync screen |
| `lib/screens/pro/` | Upgrade screen and plan picker |
| `lib/services/render/` | The video engine: framing pictures, drawing lyrics, the FFmpeg command |
| `lib/services/` | Pro status, Google Play billing, daily limit, file picker, share |
| `lib/widgets/` | Reusable pieces: buttons, tiles, photo strip, preview |

## Free vs Pro

| | Free | Pro |
|---|---|---|
| Song + cover video, all layouts | ✅ | ✅ |
| Videos per day | 3 | Unlimited |
| Sound wave, title card | ✅ | ✅ |
| Photo slideshow (up to 10) | | ✅ |
| Lyric video (tap-to-sync) | | ✅ |
| Ads | None | None |

Pro is a Google Play subscription, product ID `suno_pro`, with monthly and yearly base plans.
Prices are set in Play Console. Preview builds (v2 branch) have a test unlock button.

## Licence note

The app uses the **LGPL** build of FFmpeg (`ffmpeg_kit_flutter_new_min`), so our own source code can stay private.
Never switch to a package ending in `_gpl`: that would oblige us to publish the whole app under the GPL.

- No x264: `video_encoder.dart` uses the phone's own H.264 encoder, with backups; `encoder_check.dart` tests it before each new video size.
- No `boxblur` (GPL only): we use `gblur`.
- LGPL asks us to credit FFmpeg and include its licence: see `lib/config/licences.dart` and About > Open source licences.

## Privacy policy

The text lives in `lib/config/privacy_policy.dart` and is shown inside the app (the i button, and the Pro screen).
The public page linked in Play Console must say the same. Update both if the app ever sends or collects data
(for example if the usage counter on the v2 branch is switched on).

## Styles (Pro)

20 presets plus mix-your-own: 9 fonts x 5 text effects x 6 lyric animations x 3 positions x 6 wave styles x 8 colour themes.

- `lib/models/style/` the parts (one small file each) and `presets.dart`
- `lib/services/render/lyric_motion_plan.dart` splits a line into a few timed pictures (fade, slide, pop, type, karaoke)
- `lib/services/render/lyric_frame_painter.dart` draws one lyric picture; used by BOTH the video and the live preview
- `lib/services/render/wave_filter.dart` the 6 wave looks in FFmpeg, coloured through one shared step
- `lib/widgets/style/` live preview, preset cards, option rows
- `lib/screens/style/` the Style screen (preview pinned on top, options scroll below)

Free users can try every style in the preview; they only go into the video with Pro.

## Rendering in the background

`lib/services/background_render.dart` runs an Android foreground service while a video is made:
a progress notification, then "Your video is ready, tap to publish". Users can switch apps; swiping
the app closed still stops it. Service type is mediaProcessing (Android 15+) / dataSync (older).
Play Console needs a foreground service declaration for these (App content > Foreground service permissions).

## Free vs Pro

| | Free | Pro |
|---|---|---|
| Videos | 3 a day | Unlimited |
| Pro extras (lyrics, slideshow, video backgrounds, styles) | First 3 videos free, then 1 a week (counts toward the 3 a day) | Always |
| Ads | Never | Never |

- `lib/services/pro_trial.dart` the free Pro videos (3 to start, then weekly)
- `lib/services/usage_limit.dart` the 3-a-day limit
- `lib/config/edition.dart` the tester switch: Pro free for closed testers. Set false before production.
- Preview builds ignore the tester switch so the free tier can be tested; the Pro screen there has a reset button.

## Lyric video upgrades

- Word-by-word timing: AI sync keeps when each word is sung (`LyricLine.words`, relative to the line start). `utils/word_times.dart` fills gaps.
- Karaoke now follows the real word timing; new "Word by word" animation (Kinetic presets) with emphasised key words.
- Moving picture: gentle breathing zoom (re-scale + crop per frame; zoompan was 3x slower).
- Title card: song name + artist (split from the video title) fade in for the first 4 seconds.

## Lyrics from the Suno file + background AI sync

- `services/lyrics/embedded_lyrics.dart` reads lyrics Suno puts inside the song: the text (tag "lyrics"/"lyrics-eng", .mp3 and new .m4a) and line timings (subtitle track, new .m4a). Lyrics screen fills itself in; "Use Suno's timing" syncs instantly.
- `services/lyrics/lyrics_sync_job.dart` runs the AI in the background with a progress notification; the Lyric video tile shows progress and the timings drop in when done.
- The AI gets audio only (no tags/subtitles) and says plainly if it heard almost nothing, instead of guessing every line.
