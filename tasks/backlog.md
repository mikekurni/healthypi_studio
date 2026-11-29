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
