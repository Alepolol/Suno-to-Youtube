// Checks this browser can make videos at all, before the user does any work.
export function browserProblem() {
  if (!('VideoEncoder' in window) || !('AudioEncoder' in window)) {
    return 'This browser cannot make videos yet. Please open OptiRender in Chrome or Edge (computer or Android), or a recent Safari on iPhone or Mac.';
  }
  return null;
}
