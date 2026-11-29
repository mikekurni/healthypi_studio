# Implementation Plan: Clinical ECG Report PDF

## Overview

Replace the current one-page 3x3 PDF export with a clinical report pack that
matches the reference `docs/ECG-Sample-Report.pdf`:

1. 3x4 simultaneous ECG report.
2. 6x1 limb-lead report.
3. 6x1 chest-lead report.
4. Summary page.

The existing per-lead PDF export stays as a fallback.

## Locked Decisions

| Decision | Choice |
|---|---|
| Page scope | 3x4, 6x1, summary |
| Missing leads | Flat baseline on the normal grid, labelled `Not recorded` |
| Page size | A4 landscape, 842 x 595 pt |
| Pagination | Split long traces across pages; follow the source report's page-per-format pattern |
| Paper speed | From Settings: 25 or 50 mm/s |
| Gain | From Settings: 5, 10, or 20 mm/mV |
| Calibration pulse | 1 mV tall, 200 ms wide, at the left edge of each lead trace |
| Grid | 5 mm solid red lines, 1 mm red dots at intersections |
| Missing data | Never fabricate values or waveforms |

Confirmed: `6x1` means both source variants, limb leads (page 4) and chest
leads (page 5).

Confirmed: pagination follows the PDF 1 source pack's page-per-format layout.

Confirmed: V2-V6 are flat with an explicit reader note, on the normal grid.

Confirmed: add height, weight, location, and comments to the patient/session
fields.

## Existing Baseline

`RecordingExportService.exportToPDF` already contains a partial multi-page
renderer from commits `c49e8be`, `797d7d7`, and `8c46e1b`:

- 3x4 page with V4-V6 flat.
- 6x2 page.
- 6x1 limb page.
- Gray dotted minor grid and gray 5 mm lines.
- Correct 10 mm/mV amplitude factor.
- Footer scale and page text.

It still needs the work in this plan:

- Red 5 mm lines and red 1 mm dots.
- Timestamp-based x-axis and gap handling.
- 2.5 s per column, not 10 s stretched across each cell.
- 3x4 lead order with V1 only once, plus lead II rhythm strip.
- Calibration pulse.
- 6x1 chest page and summary page.
- `Not recorded` labels.
- Real header fields and honest footer.
- Pagination at 50 mm/s.

The uncommitted working-tree change that reverted this multi-page work was
stashed, not committed.

## Geometry and Mapping

### Units

The PDF canvas uses points. Use one conversion constant:

```text
1 mm = 2.83465 pt
```

### Time axis

```text
x_pt = t_seconds * speed_mm_per_s * 2.83465
```

- 25 mm/s: 1 small square = 1 mm = 40 ms; 1 large square = 5 mm = 200 ms.
- 50 mm/s: 1 small square = 1 mm = 20 ms; 1 large square = 5 mm = 100 ms.
- 500 SPS at 25 mm/s: 0.1417 pt per sample, about 7 samples per point.
- 500 SPS at 50 mm/s: 0.2835 pt per sample.

### Voltage axis

Samples are stored in mV. Use:

```text
y_pt = baseline_pt - v_mV * gain_mm_per_mv * 2.83465
```

- 10 mm/mV: 1 mV = 28.3465 pt.
- 5 mm/mV: 1 mV = 14.1732 pt.
- 20 mm/mV: 1 mV = 56.693 pt.

Baseline is the median of the samples in the cell, not zero. This keeps a
wandering trace inside its cell without changing amplitude.

### Calibration pulse

- Height: 1 mV * gain_mm_per_mv * 2.83465.
- Width: 0.2 s * speed_mm_per_s * 2.83465.
- At 25 mm/s and 10 mm/mV: 28.3465 x 14.1732 pt, i.e. 10 x 5 mm.
- Draw one pulse at the left edge of every lead trace, including missing leads.

### Grid

- Large square: 5 mm solid red line, about 0.5 pt.
- Small square: no line. Draw a red dot at each 1 mm intersection.
- Missing-lead cells keep the full grid background.

### A4 landscape budget

