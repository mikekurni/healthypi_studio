# Backlog

Features and improvements noted but not yet planned.

## Calipers (measurement tool) on the Live canvas

- Status: next feature
- Location: `lib/screens/studio/live_screen.dart` (toolbar, `_MarkerButton` neighbour), `lib/widgets/hpi/hpi_wave.dart` (`HpiWaveTrace`)
- Needs: cursor painting in `HpiWaveTrace`, pointer handling, snap-to-sample, readout widget
- Effort: ~half a day
- Notes: a `showCursors` flag already exists but no painter reads it, so the toolbar button is disabled. Remove the placeholder or implement the tool.

## Firmware ECG interpretation (AAMI 5-class)

- Status: backlog; the manual Interpretation field is removed from Session
- Firmware: `healthypi_fw/app_m7/src/core/sample_formats.h` (`hp6_infer_sample`), `healthypi_fw/app_m7/src/healthylink/npu_stream.c`, `npu_infer.c`
- Studio: `DataParser.inferStream` already parses `InferSample`; nothing consumes it, records it, or shows it
- AAMI classes: `0 N`, `1 S`, `2 V`, `3 F`, `4 Q`
- Flags: `HP6_INF_STUB`, `HP6_INF_LOW_CONF`, `HP6_INF_ECG_SUSPECT`
- Needs: consume the stream, persist per-beat inference events in `.hpd`, aggregate class/confidence/flags in the report, drop stub and low-confidence beats, and label it as device AI, never as a diagnosis

## Full ECG measurements (option C)

- Status: backlog after heart rate only
- Current: heart rate is estimated from R peaks; PR, QRS, QT/QTc, and P/QRS/T axis print `--`
- Needs: validated ECG delineation, confidence gating, and a fallback to `--` when the signal is poor
- Do not print intervals or axis without validation; they are clinical measurements, not display values

## HealthyPi Core (RP2350B) support — fork-only port

- Status: backlog; blocked on hardware. Do not merge into `main` until a Core
  board is available to verify detection, streaming, and firmware update.
- No upstream pull request. This is a local fork feature, kept in the fork delta
  list and merged into `origin/main` only.
- Upstream source: `Protocentral/healthypi_studio` branch
  `feat/healthypi-core`, commit `eb879d1` (2026-11-22). That branch is based on
  `6db7895` and is four commits behind `v1.1.0`, so port it; do not merge it
  as-is.
- What it adds: Core USB identity (`1209:FF90` plus product string
  `HealthyPi Core`), one-port SMP connect, `CoreStreamRouter` for unsolicited
  group-64 stream frames, Core device page, Core firmware column, and the
  channels a Core does not produce.
- Fork files it will touch: `lib/services/live_data_pump.dart`,
  `lib/services/recording_engine.dart`, `lib/screens/studio/connect_screen.dart`,
  `lib/screens/studio/device_screen.dart`, `lib/shell/studio_shell.dart`.
  Preserve PortaCardio branding, derived leads, demo ECG, recording identity,
  auto-stop, and the ECG report pipeline during the port.

### Blocker: mcumgr_dart 0.5.0

- `feat/healthypi-core` needs `SmpClient.unsolicited`, added in `mcumgr_dart`
  0.5.0. pub.dev and `Protocentral/mcumgr_dart` still publish 0.4.0 only.
- The upstream branch uses `dependency_overrides` with
  `mcumgr_dart: path: ../mcumgr_dart`; that path does not exist in this clone and
  cannot resolve in CI.
- Preferred local fix: keep `mcumgr_dart: ^0.4.0` and feed the existing
  `SmpClient.log` sink into `SmpSerialClient.notifications`. `CoreStreamRouter`
  already ignores non-stream frames, so a filtered inbound log is equivalent.
- Alternative: fork or publish `mcumgr_dart` 0.5.0. Use only if another consumer
  needs the public `unsolicited` API. Never commit the sibling path override.
- Verify with `flutter pub get` and `flutter test test/smp_control_test.dart`.

### Unverified path: UF2 and picotool

- Upstream adds `lib/services/firmware/uf2.dart`,
  `lib/services/firmware/uf2_updater.dart`, and
  `lib/services/firmware/picotool.dart`, plus the BOOTSEL flow in
  `lib/services/firmware_update_service.dart` and `reset_bootsel` in
  `lib/services/smp_serial_client.dart`.
- None of this has run on a Core board here. Verify later:
  - Core enumerates as `1209:FF90` with product string `HealthyPi Core`.
  - Connect refuses a HealthyPi 5 that shares the same VID:PID.
  - SMP echo confirms the board before use.
  - `reset_bootsel` reboots to the RP2350 ROM bootloader, and picotool finds it.
  - A UF2 image installs and the board returns with the expected version.
  - HP6 bundle/C6 path still rejects UF2, and Core still rejects HP6 bundles.
- While blocked, the HP6 firmware update path must stay unchanged: release-key
  bundle verification, recovery, C6 guard, and the group-64 catalog.
- Acceptance: analyzer zero, full test suite green, and hardware checklist above
  signed off. Until then, keep the work on `feature/healthypi-core-port`.
