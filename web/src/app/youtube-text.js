// Ready-to-paste YouTube title, description and tags. Same rules as the
// Android app (lib/utils/youtube_text.dart), minus lyrics and albums.

const PLAY_LINK = 'https://play.google.com/store/apps/details?id=com.optimistcreative.suno_to_youtube';

function split(title) {
  const i = title.indexOf(' - ');
  return i < 0 ? { song: title.trim(), artist: null } : { song: title.slice(0, i).trim(), artist: title.slice(i + 3).trim() };
}

const tag = (s) => `#${s.replace(/[^\p{L}\p{N}]/gu, '')}`;

export function youtubeText({ title, about = '', credit = true }) {
  const { song, artist } = split(title || 'My song');
  const t = (title.trim() || song).slice(0, 100);
  const blocks = [
    artist ? `${song} by ${artist}` : song,
    about.trim(),
    [tag(song), artist && tag(artist), '#Suno', '#AIMusic'].filter((h) => h && h.length > 1).join(' '),
    credit ? `Video made with OptiRender: ${PLAY_LINK}` : '',
  ].filter(Boolean);
  const seen = new Set();
  const tags = [song, artist, artist && `${song} ${artist}`, 'suno', 'suno ai', 'ai music']
    .filter(Boolean)
    .map((x) => x.replace(/,/g, ' ').replace(/\s+/g, ' ').trim())
    .filter((x) => x && !seen.has(x.toLowerCase()) && seen.add(x.toLowerCase()));
  return { title: t, description: blocks.join('\n\n').slice(0, 5000), tags: tags.join(', ') };
}