- Page: 842 x 595 pt.
- Margins: 28 pt left and right, 20 pt top and bottom.
- Header: about 90 pt.
- Footer: about 22 pt.
- Grid height: about 440 pt.
- 3x4 page: 4 rows at about 110 pt = 39 mm per row. At 10 mm/mV this shows
  about +/-1.95 mV per row.
- 6x1 page: 6 rows at about 73 pt = 26 mm per row. At 10 mm/mV this shows
  about +/-1.3 mV per row.
- Clamp traces at the cell boundary. Do not let one lead draw into the next.

## Page Layouts

### 3x4 simultaneous page

```text
Row 1: I    aVR  V1   V4
Row 2: II   aVL  V2   V5
Row 3: III  aVF  V3   V6
Row 4: II rhythm strip, full width
```

- Each of the four columns shows 2.5 s at 25 mm/s.
- At 50 mm/s each column shows 1.25 s. A 10 s recording becomes two pages.
- The rhythm strip spans the full page width for the page's time window.
- V1 is real. V2-V6 are flat and labelled `Not recorded`.
- Lead III, aVR, aVL, aVF are computed from lead I and lead II.

### 6x1 limb page

```text
I
II
III
aVR
aVL
aVF
```

- One lead per row, full page width.
- At 25 mm/s a page shows about 11 s; split at 10 s.
- At 50 mm/s a page shows about 5.5 s; split into two pages.

### 6x1 chest page

```text
V1
V2
V3
V4
V5
V6
```

- V1 real. V2-V6 flat and labelled `Not recorded`.

### Summary page

Show only data we actually have:

- Patient: name, ID, age or date of birth, gender, height, weight.
- Recording: recorded time, device, location.
- Recording summary: duration, total samples, sample rate, leads recorded,
  leads not recorded.
- Settings: paper speed, gain, filter state.
- Comments: free text entered by the user.

Do not print heart rate, PR, QRS, QT, QTc, axis, or a diagnosis unless the
value is measured. Use `--` or omit the row.

## Header and Footer

Header blocks, left to right:

1. Patient Details: Patient name, Patient ID, Gender, Date of Birth or Age,
   Height, Weight.
2. Recording Details: Recorded, Device, Location.
3. Measurements: only measured values; otherwise `--`.
4. Interpretation: separate user-entered text, blank by default.
5. Comments: separate user-entered text, blank by default.

Footer:

- `Scale: <speed> mm/s <gain> mm/mV 5 mm/sqr.`
- Real filter state. Do not print `0.05-150 Hz` unless that filter was applied.
- `Page n of N`.
- Print date.
- `Data must be reviewed by a qualified physician.`
- App name and version, not a copied copyright line.

## Task List

### Phase 0: Contract and fixtures

- [ ] Task 0.1: Define report geometry constants and the 12-lead map.
  - Acceptance: one source of truth for mm-to-pt, lead order, page margins,
    row heights, column widths, and page size.
- [ ] Task 0.2: Add synthetic fixtures and failing tests.
  - 1 mV square wave must render 10 mm peak-to-peak at 10 mm/mV.
  - 1 s at 25 mm/s must render 25 mm.
  - 200 ms calibration pulse must render 5 mm wide at 25 mm/s.
  - A 3 mV signal must clamp inside the cell.
  - A synthetic 100 ms gap must not compress the surrounding samples.
  - Missing V2-V6 must render a flat baseline, a grid, and a label.

### Phase 1: Data preparation

- [ ] Task 1.1: Read the full report window with timestamps.
  - Use `MultiChannelSample.timestampMicros`; do not map sample index to x.
- [ ] Task 1.2: Build per-lead series and mark availability.
  - Real: I, II, V1.
  - Computed: III, aVR, aVL, aVF.
  - Missing: V2, V3, V4, V5, V6.
- [ ] Task 1.3: Detect gaps.
  - Compare each timestamp delta with the median interval.
  - Delta above 2x median starts a gap; lift the pen across the gap.
- [ ] Task 1.4: Compute a per-cell median baseline.

### Phase 2: Renderers

- [ ] Task 2.1: Grid renderer.
  - 5 mm solid red lines.
  - 1 mm red dots.
  - Same grid in missing-lead cells.
  - Benchmark the dot count; cache a 5 mm tile if the export takes over 5 s.
