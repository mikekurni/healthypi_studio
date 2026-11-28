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

## Folder rename: healthypi_studio -> porta_studio / healthypi_fw -> porta_fw
- [ ] Confirm exact folder names with `ls ~/Projects/hpi6`
- [ ] Rename only the intended folders
- [ ] Edit `docs/CROSS_REPO_WORKFLOW.md` paths and clone example
- [ ] Rebuild graphify from parent: `/graphify ~/Projects/hpi6/porta_studio ~/Projects/hpi6/porta_fw`
- [ ] Run `flutter clean` in the studio repo to regenerate ephemeral paths
- [ ] Verify `git status`, `flutter analyze --no-fatal-infos`, and `flutter test`