# Implementation Plan: Conventional ECG Report PDF (Sample-Matched)

## Overview
Replicate the sample ECG report PDF with standard grid (1 mm dots / 5 mm squares),
correct 25 mm/s × 10 mm/mV scaling, 4×3 12-lead layout, header metadata, footer,
and flat lines for missing leads.

## Architecture Decisions
- Use fixed mm scaling (2.83465 pt/mm).
- Grid drawn first; trace on top.
- Downsample by stride with min/max preservation.
- Missing leads rendered as flat baseline.

## Task List

### Phase 1: Grid and scale
- [ ] Task 1: Draw 5 mm squares with 1 mm dotted interior.
- [ ] Task 2: Fix waveform scaling to 25 mm/s and 10 mm/mV.

### Phase 2: Layout
- [ ] Task 3: Implement 4×3 lead grid (12 leads).
- [ ] Task 4: Add header metadata and measurements.
- [ ] Task 5: Add footer scale/filters/page numbers.

### Phase 3: Missing leads and multi-page
- [ ] Task 6: Render missing leads as flat baseline.
- [ ] Task 7: Add multi-page layouts (6×2, 6×1, rhythm).

## Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| Amplitude scaling | High | Fixed gain constants |
| Downsampling gaps | Medium | Min/max per stride |
| Grid obscures trace | Low | Draw trace last |

## Open Questions
- None.