// Checks this browser can make videos at all, before the user does any work.
// Only the video encoder is required: MP3 and M4A sound is copied as it is
// (see render/song-track.js), so no sound encoder is needed for them.
export function browserProblem() {
  if (!('VideoEncoder' in window) || !('VideoFrame' in window)) {
    return 'This browser cannot make videos yet. On iPhone or Mac, update to the latest iOS or macOS and use Safari. On a computer or Android, use Chrome or Edge.';
  }
  return null;
}