- [ ] Task 2.2: Trace renderer.
  - Exact mm mapping.
  - Clip to the cell rectangle.
  - Pen lift on gaps.
  - No smoothing or invented interpolation.
- [ ] Task 2.3: Calibration pulse.
  - 1 mV tall, 200 ms wide, scaled by gain and speed.
- [ ] Task 2.4: Lead labels and `Not recorded` labels.

### Phase 3: Pages

- [ ] Task 3.1: 3x4 simultaneous page with rhythm strip.
- [ ] Task 3.2: 6x1 limb page.
- [ ] Task 3.3: 6x1 chest page.
- [ ] Task 3.4: Summary page.
- [ ] Task 3.5: Pagination at 50 mm/s.
  - 3x4: 1.25 s per column, two pages for 10 s.
  - 6x1: about 5.5 s per page, two pages for 10 s.
  - Page numbering across the whole pack.
- [x] Task 3.6: Header and footer blocks.

### Phase 4: Metadata and Settings

- [x] Task 4.1: Extend `StudioSession` with separate patient name, patient ID,
  height, weight, location, comments, and interpretation.
  - Keep session ID, age, gender, and protocol note.
- [x] Task 4.2: Add the fields to Settings > Session.
- [x] Task 4.3: Pass the fields into the report header and session custom tags.

### Phase 5: Integration and verification

- [x] Task 5.1: Wire the report pack into Records export.
  - Keep the per-lead export as a fallback.
- [x] Task 5.2: Golden PDF checks.
  - Page count, page size, title text, lead labels, `Not recorded` labels,
    footer text.
- [x] Task 5.3: Run `flutter analyze --no-fatal-infos` and `flutter test`.
- [x] Task 5.4: Update `docs/` and `docs/UPSTREAM_FEATURE_MATRIX.md`.
- [x] Task 5.5: Rebuild Graphify, repo and parent graph.
- [x] Task 5.6: Commit each task separately.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Wrong amplitude unit | Flat or clipped traces | Test 1 mV = 10 mm; samples are mV, not uV |
| A4 height too short | Clipping at 10 mm/mV | Clamp at cell edge; document visible range; offer 5 mm/mV |
| Missing V2-V6 | Reader mistakes flat line for asystole | `Not recorded` label on every missing cell |
| Sample gaps | Compressed waveform, false rhythm | Timestamp x-axis, pen lift, test with synthetic gap |
| Baseline wander | Trace leaves the cell | Median baseline per cell; no filter unless stated |
| Grid dot count | Slow export, large file | Benchmark; cache 5 mm tile; single fill path |
| 50 mm/s pagination | Split waveform, wrong page count | Fixed time window per page; test page count and continuity |
| Measurements | Invented clinical values | Print only measured data; `--` otherwise |
| Interpretation text | False diagnosis | User-entered only, blank by default |
| Page rotation | Print/read orientation wrong | True landscape page, no rotation flag |
| Large recordings | Memory and time | Report window capped at 10 s; metadata for totals |

## Confirmed Decisions

1. Pagination follows the PDF 1 source pack's page-per-format layout.
2. `6x1` includes both limb and chest pages.
3. Patient name and Patient ID are separate fields.
4. Interpretation and Comments are separate fields.
5. Add height, weight, and location to Settings > Session.
6. V2-V6 stay on the grid with flat baselines and a `Not recorded` label.

## Follow-up: Report accuracy fixes

- [x] Fix per-sample recording timestamps.
- [x] Repair legacy flush-batch timestamps at export.
- [x] Normalize device branding to PortaCardio 6.
- [x] Remove the manual Interpretation field.
- [x] Keep `Interpretation (device AI)` visible with `--`.
- [x] Make height and weight unit-aware, stored canonically in cm and kg.
- [x] Add heart-rate measurement from R peaks.
- [x] Track firmware AAMI interpretation and full ECG measurements in the backlog.
- [x] Update tracked and internal docs.
- [x] Add bold red column dividers.
- [x] Cascade the ECG filter chain and keep recordings raw.
- [x] Apply the ECG filter chain to the PDF and label it in the footer.
