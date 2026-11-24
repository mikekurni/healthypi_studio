# Todo

## Phase 1: Core painter change
- [x] Task 1: Remap x from chronological-linear to sample-index modulo window
- [x] Task 2: Split path at wrap and eraser gap (no connector line)
- [x] Task 3: Skip samples inside 12 px eraser gap ahead of pen

## Checkpoint: Phase 1
- [x] `flutter analyze --no-fatal-infos` clean
- [x] `flutter test` green

## Phase 2: Verification and robustness
- [x] Task 4: Buffer-not-full and paused cases render cleanly
- [x] Task 5: Update wave_trace tests for new geometry

## Checkpoint: Complete
- [x] All acceptance criteria met
- [x] Ready for review