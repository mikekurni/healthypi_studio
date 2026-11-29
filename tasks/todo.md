# Todo: Clinical ECG Report PDF

## Phase 0: Contract and fixtures
- [ ] Task 0.1: Define report geometry constants and 12-lead map
- [ ] Task 0.2: Add synthetic fixtures and failing tests

## Phase 1: Data preparation
- [ ] Task 1.1: Read report window with timestamps
- [ ] Task 1.2: Build per-lead series and availability map
- [ ] Task 1.3: Detect gaps
- [ ] Task 1.4: Compute per-cell median baseline

## Phase 2: Renderers
- [ ] Task 2.1: Grid renderer (5 mm solid red, 1 mm red dots)
- [ ] Task 2.2: Trace renderer (exact mm, clip, gap pen lift)
- [ ] Task 2.3: Calibration pulse (1 mV, 200 ms)
- [ ] Task 2.4: Lead labels and Not recorded labels

## Phase 3: Pages
- [ ] Task 3.1: 3x4 simultaneous page with rhythm strip
- [ ] Task 3.2: 6x1 limb page
- [ ] Task 3.3: 6x1 chest page
- [ ] Task 3.4: Summary page
- [ ] Task 3.5: Pagination at 50 mm/s
- [ ] Task 3.6: Header and footer blocks

## Phase 4: Metadata and Settings
- [ ] Task 4.1: Extend StudioSession with height, weight, location, comments
- [ ] Task 4.2: Add fields to Settings > Session
- [ ] Task 4.3: Pass fields into report header

## Phase 5: Integration and verification
- [ ] Task 5.1: Wire report pack into Records export
- [ ] Task 5.2: Golden PDF checks
- [ ] Task 5.3: Analyze and test
- [ ] Task 5.4: Update docs and feature matrix
- [ ] Task 5.5: Rebuild Graphify
- [ ] Task 5.6: Commit each task separately

## Checkpoints
- [ ] Analyze/tests after each phase
- [ ] Review rendered PDF against source pages 1, 4, 5, and 7
