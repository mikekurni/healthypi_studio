# Implementation Plan: Dual ECG Views and Paper-Like PDF Export

## Overview
Add two Live view modes: Digital (current sweep/eraser) and Conventional
(paper-speed emulation with mm/mV grid and gain). Add settings for paper speed
and gain, a view toggle, and paper-like PDF export from recordings.

## Architecture Decisions
- Keep raw recording unchanged; conventional rendering is display/export only.
- Add `viewMode`, `paperSpeedMmPerSec`, `gainMmPerMv` to `StudioSettings`.
- Reuse `HpiWaveTrace` with a mode flag or a new `_ConventionalTracePainter`.
- PDF export uses existing recording data; no new storage format.

## Task List

### Phase 1: Settings and view toggle
- [ ] Task 1: Add view mode and paper settings to StudioSettings.
- [ ] Task 2: Add Digital/Conventional toggle in Live toolbar.

### Phase 2: Conventional view
- [ ] Task 3: Implement conventional painter with paper grid and gain.
- [ ] Task 4: Add calibration pulse indicator.

### Phase 3: PDF export
- [ ] Task 5: Generate paper-like PDF from recorded data.
- [ ] Task 6: Add export action in Records.

### Checkpoints
- [ ] Analyze/tests pass after each phase.

## Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| Performance | Medium | Reuse painter, no heavy new loops |
| Export size | Medium | Limit duration/pages |

## Open Questions
- Default view mode? (Digital recommended)