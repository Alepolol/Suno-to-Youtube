// The demo's cover picture, drawn in code: a night drive under a big sun,
// in OptiRender's orange and red.
export function drawDemoCover(size = 1080) {
  const c = document.createElement('canvas');
  c.width = c.height = size;
  const g = c.getContext('2d');
  const sky = g.createLinearGradient(0, 0, 0, size);
  sky.addColorStop(0, '#12002a');
  sky.addColorStop(0.55, '#5a0b3c');
  sky.addColorStop(0.62, '#ff5a1f');
  sky.addColorStop(0.63, '#140016');
  sky.addColorStop(1, '#05000a');
  g.fillStyle = sky;
  g.fillRect(0, 0, size, size);
  // Stars.
  g.fillStyle = '#ffffffaa';
  for (let i = 0; i < 90; i++) g.fillRect((i * 389) % size, (i * 211) % (size * 0.5), 2, 2);
  // Sun with stripes.
  const cx = size / 2, cy = size * 0.5, r = size * 0.22;
  const sun = g.createLinearGradient(0, cy - r, 0, cy + r);
  sun.addColorStop(0, '#ffd54f');
  sun.addColorStop(1, '#ff0033');
  g.save();
  g.beginPath();
  g.arc(cx, cy, r, 0, Math.PI * 2);
  g.clip();
  g.fillStyle = sun;
  g.fillRect(cx - r, cy - r, r * 2, r * 2);
  g.fillStyle = '#5a0b3c';
  for (let k = 0; k < 6; k++) g.fillRect(cx - r, cy + r * (0.1 + k * 0.16), r * 2, r * 0.03 + k * 2);
  g.restore();
  // Road grid.
  const horizon = size * 0.625;
  g.strokeStyle = '#ff2d7a';
  g.lineWidth = 2;
  for (let k = -10; k <= 10; k++) {
    g.beginPath();
    g.moveTo(cx + k * 8, horizon);
    g.lineTo(cx + k * size * 0.12, size);
    g.stroke();
  }
  for (let k = 1; k < 10; k++) {
    const y = horizon + (size - horizon) * (k / 10) ** 2;
    g.beginPath();
    g.moveTo(0, y);
    g.lineTo(size, y);
    g.stroke();
  }
  return c;
}
