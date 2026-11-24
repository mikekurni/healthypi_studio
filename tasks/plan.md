# Implementation Plan: Sweep Eraser Bar Cursor (Live Signals)

## Overview
Replace the continuous horizontal sweep scrolling of live waveforms with a
clinical-monitor style stationary trace: the grid stays fixed, samples land at
fixed horizontal slots keyed to their sample index, and a narrow blank eraser
bar sweeps left-to-right then wraps to X=0. No UI rebuilds, no new state
surface, no new settings.

Branch: `feature/sweep-eraser-bar-cursor` (parent `feature/record-derived-leads`).

## Current behaviour (analysis)
`_TracePainter.paint` in `lib/widgets/hpi/hpi_wave.dart` maps the visible
window's samples linearly across the canvas width: oldest at x=0, newest at
x=width. As `writeIndex` advances the whole trace shifts left, so the waveform
scrolls horizontally against a stationary grid. Direction is newest-on-right,
i.e. leftward motion.

## Architecture Decisions
- Keep the circular buffer, ticker, and repaint notifier untouched. Only the
  x-mapping inside `_TracePainter.paint` changes.
- Use each channel's existing `channelSampleIndex` as the absolute sample ordinal
  for slot placement (`slot = sampleIndex % windowSamples`). No new counter.
- Window period = `wanted` (full `windowSeconds` sample count), not the
  possibly-shorter available count, so slot positions are stable once the
  buffer fills.
- Eraser gap is a fixed 12 px measured in canvas pixels, converted to slots;
  samples whose slot falls in the gap are skipped, leaving grid lines visible.
- No new constructor parameters, settings, or dependencies.

## Task List

### Phase 1: Core painter change
- [x] Task 1: Remap x from chronological-linear to sample-index modulo window.
  - Acceptance: newest sample no longer shifts the whole trace; each sample keeps
    a fixed slot while the pen advances.
  - Files: `lib/widgets/hpi/hpi_wave.dart`
  - Scope: S
- [x] Task 2: Split the path at wrap and at the eraser gap so no long connector
  line is drawn across the blank region.
  - Acceptance: trace renders as at most two segments per paint; no diagonal
    spanning the canvas at the wrap boundary.
  - Files: `lib/widgets/hpi/hpi_wave.dart`
  - Scope: S
- [x] Task 3: Skip samples inside the 12 px eraser gap ahead of the pen.
  - Acceptance: a blank vertical band ~12 px wide is visible and sweeps with the
    pen; grid lines remain visible inside it.
  - Files: `lib/widgets/hpi/hpi_wave.dart`
  - Scope: S

### Checkpoint: Phase 1
- [ ] `flutter analyze --no-fatal-infos` zero errors/warnings
- [ ] `flutter test` passes (wave_trace_test included)

### Phase 2: Verification and robustness
- [ ] Task 4: Confirm buffer-not-full and paused cases still render without
  artefacts (manual check on device/simulator with no data and after pause).
  - Acceptance: no stray lines, no crash when `available < 2`.
  - Files: `lib/widgets/hpi/hpi_wave.dart` (guard only if needed)
  - Scope: XS
- [ ] Task 5: Add/adjust tests asserting sweep stationarity if the existing
  wave_trace tests need updating for the new geometry.
  - Acceptance: `wave_trace_test.dart` green; no weakened assertions.
  - Files: `test/wave_trace_test.dart`
  - Scope: S

### Checkpoint: Complete
- [ ] All acceptance criteria met
- [ ] Ready for review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Sample index not contiguous after pause/resume | Medium | channelSampleIndex persists across pause; only clear() resets it |
| Gap too wide on narrow canvases | Low | clamp gapSlots to windowSamples/4 |
| Performance regression from modulo | Low | single integer modulo per sampled point, same loop |
| Tests assert old scrolling geometry | Medium | update tests to new invariants, never delete |

## Open Questions
- None. Eraser width fixed at 12 px per request (~10-15 px).