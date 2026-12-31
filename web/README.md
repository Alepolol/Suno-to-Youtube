# OptiRender for the web (prototype)

The browser version of OptiRender. Same idea as the Android app: pick a song
and a cover, tap Make video, get a 1080p MP4. The video is made on the
user's own computer or phone, so there is no server and no server bill.

## How it works

- Each frame is drawn on a canvas (cover, wave, title card), the same steps
  as the Android FFmpeg recipe.
- The browser's own video encoder (WebCodecs, usually the graphics chip)
  turns the frames into H.264. [Mediabunny](https://mediabunny.dev) (MPL-2.0)
  packs picture and sound into the MP4.
- MP3 and M4A sound is copied into the video unchanged, like the Android app.
  WAV needs the browser's sound encoder.
- We do NOT use ffmpeg.wasm: its standard build includes x264, which is GPL
  and would force the whole app's code to be published (same reason the
  Android app uses the LGPL FFmpeg).

## Code map

| File | What it does |
|---|---|
| `src/main.js` | Wires the page: pick files, preview, make, share |
| `src/ui/` | Drop-down lists, live preview, progress bar |
| `src/app/` | Building the job, daily free limit, share/download, screen-on, browser check |
| `src/render/shapes.js` | Video shapes and fit styles (same as the app) |
| `src/render/frame.js` | Places the cover once: blur fill, black bars or zoom, shade |
| `src/render/wave.js` | The sound wave (Bars, Classic) |
| `src/render/title.js` | Title card for the first 4 seconds |
| `src/render/draw-frame.js` | Draws one frame; used by preview and render |
| `src/render/make-video.js` | The render loop and MP4 packing |
| `src/render/song-track.js` | Copies MP3/M4A sound into the video unchanged (no sound encoder needed, so Safari works) |

## Run it on a computer

```
cd web
npm install
npm run dev      # opens a local test page
npm test         # quick checks that need no browser
npm run build    # makes the site in web/dist
```

## In this prototype

Free features only: song, title, 5 shapes, 3 fit styles, sound wave
(2 looks), title card, slow zoom, 3 videos a day (kept in the browser),
share to YouTube on phones, download on computers.

Not yet: lyrics, slideshow, styles, video backgrounds, albums, auto lyric
sync, and Pro payments (Google Play Billing does not work on the web).

## Hosting

Plan: Cloudflare Pages (free), build command `npm run build`, root folder
`web`, output folder `dist`. GitHub Pages is not free for a private repo.
