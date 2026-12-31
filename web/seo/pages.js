// The search pages: one page per thing people type into Google. Each one
// explains the job in plain words and sends people to the maker at "/".
// Change SITE when OptiRender gets its own domain.
export const SITE = 'https://suno-to-youtube.alif-060.workers.dev';
export const PLAY = 'https://play.google.com/store/apps/details?id=com.optimistcreative.suno_to_youtube';

export const PAGES = [
  {
    slug: 'suno-to-youtube',
    nav: 'Suno to YouTube',
    title: 'Suno to YouTube: turn your Suno song into a video, free',
    description: 'Put your Suno song on YouTube in a minute. Add your cover, a sound wave and lyrics, and get a 1080p MP4 made right in your browser. Nothing is uploaded.',
    h1: 'Suno to YouTube in one minute',
    lead: 'YouTube needs a video, not an MP3. Drop in the song you made on Suno, add your cover, and OptiRender makes the video right here in your browser.',
    points: [
      'Reads the lyrics Suno puts inside the song file, so you can turn them into a lyric video',
      'Writes the YouTube title, description and tags for you to copy',
      'Right shape for YouTube (16:9), Shorts (9:16) and Instagram (1:1, 4:5)',
      'Your song never leaves your device',
    ],
    faq: [
      ['Can I upload a Suno song to YouTube?', 'Yes, as long as your Suno plan lets you use the song. YouTube only takes videos, so turn the song into a video first. OptiRender does that with your cover picture.'],
      ['Does it work with Suno MP3 and M4A files?', 'Yes. MP3, M4A and WAV all work. The sound goes into the video unchanged.'],
      ['Is it free?', 'Yes, 3 videos a day with the sound wave and title card, with no watermark and no sign-up. Pro adds lyrics, beat effects, slideshows and more.'],
    ],
  },
  {
    slug: 'mp3-to-video',
    nav: 'MP3 to video',
    title: 'MP3 to video: add a picture to your song, free',
    description: 'Turn an MP3 into an MP4 video with your own picture and a moving sound wave. Free, no sign-up, no watermark, and nothing is uploaded.',
    h1: 'MP3 to video, with your picture',
    lead: 'Pick an MP3 and a picture. OptiRender puts them together into a 1080p MP4 that YouTube, Facebook, Instagram and TikTok all take.',
    points: [
      'A sound wave that moves with your song, free',
      'Blur fill, black bars or zoom to fill, so your picture fits any shape',
      'Made on your own phone or computer, so long songs never wait in an upload queue',
      'Free videos have no watermark',
    ],
    faq: [
      ['How do I turn an MP3 into a video?', 'Pick your MP3, pick a picture, choose a shape, then tap Make video. The MP4 saves to your device.'],
      ['Is my music uploaded anywhere?', 'No. The video is made inside your browser, on your device.'],
      ['What size is the video?', 'Up to 1080p. Some phones make it a little smaller if their video chip can\'t handle 1080p.'],
    ],
  },
  {
    slug: 'lyric-video-maker',
    nav: 'Lyric video maker',
    title: 'Lyric video maker: words on screen, in time with your song',
    description: 'Make a lyric video in your browser. Paste your lyrics, tap along once to time them, then pick from 17 fonts, 5 effects and 7 animations.',
    h1: 'Make a lyric video in one listen',
    lead: 'Paste your lyrics, play your song and tap once as each line starts. That\'s the timing done. Then pick a look and make your video.',
    points: [
      '17 fonts, 5 effects (shadow, outline, glow, box, gradient) and 7 animations, including karaoke and word by word',
      '30 ready-made looks if you want it done in one tap',
      'Finds the lyrics inside Suno song files for you',
      'Lyrics are part of Pro. Try any look on the preview first, free',
    ],
    faq: [
      ['How do I time the lyrics?', 'Your song plays and you tap the big button the moment each line starts. Made a mistake? Undo rewinds a few seconds. On a computer, the space bar taps too.'],
      ['Can I do karaoke-style lyrics?', 'Yes. Karaoke lights up each word as it\'s sung, and Word by word brings words in one at a time.'],
      ['Is the lyric video maker free?', 'You can try every lyric look on the preview for free. Putting lyrics into a video needs Pro.'],
    ],
  },
  {
    slug: 'audio-to-video',
    nav: 'Audio to video',
    title: 'Audio to video converter that moves with your music',
    description: 'Convert audio to video with a picture that pulses on the beat, a moving sound wave and lyrics. Free in your browser, nothing uploaded.',
    h1: 'Audio to video, not just a still picture',
    lead: 'Most converters glue a still picture to your audio. OptiRender adds a sound wave that moves with the song, and with Pro your picture can pulse and flash on every beat.',
    points: [
      'Works with MP3, M4A and WAV, up to the length of your song',
      'Sound wave in 6 styles and 11 colour themes',
      'Beat effects: pulse, flash and shake, with a big hit on the drop (Pro)',
      'Slideshow of up to 10 photos that fade through the song (Pro)',
    ],
    faq: [
      ['Is there a length limit?', 'No set limit. Longer songs take longer to make, because the video is made on your own device.'],
      ['Do I need to sign up?', 'No. Free videos need no account. Pro gives you a key, no password needed.'],
      ['Will it work on my phone?', 'Yes. It runs in the browser on phones and computers. Keep the tab open while the video is being made.'],
    ],
  },
  {
    slug: 'music-visualizer',
    nav: 'Music visualizer',
    title: 'Music visualizer: sound wave video for your song',
    description: 'Make a music visualizer video with a sound wave that moves to your song, over your own cover art. 6 wave styles, 11 colours, free to start.',
    h1: 'A music visualizer for your cover art',
    lead: 'Pick your song and your cover. Choose a wave, a colour and how it moves. Watch it play live, then make the video.',
    points: [
      '6 wave styles: Classic, Line, LED, Peaks, Equaliser and Skyline',
      '11 colour themes, from Ember Red to Ocean',
      'Live preview that plays your song before you make anything',
      'Classic wave in Classic colours is free; the rest come with Pro',
    ],
    faq: [
      ['What is a music visualizer?', 'A video where shapes move with your song. Here it\'s a sound wave over your own picture.'],
      ['Can I see it before I make it?', 'Yes. Tap play on the live preview and it plays your song with the wave, exactly as the video will look.'],
      ['Where can I post it?', 'Anywhere that takes MP4: YouTube, Shorts, Instagram, Facebook and TikTok.'],
    ],
  },
];
