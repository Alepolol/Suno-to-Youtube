// Hands the finished video to the user: the phone's share sheet (so they
// can pick the YouTube app) where the browser allows it, else a download.

export function canShareVideo(file) {
  return !!(navigator.canShare && navigator.canShare({ files: [file] }));
}

export async function shareVideo(file) {
  await navigator.share({ files: [file], title: file.name });
}

export function downloadVideo(blob, name) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = name;
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 60_000);
}

export const safeName = (s) => (s || 'OptiRender video').replace(/[\\/:*?"<>|]+/g, ' ').trim() + '.mp4';
