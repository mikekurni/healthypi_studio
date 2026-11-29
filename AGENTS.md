# AGENTS.md

Guidance for agents working in this repo. HealthyPi Studio is a Flutter desktop
app (macOS, Windows, Linux) for HealthyPi 6 hardware. Mobile and web targets are
deleted; do not add them back.

## Git workflow

- `origin` is your fork: `mikekurni/healthypi_studio`. Its `main` is the trunk.
- One feature per branch, named `feature/<slug>` in kebab-case.
- When the user says "create a new feature called <name>", infer and run
  `git checkout -b feature/<slug> main` plus
  `git config branch.feature/<slug>.parent main`, where `<slug>` is `<name>`
  lowercased with spaces and underscores turned to hyphens and other
  non-alphanumeric characters dropped.
- Never commit directly to `main`; merge finished features into it.
- A new feature starts at the tip of the last feature branch (or `main` when the
  previous feature has already been merged into it), not at a stale base:

  ```bash
  git checkout -b feature/<new> feature/<previous>
  git config branch.feature/<new>.parent feature/<previous>
  ```

- Finish a feature by merging it into `main` and pushing:

  ```bash
  git checkout main && git merge --no-ff feature/<slug> && git push origin main
  ```

- After a merge, rebase anything stacked above it:

  ```bash
  git rebase --onto main feature/<merged> feature/<next>
  ```

- Never merge `main` into a feature branch; rebase instead.
- Before merging, `flutter analyze --no-fatal-infos` must report zero errors and
  warnings and `flutter test` must pass.
- `upstream` is `Protocentral/healthypi_studio`, read-only. Sync the trunk
  occasionally with `git fetch upstream && git rebase upstream/main main`.
- Check `git branch --show-current` and `git status` before committing.
- Commits are single-concern, sentence-case subject (see `git log`), no WIP or
  fixup commits left behind.

## Build and checks

Requires Flutter 3.44+ stable and Dart `^3.10.0`.

```bash
flutter pub get
flutter run -d macos                  # or windows / linux
flutter build macos --release
flutter analyze --no-fatal-infos      # must stay at zero errors and warnings
flutter test
dart run tool/gen_protocol.dart       # regenerate lib/protocol/*.g.dart
```

- `flutter analyze` must report zero errors and zero warnings. `info` lints are
  pre-existing and not fatal.
- `flutter test` must pass. Report real failures; do not skip or delete tests to
  reach green.
- `lib/protocol/*.g.dart` is generated from the firmware catalog snapshots in
  `protocol/`. Regenerate with the command above and commit the output. CI fails
  on a diff, and hand edits are lost.
- Release builds pin Flutter 3.44.6 in `.github/workflows/release.yml`. Do not
  bump that pin casually.

## Code layout

| Path | Contents |
|---|---|
| `lib/screens/` | One file per screen |
| `lib/widgets/hpi/` | Canvas-painted waveforms and UI components |
| `lib/services/` | USB serial, Wi-Fi, BLE, recording, firmware update |
| `lib/protocol/` | Packet parsing and generated protocol surfaces |
| `lib/controllers/`, `lib/models/` | State and data types |
| `protocol/` | Firmware catalog snapshots (generator input) |
| `tool/` | Build and codegen scripts |

Read `docs/DEVELOPER_GUIDE.md` before touching the data pipeline, recording, or
firmware update. Read `docs/DESIGN_SYSTEM.md` before changing styling.

`graphify-out/` may hold local graphify knowledge-graph output (gitignored); rebuild with
`/graphify .`. This repo is also part of a cross-repo graph at
`~/Projects/hpi6/graphify-out/` that spans `healthypi_studio` and `healthypi_fw`.
After changing either repo, rebuild the parent graph (see `~/Projects/hpi6/AGENTS.md`).

## Coding preferences

- Match surrounding style. No new abstraction, wrapper, or config unless the
  task needs it. No new dependency for something small.
