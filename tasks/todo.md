# Todo: Clinical ECG Report PDF

## Phase 0: Contract and fixtures
- [x] Task 0.1: Define report geometry constants and 12-lead map
- [x] Task 0.2: Add synthetic fixtures and failing tests

## Phase 1: Data preparation
- [x] Task 1.1: Read report window with timestamps
- [x] Task 1.2: Build per-lead series and availability map
- [x] Task 1.3: Detect gaps
- [x] Task 1.4: Compute per-cell median baseline

## Phase 2: Renderers
- [x] Task 2.1: Grid renderer (5 mm solid red, 1 mm red dots)
- [x] Task 2.2: Trace renderer (exact mm, clip, gap pen lift)
- [x] Task 2.3: Calibration pulse (1 mV, 200 ms)
- [x] Task 2.4: Lead labels and Not recorded labels

## Phase 3: Pages
- [x] Task 3.1: 3x4 simultaneous page with rhythm strip
- [x] Task 3.2: 6x1 limb page
- [x] Task 3.3: 6x1 chest page
- [x] Task 3.4: Summary page
- [x] Task 3.5: Pagination at 50 mm/s
- [x] Task 3.6: Header and footer blocks

## Phase 4: Metadata and Settings
- [x] Task 4.1: Extend StudioSession with patient name, patient ID, height, weight, location, comments, interpretation
- [x] Task 4.2: Add fields to Settings > Session
- [x] Task 4.3: Pass fields into report header and session custom tags

## Phase 5: Integration and verification
- [x] Task 5.1: Wire report pack into Records export
- [x] Task 5.2: Golden PDF checks
- [x] Task 5.3: Analyze and test
- [x] Task 5.4: Update docs and feature matrix
- [x] Task 5.5: Rebuild Graphify
- [x] Task 5.6: Commit each task separately

## Checkpoints
- [x] Analyze/tests after each phase
- [x] Review rendered PDF against source pages 1, 4, 5, and 7

## Follow-up: Report accuracy fixes
- [x] Timestamp every recorded sample
- [x] Repair legacy flush-batch timestamps
- [x] Normalize device branding
- [x] Remove manual Interpretation input
- [x] Add device AI Interpretation placeholder
- [x] Add unit-aware height and weight
- [x] Add heart-rate measurement
- [x] Add firmware AI and option C backlog
- [x] Update docs
- [x] Add bold red column dividers
- [x] Cascade filters and keep recordings raw
- [x] Apply ECG filter to the PDF and footer
