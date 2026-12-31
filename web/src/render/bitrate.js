// Same rule as the Android app (video_encoder.dart): a still picture needs
// far fewer bits than a moving one. Scaled to the frame size.
export function videoBitrate({ width, height, moving }) {
  const at1080p = moving ? 5_000_000 : 2_000_000;
  const scaled = (at1080p * width * height) / (1920 * 1080);
  return Math.round(Math.min(12_000_000, Math.max(1_000_000, scaled)));
}