- Charting is hand-rolled with `CustomPainter`. Do not add a chart package.
- Never render a value the device did not report. Empty states beat invented data.
- Keep the raw recording format on disk unchanged. Display-only transforms stay
  in the UI layer.
- Add tests in `test/`, one file per unit, mirroring the `lib/` name.

## Flutter engineering standards

- **Architecture:** layer-first, as laid out above. Do not restructure into
  feature-first or Clean Architecture without an explicit request.
- **State management:** `provider` with `ChangeNotifier` (`StudioSession`,
  `StudioSettings`, `StudioNavController`, `LiveDataPump`). Do not add BLoC,
  Riverpod, GetX, or a second state approach.
- **Null safety:** no `!` unless nullability is provably impossible from earlier
  checks. No unsafe casts; parse at the boundary, then use typed values.
- **Const:** use `const` constructors and sub-widgets wherever possible.
- **Lists:** dynamic or long lists use `ListView.builder` / `SliverList`, never a
  `Column` of children.
- **Widget size:** keep `build` methods readable. Split past roughly 50 lines into
  private widget classes in the same file, or into `lib/widgets/hpi/` if reused.
- **Async:** handle loading and error states explicitly. Do not leave unawaited
  futures or swallow exceptions. No `print` in production paths; use the existing
  logging/debug facilities.
- **Desktop only:** no mobile layout branches, no `Cupertino` widgets, no new
  platform folders.

## Agents

Custom OpenCode agents live in `.opencode/agents/`:

| Agent | Purpose |
|---|---|
| `flutter-planner` | Read-only. Plans widget trees, state transitions, tasks. |
| `flutter-coder` | Implements tasks in `lib/`, `test/`, `pubspec.yaml`. |
| `flutter-reviewer` | Runs `flutter analyze` / `flutter test`, reports findings. |

## Workflow (latest plan)

This section is mandatory for future work.

- `origin` is the personal fork. `upstream` is Protocentral and read-only.
- Sync local `main` with `git fetch upstream && git rebase upstream/main main`.
- Never merge `main` into feature branches; rebase instead.
- Keep local changes on `feature/<slug>` branches.
- Track feature differences in `docs/UPSTREAM_FEATURE_MATRIX.md`.
- Record upstream commit hashes in the matrix after each sync.
- Keep a local delta list for commits that must survive syncs.
- Update `docs/PROTOCOL_REFERENCE.md` before changing wire behavior.
- Regenerate `lib/protocol/*.g.dart` with `dart run tool/gen_protocol.dart`; do not hand-edit generated files.
- Run `flutter analyze --no-fatal-infos` and `flutter test` before merging.
- Internal user-guide docs under `docs/` may be gitignored and are not shipped.
- Graphify:
  - Rebuild the parent graph after code changes:
    `cd ~/Projects/hpi6 && graphify update .` or the merged command from
    `docs/CROSS_REPO_WORKFLOW.md`.
  - Do not treat dirty graph files as a reason to skip graphify.
- GitHub:
  - Do not push to upstream.
  - Push finished features to `origin/main` only after checks pass.
  - Keep commits clean, modular, and ready for a future upstream PR.

## Feature completion workflow

After finishing any feature implementation:
1. Run `flutter analyze --no-fatal-infos` and `flutter test`.
2. Commit changes on the feature branch.
3. Rebuild Graphify (`graphify update .` in repo, then merge parent graph).
4. Update relevant docs (e.g. `docs/UPSTREAM_FEATURE_MATRIX.md`).
5. Update all docs under `docs/` (including internal-use docs) for new/changed features.
6. Push to `origin` only after checks pass.

## Session modes

- **caveman** (terse chat replies) and **ponytail full** (smallest complete change)
  are auto-activated by global OpenCode plugins. No per-directory action needed.
- If a session starts without them, say so and load the `caveman` / `ponytail`
  skill instead of silently ignoring the preference.
- caveman styles chat only. Code, comments, commits, and docs stay normal prose.

