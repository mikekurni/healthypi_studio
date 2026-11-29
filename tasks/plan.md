# Implementation Plan: Paper-Like PDF Export and Recording Duration Preset

## Overview
Enhance PDF export to render conventional ECG paper (grid + per-lead waveforms including computed leads) and add a recording duration preset with auto-stop.

## Architecture Decisions
- Keep raw recording unchanged; PDF is display/export only.
- Add `recordingDurationPreset` to StudioSettings (manual/10/30/60 s).
- Recording engine auto-stops when preset duration reached.
- PDF uses first N seconds (preset or 10 s) to limit size.

## Task List

### Phase 1: Recording duration preset
- [ ] Task 1: Add preset enum and setting.
- [ ] Task 2: Auto-stop recording at preset duration.

### Phase 2: Paper PDF rendering
- [ ] Task 3: Draw conventional grid in PDF.
- [ ] Task 4: Plot per-lead waveforms (measured + computed).
- [ ] Task 5: Add calibration pulse and labels.

### Phase 3: Integration
- [ ] Task 6: Use preset duration for export length.
- [ ] Task 7: Update settings UI and docs.

## Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| Long recordings huge PDF | Medium | Limit to preset/10 s |
| Auto-stop reliability | Medium | Timer in recording engine |

## Open Questions
- Default preset: 10 s.