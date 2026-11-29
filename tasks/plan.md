# Implementation Plan: ECG Report PDF (3x4 Layout)

## Overview
Replicate a conventional ECG report PDF with 3x4 lead layout, metadata header, measurements, and footer.

## Architecture Decisions
- Reuse recording metadata and subject/session metadata for header.
- Add report template in RecordingExportService.
- Keep existing per-lead PDF as fallback.

## Task List

### Phase 1: Session metadata UI
- [x] Task 1: Add patient/session fields in Settings > Session.

### Phase 2: Report layout
- [x] Task 2: Implement 3x4 lead grid page.
- [x] Task 3: Add header metadata and measurements.
- [x] Task 4: Add footer scale/filters/page numbers.

### Phase 3: Integration
- [x] Task 5: Wire report export to Records.
- [x] Task 6: Update docs.

## Risks
| Risk | Impact | Mitigation |
|------|--------|------------|
| Large layout complexity | High | Reuse grid helper |
| Measurements accuracy | Medium | Use available HRV/derived values |

## Open Questions
- None.