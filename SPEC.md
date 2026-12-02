# SPEC: Rename the application identifier to `it.gov.crea.airtree`

## Context

### Problem statement

The Airtree Flutter app is published under the personal-domain identifier `it.alivernini.airtree`. The operator (CREA — Council for Agricultural Research and Economics) must publish the app under its own institutional domain. This effort renames the application identifier to **`it.gov.crea.airtree`** across every platform that carries an identifier, and brings the runtime request identity (the OpenStreetMap tile User-Agent) into line with it.

### Clarification — confirmed with the user (answers are binding on this spec)

| Question | Confirmed answer |
|---|---|
| Platform scope | **All platforms**: Android `namespace` + `applicationId` + Kotlin package/directory, iOS + macOS `PRODUCT_BUNDLE_IDENTIFIER`, and the OpenStreetMap User-Agent plus its test. **Linux stays as-is.** |
| "From" identifier | The repo actually uses `it.alivernini.airtree`, not the `eu.alivernini.airtree` named in the request. **Replace every occurrence of `it.alivernini.airtree` with `it.gov.crea.airtree`.** |
| CHANGELOG | **Add a new entry; keep the existing history untouched.** |

### Verified facts (all re-verified live during investigation)

- `eu.alivernini.airtree` and `eu.alivernini` have **ZERO** occurrences anywhere in the tree (grep exit 1). The real current id is `it.alivernini.airtree`.
- `it.gov.crea.airtree` has **ZERO** occurrences anywhere today — it is a new value, not a restoration.
- Exact current identifier sites (the complete set — nothing else carries the id):

| File | Line(s) | Current value |
|---|---|---|
| `android/app/build.gradle` | 35 | `namespace = "it.alivernini.airtree"` |
| `android/app/build.gradle` | 49 | `applicationId "it.alivernini.airtree"` (first `defaultConfig` block) |
| `android/app/build.gradle` | 59 | `applicationId "it.alivernini.airtree"` (second `defaultConfig` block) |
| `android/app/src/main/kotlin/it/alivernini/airtree_app/MainActivity.kt` | 1 | `package it.alivernini.airtree` |
| `ios/Runner.xcodeproj/project.pbxproj` | 369, 386, 404, 420, 547, 569 | `PRODUCT_BUNDLE_IDENTIFIER = it.alivernini.airtree;` |
| `macos/Runner/Configs/AppInfo.xcconfig` | 11 | `PRODUCT_BUNDLE_IDENTIFIER = com.example.app3` |
| `macos/Runner.xcodeproj/project.pbxproj` | 387, 401, 415 | `PRODUCT_BUNDLE_IDENTIFIER = com.example.app3.RunnerTests;` |
| `lib/map/osm_tiles.dart` | 20 | `'Airtree/1.0.7 (it.alivernini.airtree; '` |
| `test/map/osm_tiles_test.dart` | 11 | `expect(osmUserAgent, contains('it.alivernini.airtree'));` |

- The macOS **app** identifier was never `it.alivernini.airtree` — it is still the Flutter template `com.example.app3`. The macOS rename is therefore a real behaviour change, not a no-op.
- iOS `RunnerTests` (lines 386/404/420) currently shares the **app's** bundle id — a pre-existing defect. The Flutter template convention is `<app-id>.RunnerTests`; macOS already uses it. T1 restores that convention.
- `android/app/build.gradle` contains **two** `defaultConfig { }` blocks (47–56 and 57–67), each with its own `applicationId`. Groovy re-opens the same `DefaultConfig`, so the **second** block's value wins. Editing only line 49 leaves the old id in force and the build still succeeds — the silent-failure trap. **Both** must change.
- `namespace` (not `applicationId`) determines the generated `R`/`BuildConfig` package. Verified in the HEAD APK: `classes13.dex` carries `Lit/alivernini/airtree/R;`. The Kotlin `package` must equal the namespace.
- `MainActivity.kt` lives at `kotlin/it/alivernini/airtree_app/` while declaring `package it.alivernini.airtree` — path and package already disagree (Kotlin does not enforce the match). T1 makes the directory mirror the new package.
- `MainActivity` is **dead code** in this app: `android/app/src/main/AndroidManifest.xml:7` declares the launcher as the fully-qualified `io.flutter.embedding.android.FlutterActivity`, never `.MainActivity`. It still compiles into the APK (`Lit/alivernini/airtree/MainActivity;` in `classes15.dex`) and must keep compiling after the rename.
- `AndroidManifest.xml` has **no** `package=` attribute — correct for AGP 9.1.0. Adding one is forbidden (AGP ≥8 errors with *"Setting the namespace via the package attribute in the source AndroidManifest.xml is no longer supported"*).
- `android/build.gradle` is a load-bearing AGP 9 compatibility shim (back-fills `namespace`, floors `compileSdk` at 34, aligns Java/Kotlin 17). It must not be touched.
- Toolchain: **Flutter 3.47.9 stable** / **Dart 3.13.7** / AGP 9.1.0 / Kotlin 2.4.0 / Gradle 9.3.1 / JDK 17.0.21.1 / Android SDK `/home/alessandro/android-sdk` (`aapt2` at `build-tools/35.0.0/aapt2`). `flutter` and `dart` **are** already on the default PATH on this host (`/home/alessandro/aa/pack/flutter/bin/`) — the `export PATH=…` line in README/AGENTS.md is harmless but unnecessary; run it anyway so the commands work on other machines.
- Baseline gates at HEAD `a78db66`: `flutter test` → **41/41 pass, exit 0**; `flutter build bundle` → **exit 0**; `flutter build apk --debug` → **exit 0** (Gradle `assembleDebug` 35.0 s, APK `build/app/outputs/flutter-apk/app-debug.apk`); `flutter analyze` → **exit 1** with **151 issues = 0 errors / 51 warnings / 100 infos** (pre-existing; exit 1 is unavoidable on untouched HEAD). The APK bakes in `package: name='it.alivernini.airtree' versionCode='14' versionName='1.0.8'`.
- `flutter build bundle` **does not invoke Gradle** (Flutter SDK `build_bundle.dart` imports no Gradle task) — it cannot detect a namespace/package mismatch. Any slice touching `android/` must escalate the smoke gate to `flutter build apk --debug`.
- Every Flutter command rewrites the tracked `pubspec.lock` (5-dep drift: `intl 0.20.2→0.20.3`, `matcher 0.12.19→0.12.20`, `meta 1.18.0→1.19.0`, `test_api 0.7.11→0.7.12`, `vector_math 2.2.0→2.4.4`); `flutter analyze` also rewrites the tracked `analysis_options.yaml`. **Restore both with `git checkout -- pubspec.lock analysis_options.yaml` before staging.**
- `lib/env.g.dart` and `lib/gen/fonts.gen.dart` are generated and git-ignored; both are present on disk, so `dart run build_runner build --delete-conflicting-outputs` is not required (run it only if they are missing).
- `.env` and `android/key.properties` are symlinks into `/home/alessandro/aa/git/ring/modeling/airtree/secret/app/` and are git-ignored. Never print, stage, or commit them.
- Working tree is dirty with **one pre-existing untracked file: `lib/pryvacy.md`** (144 lines, a typo-named copy of the privacy text). It must never be staged.
- No tracked secret exists: `git ls-files -i -c --exclude-standard` → 0; the only tracked binary is the intentional vendored MDI font `assets/fonts/materialdesignicons-webfont.ttf`.
- `lat.md` graph is **NOT initialized** (`test -d lat.md` → absent). The lat.md documentation obligation is skipped; do not create it.

### OSM User-Agent policy grounding (fetched from the live policy)

`https://operations.osmfoundation.org/policies/tiles/` §3.4 requires a *"distinct, stable User-Agent naming your app and optionally a contact URL or email"* and forbids rotating the product name or contact details; §3.1 makes the contact **optional**. There is **no** policy requirement to carry a bundle id, and no registration step. The bundle id in the User-Agent is the app's own uniqueness token, so the consistency rule is ours, not the policy's: **if the shipped identifier changes, the User-Agent must change with it, in the same change, or the app would advertise an identifier it does not use.** The contact URL `https://github.com/aalivernini/airtree_app` is the real upstream remote (`git remote -v` → `git@github.com:aalivernini/airtree_app.git`) and stays; no CREA-owned repository URL exists anywhere in the repo, and none may be invented. The version component must track the app version (policy §3.4 explicitly welcomes version bumps: *"It's fine (and helpful) to update the version number in your User-Agent as you publish new builds"*).

### Non-goals (explicitly out of scope — do NOT change these)

| File / value | Why it stays |
|---|---|
| `pubspec.yaml` `name: Airtree` | Dart package name and `package:Airtree/…` import prefix (17 imports) are independent of every platform identifier. Renaming it breaks 17 imports for no benefit. |
| `lib/export_import_database.dart:22` `'airtree_app.sqlite'` | Exported-file display name, not an identifier. |
| `ios/Runner/Info.plist`, `macos/Runner/Info.plist` | Contain `$(PRODUCT_BUNDLE_IDENTIFIER)` — a build-time expansion, not a literal. |
| `ios/Flutter/AppFrameworkInfo.plist` | `io.flutter.flutter.app` is the Flutter **framework** bundle id. |
| `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme` | Contains only target UUIDs (`BlueprintIdentifier`) and `BuildableName`; no bundle id. |
| `android/app/src/main/AndroidManifest.xml`, `src/debug/…`, `src/profile/…` | No `package=`, no `applicationIdSuffix`. |
| `android/build.gradle`, `android/settings.gradle` | Load-bearing AGP 9 shim / plugin versions. |
| `macos/Runner/Configs/AppInfo.xcconfig:8` `PRODUCT_NAME = app3` | Renaming it cascades into `TEST_HOST` and the macOS scheme (`pbxproj:390,404,418`, `Runner.xcscheme:18,34`). Out of scope. |
| `macos/Runner/Configs/AppInfo.xcconfig:14` `PRODUCT_COPYRIGHT` | Cosmetic copyright text, not an identifier. |
| `linux/**` (`com.example.app3`, `app3`), `windows/**` (`com.example`, `app3`), `web/**` (`app3`) | Linux is excluded by the confirmed scope; Windows has no bundle-id concept and Web has none either. |
| `CHANGELOG.md` v1.0.7 entry (line 29) | Released history — kept verbatim per the confirmed changelog answer. |
| The 151 pre-existing `flutter analyze` issues | Pre-existing debt on HEAD; fixing them is an unrelated change. |

## Architecture

### Capability map (business capability → files that implement it)

| Capability | Files | Note |
|---|---|---|
| **Application identity** (the platform identifiers of the shipped app) | `android/app/build.gradle`, `android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt`, `ios/Runner.xcodeproj/project.pbxproj`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner.xcodeproj/project.pbxproj` | The `android/`, `ios/`, `macos/` trees are platform build configuration; the identifier is the app's on-device/store identity. T1 owns this capability. |
| **Map background** (tile contract + request identity) | `lib/map/osm_tiles.dart` (`osmTileTemplate`, `kOsmMaxNativeZoom`, `osmUserAgent`), consumed at `lib/widget.dart:1043-1045` via `NetworkTileProvider(headers: {'User-Agent': osmUserAgent})`; siblings `raster_imagery.dart`, `imagery_provider.dart`, `attribution.dart` | The OSM request identity lives in this capability module. T2 owns the User-Agent half of it. |
| **Application identity — verification** | `test/app_identity_test.dart` (new, T1) | Guards the platform identifier files against a partial rename. |
| **Map background — contract tests** | `test/map/osm_tiles_test.dart` (T2), siblings `raster_imagery_test.dart`, `imagery_provider_test.dart`, `attribution_test.dart` | Pure-string assertions; no network. |

No new technical-layer bucket (`utils/`, `helpers/`, `models/`, …) is introduced. `lib/` gains nothing: the Dart package name is untouched, so no `package:` import changes.

### Data flow of the identifier

```
pubspec name: Airtree  ──(independent)──►  Dart imports package:Airtree/…   [UNCHANGED]
                                                        │
platform build configs (the single source of the app id):│
  android/app/build.gradle  namespace ──► R/BuildConfig package
                          applicationId ──► APK package attr / Play identity
  MainActivity.kt package ──must equal─ namespace
  ios pbxproj PRODUCT_BUNDLE_IDENTIFIER ──► ios Info.plist $(PRODUCT_BUNDLE_IDENTIFIER)
  macos AppInfo.xcconfig PRODUCT_BUNDLE_IDENTIFIER ──► macos Info.plist $(PRODUCT_BUNDLE_IDENTIFIER)
                                                        │
lib/map/osm_tiles.dart  osmUserAgent ──► HTTP User-Agent on every OSM tile request
```

### Dependency graph of the work

```
T0 (SPEC.md)
  └─► T1  platform identifiers  ──►  T2  OSM request identity + CHANGELOG
                    (T1 establishes the identifier value T2 embeds)
T3 (.gitignore contract)  ── independent of T1/T2, disjoint file
```

## Code Structure

Every file this plan touches or creates, with its effective-line budget (§11 canonical counter). No file in this plan is authored by the planner; these are the targets for the build agent.

| Target file | Responsibility | Effective lines before → after | Status |
|---|---|---|---|
| `SPEC.md` | The executive execution spec (T0) | 24 → ~300 | exempt (markdown) |
| `android/app/build.gradle` | Gradle namespace + applicationId | **68 → 68** | OK |
| `android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt` (moved from `it/alivernini/airtree_app/`) | Android activity host, package must equal the namespace | **3 → 3** | OK |
| `ios/Runner.xcodeproj/project.pbxproj` | Xcode build settings incl. `PRODUCT_BUNDLE_IDENTIFIER` | **567 → 567** | ⚠ over 550 — generated project file, see exemption below |
| `macos/Runner/Configs/AppInfo.xcconfig` | macOS product identity (single value, shared by Debug/Release/Profile) | **3 → 3** | OK |
| `macos/Runner.xcodeproj/project.pbxproj` | Xcode build settings incl. `PRODUCT_BUNDLE_IDENTIFIER` | **646 → 646** | ⚠ over 550 — generated project file, see exemption below |
| `lib/map/osm_tiles.dart` | OSM tile contract + request identity | **5 → 5** | OK |
| `test/map/osm_tiles_test.dart` | Contract test for the OSM tile module | **28 → ~40** | OK |
| `test/app_identity_test.dart` (new) | Regression test that the platform identifiers are the new id and the legacy id is gone | — → **~55** | OK |
| `CHANGELOG.md` | Release notes | 24 → ~33 | exempt (markdown) |
| `.gitignore` | Ignore contract | **42 → 63** | OK |

### Split-seam exemption for the two Xcode project files

`ios/Runner.xcodeproj/project.pbxproj` (567 effective) and `macos/Runner.xcodeproj/project.pbxproj` (646 effective) exceed the 550 split threshold. **No seam exists and none will be cut:** these are machine-generated Xcode project files whose structure is owned by the `PBXProject` object model — a hand-authored split would produce an unopenable project. They are declared **generated-project-file artifacts**, in the same class as the §11-exempt data artifacts (`*.json`, `*.yaml`, `*.toml`), and are therefore exempt from the 500/550 thresholds. The T1 edits are **value-for-value replacements on existing lines** — the effective-line counts are unchanged before and after (567 and 646), so the change adds zero lines to either file. The slice report must still print both counts verbatim in the `=== EFFECTIVE LINES ===` block so the exemption is auditable.

## Implementation Tasks

Ordered by dependency. **T0 is always present and always first.** T1..T3 are build slices.

### Slice count

**3 build slices (T1, T2, T3) + 1 doc slice (T0).** Each build slice costs a worktree, a merge and a worker round trip, so the count is deliberately minimal:

- **T1** cannot be split further — `namespace`, `applicationId` (×2) and the Kotlin `package`/directory must move together or the Gradle layer breaks; the iOS and macOS identifier files belong to the same capability and the same atomic rename.
- **T2** is separate because it is a different capability (the map-background request identity) with a different verification gate (Dart unit test + the User-Agent policy contract) and a different owner file set. Folding it into T1 would mix two capabilities in one commit and would hide the "identifier must be consistent with the request identity" rule.
- **T3** is separate because it is an orthogonal repository-hygiene obligation on a file disjoint from the rename, and mixing it into a rename commit would make the rename's diff unreviewable.
- Two trivial slices would cost more than they deliver; T1 is substantial, T2 is small but independently verifiable, T3 is a single-file contract fix.

---

### T0: Write SPEC.md to disk (MANDATORY first task)

- **Files**: `<project_root>/SPEC.md`
- **Classification**: INDEPENDENT (doc-only)
- **Parallel-OK**: T1, T2, T3
- **Slice count**: 3 build slices + this doc slice — see the slice-count rationale above.
- **Business logic**: Capture this executive execution spec as a tracked, versioned artifact so the build agent executes a written contract instead of an intent.
- **Code**: the full content of this SPEC.md. The planner pastes the spec body verbatim into the T0 brief; the builder writes it to `<project_root>/SPEC.md` unchanged. It replaces the previous planning artifact (the imagery effort's SPEC.md, whose content is preserved in git history at commit `48f04ae`).
- **Test**: none (doc slice — exempt from the code+test+integration rule).
- **Integration**: none.
- **README**: none (SPEC.md is not a README section).
- **.gitignore**: none (SPEC.md is tracked, not ignored).
- **Decisions**:
  - *General*: SPEC.md is the current-effort plan; the prior effort's spec lives in git history, not in the working tree.
  - *SPEC.md*: structured as Context (verified facts + confirmed answers) → Architecture (capability map) → Code Structure (per-file effective-line budget) → Implementation Tasks → Graph Context → Edge Cases → References, so the builder gets exact values instead of a narrative.
- **Acceptance**:
  - `SPEC.md` exists at `<project_root>/SPEC.md`, is well-formed markdown, and is committed.
  - `git show --stat HEAD` lists `SPEC.md` as modified/added; `git status --porcelain=v1` shows only the pre-existing `?? lib/pryvacy.md` afterwards.
  - `git checkout -- pubspec.lock analysis_options.yaml` before staging (no Flutter command is needed for this slice, but verify the lockfile is unmodified).
  - §7 report pasted with all six sections; `=== EFFECTIVE LINES ===` block present.
- **Commit**:

```
docs: add SPEC.md execution spec for the application identifier rename

Summary: The app must ship under the it.gov.crea.airtree identifier instead of the
personal it.alivernini.airtree one, so this commit records the exact, verified set of
identifier sites, the platform-by-platform mechanics and the verification gates that a
build agent must satisfy.

Decisions:
- The rename target is it.gov.crea.airtree; the request named eu.alivernini.airtree,
  which occurs nowhere in the repository, while the real current id is
  it.alivernini.airtree.
- The platform identifiers, the Kotlin package and the OpenStreetMap request identity
  move together, because the User-Agent must never advertise an identifier the shipped
  binary does not use.
- The macOS identifier is still the Flutter template com.example.app3, so macOS is a
  real rename rather than a no-op.

Files:
- SPEC.md: replaced with the execution spec for the identifier rename.
```

---

### T1: Rename the platform application identifiers to `it.gov.crea.airtree`

- **Files**:
  - `android/app/build.gradle` (modified)
  - `android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt` (**moved** from `android/app/src/main/kotlin/it/alivernini/airtree_app/MainActivity.kt`)
  - `ios/Runner.xcodeproj/project.pbxproj` (modified)
  - `macos/Runner/Configs/AppInfo.xcconfig` (modified)
  - `macos/Runner.xcodeproj/project.pbxproj` (modified)
  - `test/app_identity_test.dart` (**added**)
- **Classification**: INDEPENDENT (first build slice; no upstream dependency)
- **Parallel-OK**: T2 (disjoint file set), T3 (disjoint file set)
- **Slice count**: 3 build slices — see the slice-count rationale above.
- **Business logic**: The shipped app carries one institution-owned identifier, `it.gov.crea.airtree`, on every platform that has an identifier (Android namespace + application id, Android activity package, iOS bundle id, macOS bundle id), and no legacy identifier survives in any platform configuration file.
- **Code**:
  1. **`android/app/build.gradle`** — three value replacements, nothing else:
     - line 35: `namespace = "it.alivernini.airtree"` → `namespace = "it.gov.crea.airtree"`
     - line 49: `applicationId "it.alivernini.airtree"` → `applicationId "it.gov.crea.airtree"` (first `defaultConfig`)
     - line 59: `applicationId "it.alivernini.airtree"` → `applicationId "it.gov.crea.airtree"` (second `defaultConfig`)
     - **Do not collapse the duplicate `defaultConfig` blocks** — that is a refactor and out of scope. Edit both `applicationId` lines, because the second block's value wins.
     - Expected effective lines after: **68** (unchanged).
  2. **Move the Kotlin activity** with `git mv` so the diff records a rename:
     `git mv android/app/src/main/kotlin/it/alivernini/airtree_app/MainActivity.kt android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt`
     Then in the moved file change line 1 from `package it.alivernini.airtree` to `package it.gov.crea.airtree` — the package must equal the Gradle namespace. Preserve the existing import line and the class declaration verbatim; add one KDoc line directly above the class (comments are excluded from the effective-line count):
     ```kotlin
     /** Hosts the Flutter activity for the Android application. */
     ```
     Expected effective lines after: **3** (unchanged; the KDoc is a comment).
     The emptied `android/app/src/main/kotlin/it/alivernini/` tree must be gone after the move.
  3. **`ios/Runner.xcodeproj/project.pbxproj`** — six value replacements on existing lines, no line added or removed:
     - line 369 (Runner / Profile) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree;`
     - line 547 (Runner / Debug) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree;`
     - line 569 (Runner / Release) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree;`
     - line 386 (RunnerTests / Debug) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;`
     - line 404 (RunnerTests / Release) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;`
     - line 420 (RunnerTests / Profile) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;`
     - Rationale to record in the commit body: the three RunnerTests configurations previously carried the **app's** bundle id, which is an App Store Connect identifier collision; the Flutter template convention is `<app-id>.RunnerTests` and macOS already follows it.
     - Expected effective lines after: **567** (unchanged).
  4. **`macos/Runner/Configs/AppInfo.xcconfig`** — one value replacement:
     - line 11: `PRODUCT_BUNDLE_IDENTIFIER = com.example.app3` → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree`
     - This single value drives all three macOS Runner configurations (Debug/Release/Profile inherit it through `baseConfigurationReference = 33E5194F232828860026EE4D /* AppInfo.xcconfig */` at `macos/Runner.xcodeproj/project.pbxproj:470, 596, 616`).
     - Leave line 8 (`PRODUCT_NAME = app3`) and line 14 (`PRODUCT_COPYRIGHT`) untouched — explicit non-goals.
     - Expected effective lines after: **3** (unchanged).
  5. **`macos/Runner.xcodeproj/project.pbxproj`** — three value replacements on existing lines:
     - lines 387, 401, 415 (macOS RunnerTests / Debug, Release, Profile) → `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;`
     - Expected effective lines after: **646** (unchanged).
  6. **`test/app_identity_test.dart` (new)** — the regression test that makes the rename verifiable in the unit runner. Write it **before** the configuration edits so it fails first (red), then make the edits and turn it green. Module docstring plus a docstring on every helper and test group. Requirements:
     - Resolve the package root as `Directory.current` (the `flutter test` working directory is the package root); if `pubspec.yaml` is not found there, fail with an explicit message rather than skipping.
     - Read the five configuration files as text: `android/app/build.gradle`, `android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt`, `ios/Runner.xcodeproj/project.pbxproj`, `macos/Runner/Configs/AppInfo.xcconfig`, `macos/Runner.xcodeproj/project.pbxproj`. Use `dart:io` only.
     - Assertions:
       1. `android/app/build.gradle` contains `namespace = "it.gov.crea.airtree"` exactly once and contains **no** `it.alivernini.airtree`.
       2. `android/app/build.gradle` contains **exactly two** `applicationId "it.gov.crea.airtree"` occurrences (one per `defaultConfig` block) and **no** `applicationId "it.alivernini.airtree"`.
       3. The Kotlin file exists at the new path, contains `package it.gov.crea.airtree`, and contains no `it.alivernini.airtree`.
       4. `ios/Runner.xcodeproj/project.pbxproj` contains exactly three `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree;` and exactly three `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;`, and no `it.alivernini.airtree`.
       5. `macos/Runner/Configs/AppInfo.xcconfig` contains `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree` and no `com.example.app3`.
       6. `macos/Runner.xcodeproj/project.pbxproj` contains exactly three `PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;` and no `com.example.app3`.
       7. A repo-wide sweep restricted to the platform configuration directories (`android/app/src`, `android/app/build.gradle`, `ios/`, `macos/`) finds **zero** occurrences of `it.alivernini.airtree`.
     - Expected effective lines: **~55**.
- **Test**: `test/app_identity_test.dart` as specified above. It must be written before the configuration edits and observed failing (`it.gov.crea.airtree` absent) before it is made to pass.
- **Integration**: none in `lib/` — the Dart package name `Airtree` and the `package:Airtree/…` imports are independent of the platform identifiers, so `lib/main.dart` and every `package:` import stay untouched. The platform configuration files **are** the integration surface for this capability; the rename reaches the running app through the APK's baked-in package attribute, which the smoke gate asserts.
- **README**: none — setup, run and test execution are unchanged; the README carries no application-identifier section to update.
- **.gitignore**: none in this slice (T3 owns the ignore contract; this slice introduces no new binary, secret or artifact).
- **Decisions**:
  - *General*: `namespace` and `applicationId` both become `it.gov.crea.airtree`; the Kotlin package equals the namespace; the Kotlin directory mirrors the package path.
  - *General*: the two duplicated `defaultConfig` blocks are left structurally intact (out of scope) but **both** `applicationId` values are updated — editing one would silently ship the old id.
  - *General*: iOS/macOS test bundles get the `.RunnerTests` suffix, matching the Flutter template and the existing macOS convention.
  - *android/app/build.gradle*: only the three identifier values change; no line added, removed or reordered.
  - *MainActivity.kt*: `git mv` for rename detection; a single KDoc comment is added above the class because the documentation rule requires a docstring on every class, including ones this slice touches.
  - *ios/Runner.xcodeproj/project.pbxproj*: six in-place value replacements; no structural edit, so the generated project stays valid.
  - *macos/Runner/Configs/AppInfo.xcconfig*: one value replacement; `PRODUCT_NAME` and `PRODUCT_COPYRIGHT` are deliberately left alone.
  - *test/app_identity_test.dart*: the legacy id must be absent from every platform configuration file — that is the assertion that catches a partial rename, which the build alone would not.
- **Acceptance**:
  - All §0 checks green: typecheck, lint, tests, smoke — with the analyze comparison stated as a **delta** against the HEAD baseline (`0 errors / 51 warnings / 100 infos`, exit 1 pre-existing). Requirement: **0 errors, ≤ 51 warnings, ≤ 100 infos, and zero new issues in any touched file**. Do **not** fix the 151 pre-existing issues — that is an unrelated change.
  - `flutter test` → exit 0, **42+ tests pass** (41 baseline + the new file's tests).
  - `flutter build bundle` → exit 0 (canonical smoke).
  - **Android proof (required — `flutter build bundle` does not exercise Gradle)**: `flutter build apk --debug` → exit 0, and then:
    - `$ANDROID_HOME/build-tools/35.0.0/aapt2 dump badging build/app/outputs/flutter-apk/app-debug.apk | grep '^package:'` must show `name='it.gov.crea.airtree'`.
    - Extract the dex and prove the R class moved: `unzip -o build/app/outputs/flutter-apk/app-debug.apk 'classes*.dex' -d /tmp/opencode/apk` then `grep -a -o 'Lit/alivernini/airtree/[A-Za-z0-9_$]*' /tmp/opencode/apk/classes*.dex` must produce **no output**, while `grep -a -o 'Lit/gov/crea/airtree/R;' /tmp/opencode/apk/classes*.dex` must produce **at least one** match.
    - The build must be free of the AGP error *"Namespace not specified…"* and of any Kotlin `Unresolved reference: R`.
  - `flutter analyze` on the touched Dart file (`flutter analyze test/app_identity_test.dart`) → no issues.
  - §7 report pasted verbatim with all six sections — `=== TYPECHECK ===`, `=== LINT ===`, `=== TESTS ===`, `=== SMOKE ===` (with the last 15 lines of the smoke output, or the `TOOLCHAIN ABSENT` line), `=== GIT STATUS ===`, `=== DIFF STAT ===` — plus the `=== EFFECTIVE LINES ===` block.
  - §10 checklist satisfied: every name imported (no wildcards, no unused imports); no concurrency primitive involved; no conditional branch with mismatched output types; no deprecated API; no escape hatch (`as any`, `// @ts-ignore`, `into_any()`, empty fragment); every added/changed function, method, class and module carries a docstring/doc comment, with **no** SPEC slice or task ID referenced inside any docstring.
  - Test identity: a new test is added in this slice — `test/app_identity_test.dart` — which satisfies the graph test-identity criterion (`MATCH (f:Function) WHERE f.is_test = true AND f.file_path = 'test/app_identity_test.dart' RETURN f.file_path AS file, f.name AS name` returns rows once the file is indexed; the graph has no `TESTS` edge, test identity is the `is_test` property).
  - The `=== EFFECTIVE LINES ===` block contains one line per touched source file, verbatim from the canonical counter:
    ```
    EFFECTIVE-LINES: android/app/build.gradle = 68 (limit 500, split threshold 550)
    EFFECTIVE-LINES: android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt = 3 (limit 500, split threshold 550)
    EFFECTIVE-LINES: ios/Runner.xcodeproj/project.pbxproj = 567 (limit 500, split threshold 550)
    EFFECTIVE-LINES: macos/Runner/Configs/AppInfo.xcconfig = 3 (limit 500, split threshold 550)
    EFFECTIVE-LINES: macos/Runner.xcodeproj/project.pbxproj = 646 (limit 500, split threshold 550)
    EFFECTIVE-LINES: test/app_identity_test.dart = <n> (limit 500, split threshold 550)
    ```
    The two Xcode project files are above 550 and are declared **generated-project-file exempt** (no seam exists; a split would break the Xcode project). Their counts are identical before and after because every edit is a value-for-value replacement on an existing line. The report must state this exemption and both counts explicitly.
  - `git status --porcelain=v1` before staging shows **no** staged secret, binary or artifact, and `lib/pryvacy.md` remains untracked and unstaged. Stage files explicitly by path — never `git add -A`.
  - `git checkout -- pubspec.lock analysis_options.yaml` executed after the last Flutter command and **before** staging; `git diff --stat` on those two paths is empty.
  - Xcode is **not installed on this Linux host** — report `TOOLCHAIN ABSENT: xcodebuild not on PATH; fallback: grep + brace-balance assertions on the two pbxproj files exit 0`. The iOS/macOS identifier edits are therefore verified structurally, not by an Xcode build.
  - `lat.md` not initialized — report that and skip the lat.md obligation.
- **Commit**:

```
feat: publish the app under the it.gov.crea.airtree identifier

Summary: The application identifier changes from the personal it.alivernini.airtree to
the institutional it.gov.crea.airtree, on Android, iOS and macOS, so the app is listed
and installed under the CREA domain and no platform is left carrying a stale or
placeholder identity.

Decisions:
- The Gradle namespace, both applicationId values and the Kotlin package all become
  it.gov.crea.airtree; the Kotlin source directory is moved to it/gov/crea/airtree so
  it mirrors the package, and the namespace must equal the package for the generated R
  class to resolve.
- Both duplicated defaultConfig blocks are updated: in Groovy the second block wins, so
  editing only one would keep shipping the old identifier while the build still passed.
- The iOS and macOS test bundles receive the .RunnerTests suffix, because the iOS test
  configurations previously carried the app's own bundle identifier.
- The macOS identifier changes from the Flutter template com.example.app3, so macOS is
  a real rename rather than a no-op; PRODUCT_NAME and PRODUCT_COPYRIGHT stay untouched.
- The Dart package name Airtree and the platform identifier are independent, so no
  package: import changes.

Files:
- android/app/build.gradle: namespace and both applicationId values renamed.
- android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt: moved from
  it/alivernini/airtree_app and its package declaration renamed.
- ios/Runner.xcodeproj/project.pbxproj: six PRODUCT_BUNDLE_IDENTIFIER values renamed,
  three for the app target and three for the test target.
- macos/Runner/Configs/AppInfo.xcconfig: PRODUCT_BUNDLE_IDENTIFIER renamed.
- macos/Runner.xcodeproj/project.pbxproj: three RunnerTests bundle identifiers renamed.
- test/app_identity_test.dart: new regression test that the platform identifiers are
  the new identifier and that the legacy identifier is gone.
```

---

### T2: Carry the new identifier in the OpenStreetMap request identity

- **Files**:
  - `lib/map/osm_tiles.dart` (modified)
  - `test/map/osm_tiles_test.dart` (modified)
  - `CHANGELOG.md` (modified)
- **Classification**: CONTENDED — depends on T1's identifier value landing first (the request identity must match the shipped identifier); file set is disjoint from T1 and T3.
- **Parallel-OK**: T1, T3 (disjoint file sets)
- **Slice count**: 3 build slices — see the slice-count rationale above.
- **Business logic**: Every OpenStreetMap tile request identifies the app as `Airtree/1.0.8 (it.gov.crea.airtree; https://github.com/aalivernini/airtree_app)` — the current identifier, the current application version and a reachable contact — so the tile service can recognise the traffic, and the released history records the rename.
- **Code**:
  1. **`lib/map/osm_tiles.dart`** — the `osmUserAgent` constant (lines 19–21) becomes:
     ```dart
     const String osmUserAgent =
         'Airtree/1.0.8 (it.gov.crea.airtree; '
         'https://github.com/aalivernini/airtree_app)';
     ```
     - The identifier becomes the shipped one, and the version component is brought from the stale `1.0.7` to `1.0.8`, matching `pubspec.yaml` `version: 1.0.8+14` (commit `48f04ae` bumped the pubspec and the changelog but not this constant).
     - The contact URL stays: it is the real upstream remote (`git remote -v` → `git@github.com:aalivernini/airtree_app.git`) and no CREA-owned repository URL exists anywhere in the repo — **none may be invented**.
     - Extend the constant's existing doc comment with one sentence stating that the identifier component must match the platform application identifier and that the version component must match the `version:` field of `pubspec.yaml`; keep it factual, with no reference to this plan.
     - Expected effective lines after: **5** (unchanged; the comment is a comment).
  2. **`test/map/osm_tiles_test.dart`** — write the expectations **before** the constant change, observe them failing, then change the constant:
     - line 11 becomes `expect(osmUserAgent, contains('it.gov.crea.airtree'));`
     - keep line 12 (`contains('https://github.com/aalivernini/airtree_app')`) and the whole `carries no blocked identifier` group unchanged — the negative assertions (`flutter_map`, `dev.fleaflet`, `com.example`, `Mozilla`, `Dart/`) stay valid.
     - **add** `expect(osmUserAgent, isNot(contains('it.alivernini.airtree')));` — the guard that the legacy identifier is gone.
     - **add** a test that keeps the version component honest: read `pubspec.yaml` from the package root (`Directory.current`), extract `version:` with a multiline RegExp `^version:\s*([0-9]+\.[0-9]+\.[0-9]+)` and assert `osmUserAgent` starts with `Airtree/$version` — so the next version bump fails the suite until the constant is bumped with it, exactly as the repository rule requires.
     - Update the module docstring so it states that the User-Agent carries the application identifier, the application version and the contact URL.
     - Expected effective lines after: **~40**.
  3. **`CHANGELOG.md`** — add a new entry under the existing empty `## [Unreleased]` heading (line 8); do **not** touch the v1.0.8 or v1.0.7 entries, and do **not** rewrite the v1.0.7 line 29 mention of the old identifier. Insert exactly:
     ```markdown
     ## [Unreleased]

     The application identifier changes from `it.alivernini.airtree` to `it.gov.crea.airtree` on Android, iOS and macOS, so the app is published under the CREA domain. The OpenStreetMap tile requests carry the same identifier.

     - The Android application id and namespace, the Kotlin activity package and the iOS and macOS bundle identifiers now use `it.gov.crea.airtree`; the iOS and macOS test bundles use `it.gov.crea.airtree.RunnerTests`.
     - The OpenStreetMap tile requests identify the application with `it.gov.crea.airtree` and with the current application version.
     - Because the Android application id changes, the app is installed as a new application: an existing installation is not updated in place and the data it collected does not carry over.
     ```
     Expected effective lines after: **~33** (markdown — exempt from the 500/550 thresholds).
- **Test**: `test/map/osm_tiles_test.dart` — the updated identifier assertion, the new legacy-identifier negative assertion and the new pubspec-derived version assertion. Test-first: run `flutter test test/map/osm_tiles_test.dart` before the constant change and record the failure, then make it pass.
- **Integration**: none — `lib/widget.dart:1043-1045` already injects `osmUserAgent` into the `NetworkTileProvider` headers, so the constant is the only seam. `lib/widget.dart` is not modified (it is already 1725 effective lines and must not grow).
- **README**: none — setup, run and test execution are unchanged.
- **.gitignore**: none — this slice introduces no new binary, secret or artifact.
- **Decisions**:
  - *General*: the User-Agent identifier and the platform identifier move together; a User-Agent advertising an identifier the binary does not use is a false identification.
  - *General*: the version component is corrected to `1.0.8` in the same edit, because the constant is being rewritten anyway and `pubspec.yaml` already carries `1.0.8+14`; the OSMF policy explicitly welcomes a version bump in the User-Agent.
  - *lib/map/osm_tiles.dart*: the contact URL stays the real upstream remote — no CREA-owned repository URL exists in the repo and none may be fabricated.
  - *test/map/osm_tiles_test.dart*: the version is derived from `pubspec.yaml` rather than hard-coded, so the constant can never drift from the app version again; the legacy identifier gets an explicit negative assertion.
  - *CHANGELOG.md*: a new `## [Unreleased]` entry; released history is immutable.
- **Acceptance**:
  - All §0 checks green, with the analyze comparison as a delta against the HEAD baseline (`0 errors / 51 warnings / 100 infos`): **0 errors, ≤ 51 warnings, ≤ 100 infos, no new issue in any touched file**.
  - `flutter test` → exit 0, **44+ tests pass** (41 baseline + 1 new version assertion in `osm_tiles_test.dart` + the T1 identity test file's tests).
  - `flutter build bundle` → exit 0 (canonical smoke).
  - `flutter analyze lib/map/osm_tiles.dart test/map/osm_tiles_test.dart` → no issues.
  - §7 report pasted verbatim with all six sections including `=== SMOKE ===` (last 15 lines), plus the `=== EFFECTIVE LINES ===` block.
  - §10 checklist satisfied: every name imported (no wildcards, no unused imports); no concurrency primitive involved; no conditional branch with mismatched output types; no deprecated API; no escape hatch; every added/changed function, method, class and module carries a docstring/doc comment, with **no** SPEC slice or task ID referenced inside any docstring.
  - Test identity: `MATCH (f:Function) WHERE f.is_test = true AND f.file_path = 'test/map/osm_tiles_test.dart' RETURN f.file_path AS file, f.name AS name` returns a row (the graph has no `TESTS` edge — test identity is the `is_test` property); the slice also **adds** a new assertion, satisfying the "OR a new test is added in this slice" branch.
  - The `=== EFFECTIVE LINES ===` block contains:
    ```
    EFFECTIVE-LINES: lib/map/osm_tiles.dart = 5 (limit 500, split threshold 550)
    EFFECTIVE-LINES: test/map/osm_tiles_test.dart = <n> (limit 500, split threshold 550)
    ```
    `CHANGELOG.md` is a markdown documentation artifact — report it as `EFFECTIVE-LINES: CHANGELOG.md = <n> (limit 500, split threshold 550) [exempt: documentation]` and note the exemption in the slice prose.
  - `git checkout -- pubspec.lock analysis_options.yaml` after the last Flutter command and before staging; `git diff --stat` on those two paths is empty.
  - `git status --porcelain=v1` shows no staged secret, binary or artifact; `lib/pryvacy.md` remains untracked and unstaged.
  - `lat.md` not initialized — report and skip.
- **Commit**:

```
fix: identify the OpenStreetMap tile requests with the new application identifier

Summary: The tile requests still advertised the old it.alivernini.airtree identifier
and a stale 1.0.7 version, so the app was telling the tile service an identity it no
longer ships; the User-Agent now carries the it.gov.crea.airtree identifier and the
current application version, and the released history records the rename.

Decisions:
- The User-Agent identifier moves in the same change as the platform identifiers,
  because a request identity that names an identifier the binary does not use is a
  false identification under the OSMF tile usage policy.
- The version component is corrected from 1.0.7 to 1.0.8 to match the version field of
  pubspec.yaml, and the test derives the expected version from pubspec.yaml so the
  constant can never drift from the app version again.
- The contact URL stays the real upstream remote; no CREA-owned repository URL exists
  in the repository and none is invented.

Files:
- lib/map/osm_tiles.dart: the osmUserAgent constant carries the new identifier and the
  current version, with the docstring recording both invariants.
- test/map/osm_tiles_test.dart: identifier assertion updated, legacy identifier and
  pubspec-derived version assertions added.
- CHANGELOG.md: new Unreleased entry describing the identifier rename.
```

---

### T3: Complete the repository ignore contract

- **Files**: `.gitignore` (modified)
- **Classification**: INDEPENDENT (orthogonal hygiene obligation on a file disjoint from T1/T2)
- **Parallel-OK**: T1, T2 (disjoint file sets)
- **Slice count**: 3 build slices — see the slice-count rationale above.
- **Business logic**: The repository's ignore rules cover every binary, secret and artifact class the project can produce, so a keystore export, an environment variant or a build artefact can never reach version control.
- **Code**: append to `.gitignore` (after line 64, keeping the existing section-comment style) exactly these blocks:
  ```
  # Binaries
  *.o
  *.obj
  *.so
  *.exe

  # Secrets
  .env.*
  *.key
  *.pem
  *.p12

  # Artifacts
  log/
  coverage/
  __pycache__/
  .cache/
  node_modules/
  vendor/
  dist/
  target/
  .worktrees/
  /tmp/oc/
  ```
  - **`.vscode/` stays commented out** (line 23, `#.vscode/`) together with its upstream explanatory comment (lines 20–22): the Flutter template deliberately allows committing VS Code launch configurations, and overriding that deliberate project decision is out of scope. This deviation from the generic ignore list is intentional and recorded here.
  - `.env` itself remains covered by the existing `*.env` rule (line 49); `.env.*` covers the variants (`.env.local`, `.env.production`) that the current literal `.env.` (line 50) misses.
  - Every one of the 18 new patterns was verified **SAFE**: no currently tracked file is matched by any of them (`git ls-files -i -c --exclude="<pattern>"` → 0 hits for each). `log/` exists but is empty and untracked.
  - Expected effective lines after: **63** (42 + 18 patterns + 3 section headers).
- **Test**: shell-level assertions, since the contract is the ignore rule set itself:
  - `git ls-files -i -c --exclude-standard` → **empty output** (no tracked file becomes ignored).
  - `git check-ignore -v` spot checks: `.env.local` → the new `.env.*` rule; `server.pem` → the new `*.pem` rule; `upload.p12` → the new `*.p12` rule; `lib/obj.so` → the new `*.so` rule; `log/dev.log` → the new `log/` rule; `coverage/lcov.info` → the new `coverage/` rule — each must resolve to the new rule, and `git check-ignore -v` must exit 1 for `README.md`, `pubspec.yaml` and `assets/fonts/materialdesignicons-webfont.ttf`.
  - `git status --porcelain=v1` → the tracked file set is unchanged (206 tracked files before and after).
- **Integration**: none — ignore rules apply to the whole working tree at once.
- **README**: none — setup, run and test execution are unchanged.
- **.gitignore**: the file is the subject of this slice — the 18 patterns and 3 section headers listed above.
- **Decisions**:
  - *General*: the ignore contract is completed in one slice because all 18 additions are independent, zero-risk (no tracked file affected) and belong to a single concern.
  - *General*: `.vscode/` is deliberately left commented out, preserving the upstream Flutter template's documented intent; the deviation is intentional, not an oversight.
  - *General*: `.env` keeps relying on the existing `*.env` rule; `.env.*` is added for the variants.
- **Acceptance**:
  - All §0 checks green — this slice touches no Dart source, so the Dart gates must still be run and reported (analyze delta `0 errors / ≤51 warnings / ≤100 infos`, `flutter test` exit 0, `flutter build bundle` exit 0).
  - §7 report pasted verbatim with all six sections including `=== SMOKE ===`, plus the `=== EFFECTIVE LINES ===` block.
  - §10 checklist satisfied; no docstring requirement applies (no symbol is added or changed), and no SPEC reference appears in any added comment.
  - `=== EFFECTIVE LINES ===` block contains:
    ```
    EFFECTIVE-LINES: .gitignore = 63 (limit 500, split threshold 550)
    ```
  - `git ls-files -i -c --exclude-standard` → empty; the six `git check-ignore -v` spot checks resolve to the new rules; the tracked file count is unchanged at 206.
  - `git status --porcelain=v1` shows no staged secret, binary or artifact; `lib/pryvacy.md` remains untracked and unstaged.
  - `git checkout -- pubspec.lock analysis_options.yaml` after the last Flutter command and before staging; `git diff --stat` on those two paths is empty.
  - `lat.md` not initialized — report and skip.
- **Commit**:

```
chore: complete the repository ignore contract for secrets and artifacts

Summary: The ignore rules covered .env but not the other secret and artefact classes
the project can produce, so a keystore export or an environment variant could reach
version control; the missing binary, secret and artefact patterns are added.

Decisions:
- Eighteen patterns are added in three labelled groups, each verified to match no
  currently tracked file, so no tracked file becomes ignored.
- .vscode/ stays commented out with its upstream explanatory comment, preserving the
  deliberate Flutter template behaviour of allowing VS Code launch configurations to
  be committed.
- .env keeps relying on the existing *.env rule while .env.* covers the variants the
  current .env. literal misses.

Files:
- .gitignore: binary, secret and artifact ignore groups added.
```

---

## Graph Context

### Architecture overview

`codebase-memory-mcp_get_architecture` (project `home-alessandro-aa-git-ring-modeling-airtree-app`, 1065 nodes / 2964 edges, generation `2026-12-02T10:20:32Z`, watch active): Dart 43 files, C 8, C++ 8, Swift 6, YAML 3, HTML 1, Kotlin 1. Entry points: `lib/main.dart` (`main`) and `linux/main.cc` (`main`). Capability packages detected: `camera`, `database`, `providers`, `runner`, `widget_other`, `Runner`, `app`, `geo_info`, `map`, `data`, `widget`, `src`, `main`, `form`, `form_parts`, `geo`. Hotspots by fan-in: `lib/database.Line.getJsonGeometry` (6), `lib/map/raster_imagery.esriWaybackTileTemplate` (4), `lib/map/raster_imagery.sanitizeApiKey` (3), `lib/map/raster_imagery.probeEsriImagery` (2), `lib/map/raster_imagery.classifyImageryResponse` (2). Clusters: `lib` (39 members, cohesion 0.836), `windows` (26), `lib` (19), `lib` (14 — `probeEsriImagery`, `ImageryAvailability`, `applyProbeResult`), `lib` (10). The `map` package sits between `widget` and `src` and is where the User-Agent lives.

### Risk map (high-degree functions)

`MATCH (f:Function)-[r]-(o) RETURN f.qualified_name, f.file_path, count(r) AS degree ORDER BY degree DESC LIMIT 10`:

| Function | File | Degree |
|---|---|---|
| `getPageList` | `lib/widget.dart` | 48 |
| `getInfoPanel` | `lib/widget.dart` | 37 |
| `addGreen` | `lib/widget.dart` | 30 |
| `getResultPage` | `lib/widget.dart` | 25 |
| `getEditPanel` | `lib/widget.dart` | 24 |
| `updateGeometryGreen` | `lib/widget.dart` | 22 |
| `doMapAction` | `lib/widget.dart` | 18 |
| `main` | `test/map/imagery_provider_test.dart` | 14 |
| `main` | `test/map/attribution_test.dart` | 13 |
| `downloadResults` | `lib/widget.dart` | 12 |

**Risk read for this plan:** every chokepoint is in `lib/widget.dart` — which this plan does **not** touch (it is already 1725 effective lines, 3.1× the 550 threshold; no line may be added there). The `map` capability's degree is low (fan-in 3, fan-out 2), so the User-Agent constant has exactly one runtime consumer (`lib/widget.dart:1043-1045`) and one test consumer — a low-blast-radius change.

### Affected paths

`codebase-memory-mcp_detect_changes(base_branch="HEAD", scope="impact", direction="both")` reports `changed_total: 1` — `lib/pryvacy.md` — and **zero** impacted symbols: the committed tree is clean relative to `origin/main` and no symbol-level impact is pending. The paths this plan touches, with the call-graph neighbourhood confirmed by `trace_path` and by direct source reads:

| Path | Graph/evidence |
|---|---|
| `android/app/build.gradle` | Not a graph node; read directly. 3 identifier lines. |
| `android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt` | Graph node `…android.app.src.main.kotlin.it.alivernini.airtree_app.MainActivity` (Module, 1–6); zero callers/callees. |
| `ios/Runner.xcodeproj/project.pbxproj` | **Not tracked by the graph** (`check_index_coverage` → `not_tracked`). Read directly. |
| `macos/Runner.xcodeproj/project.pbxproj` | **Not tracked by the graph** (`check_index_coverage` → `not_tracked`). Read directly. |
| `macos/Runner/Configs/AppInfo.xcconfig` | Read directly (not a graph node). |
| `lib/map/osm_tiles.dart` | `check_index_coverage` → `no_recorded_issue / metadata_match`; `get_file_outline` returns 0 function nodes because the module holds three `const` declarations only. |
| `test/map/osm_tiles_test.dart` | Graph node `…test.map.osm_tiles_test.main` (Function, lines 7–7, `is_test = true`). |
| `lib/widget.dart` | **Not modified** — consumer of `osmUserAgent` only. |
| `CHANGELOG.md`, `.gitignore` | Not graph nodes; read directly. |

### Cross-directory coupling to watch

`MATCH (a:File)-[r]->(b:File) RETURN a.file_path, type(r), b.file_path LIMIT 10`:

| From | Relation | To | Cross-directory? |
|---|---|---|---|
| `AGENTS.md` | REFERENCES_FILE | `analysis_options.yaml` | no (both root) |
| `AGENTS.md` | REFERENCES_FILE | `pubspec.yaml` | no (both root) |
| `AGENTS.md` | REFERENCES_FILE | `android/app/build.gradle` | **yes — root doc → android/** |
| `AGENTS.md` | REFERENCES_FILE | `lib/env.dart` | **yes — root doc → lib/** |
| `AGENTS.md` | REFERENCES_FILE | `lib/mdi_icons.dart` | **yes — root doc → lib/** |
| `AGENTS.md` | REFERENCES_FILE | `lib/map/raster_imagery.dart` | **yes — root doc → lib/map/** |
| `AGENTS.md` | REFERENCES_FILE | `lib/map/imagery_provider.dart` | **yes — root doc → lib/map/** |
| `AGENTS.md` | REFERENCES_FILE | `lib/map/attribution.dart` | **yes — root doc → lib/map/** |
| `SPEC.md` | REFERENCES_FILE | `README.md` | no (both root) |
| `SPEC.md` | REFERENCES_FILE | `analysis_options.yaml` | no (both root) |

The only cross-directory coupling that matters here is **root → `android/`**: `AGENTS.md` documents `android/app/build.gradle`, so the Android identifier change is visible to the repository's own agent documentation. `AGENTS.md` contains **no** application-identifier string (verified: no `it.alivernini.airtree` hit), so it needs no edit; it does contain two stale statements (the `lib/map/` tree omits `osm_tiles.dart`, and "the Flutter SDK is not on the default PATH" is false on this host) — **out of scope for this effort, deliberately not fixed**.

### Known coverage gaps (untested hotspots)

`MATCH (f:Function) WHERE EXISTS { (f)<-[:CALLS]-() } AND f.is_test = false RETURN f.file_path, f.name LIMIT 10`:

`lib/widget.dart` — `getPollutantButtonList`, `updateGeometryGreen`, `addGreen`, `doMapAction`, `getPanel`, `getMapPanel`, `getInfoPanel`, `getEditPanel`, `setProjectCoords`, `getDropdownResult`.

All ten are in `lib/widget.dart`, which this plan does not touch. The gap that **is** in scope — the identifier itself — was entirely uncovered: no test asserted the Android namespace, the Android application id, the Kotlin package or the iOS/macOS bundle ids. T1 closes that gap with `test/app_identity_test.dart`; T2 closes the version-drift gap in the User-Agent.

### Graph limitations disclosed

- `ios/Runner.xcodeproj/project.pbxproj` and `macos/Runner.xcodeproj/project.pbxproj` are **not tracked** by the graph; all claims about their contents come from direct source reads and greps.
- `lib/map/osm_tiles.dart` has no `Function` nodes (three `const`s only), so the graph cannot show its consumers; the single runtime consumer was established by source grep (`lib/widget.dart:1043-1045`).
- The graph's `is_test` property is the only test-identity mechanism (there is no `TESTS` edge).
- The index generation is `2026-12-02T10:20:32Z` with the git-watch active; the orchestrator performs the post-commit refresh, so a newly added test file is indexed after the commit.

## Edge Cases & Error Handling

| Failure mode | Detection | Mitigation |
|---|---|---|
| The builder edits only one of the two `applicationId` lines | The APK still bakes `it.alivernini.airtree` | `aapt2 dump badging` assertion on the built APK (T1 acceptance) plus the "exactly two occurrences" assertion in `test/app_identity_test.dart` |
| `namespace` changed but the Kotlin `package` not (or the reverse) | Kotlin compile error `Unresolved reference: R`, or a runtime `ClassNotFoundException` on `.MainActivity` | The APK build is the gate (`flutter build apk --debug`); the identity test asserts the package literal |
| `applicationId` changed but `namespace` left stale | `R` package mismatch, AGP error *"Namespace not specified…"* | The APK build plus the identity test's namespace assertion |
| `package=` added to `AndroidManifest.xml` "for safety" | AGP error *"Setting the namespace via the package attribute in the source AndroidManifest.xml is no longer supported, and the value is ignored."* | `AndroidManifest.xml` is a listed non-goal; the manifest already has no `package=` |
| The Kotlin directory and package disagree | Kotlin does not enforce it — the failure is invisible until a reader is misled | The directory is moved to `it/gov/crea/airtree/` in T1 |
| A green `flutter build bundle` hides a broken Android layer | `flutter build bundle` never invokes Gradle | T1 escalates the smoke gate to `flutter build apk --debug` and inspects the APK's baked-in package |
| `flutter analyze` exits 1 on untouched HEAD (151 issues) | Exit code 1 with 0 errors | Acceptance is a **delta** (0 errors, ≤51 warnings, ≤100 infos, no new issue in a touched file); the pre-existing debt is explicitly not in scope |
| `pubspec.lock` / `analysis_options.yaml` rewritten by tooling and staged by accident | 5-dependency drift appears in the diff | `git checkout -- pubspec.lock analysis_options.yaml` after the last Flutter command, before staging; the acceptance requires an empty diff on both paths |
| `lib/pryvacy.md` (pre-existing untracked file) staged | It appears in `git status` on every run | Stage by explicit path, never `git add -A`; the acceptance requires it to stay untracked |
| A secret staged by accident (`.env` symlink, `android/key.properties` symlink) | Both are git-ignored already; a forced add would stage them | `git status` before staging; the acceptance requires no staged secret, binary or artifact; a tracked secret would be an incident to escalate |
| Xcode not available on the Linux host | `xcodebuild` absent | Report `TOOLCHAIN ABSENT: xcodebuild not on PATH; fallback: grep + brace-balance assertions on the two pbxproj files exit 0`; the iOS/macOS edits are verified structurally |
| `flutter build bundle` unavailable | command absent | Fallback chain `flutter build apk --debug`, then `flutter build web --release`; on this host `flutter build bundle` and `flutter build apk --debug` are both PRESENT and green |
| `lib/env.g.dart` missing (generated file absent) | `part 'env.g.dart'` unresolved / *"Environment variable not found for field 'arcgisLocationKey'"* | `dart run build_runner build --delete-conflicting-outputs`; the file is present today and git-ignored |
| The legacy identifier survives in a platform file the greps did not cover | Silent partial rename | The identity test sweeps `android/app/src`, `android/app/build.gradle`, `ios/` and `macos/` for zero occurrences of `it.alivernini.airtree` |
| The OSM User-Agent is left advertising the old identifier | The tile service sees an identity the app does not use | T2's negative assertion `isNot(contains('it.alivernini.airtree'))` |
| The User-Agent version drifts from `pubspec.yaml` again | Silent | The new test derives the expected version from `pubspec.yaml` |

### Operational consequences of this rename (for the release owner)

- A changed Android `applicationId` is a **new application**: the private data directory becomes `/data/data/it.gov.crea.airtree`, no permissions carry over, the old install is not updated in place, and Google Play treats the upload as a different app (a new listing, new review, no install base). The CHANGELOG entry in T2 records this.
- The iOS and macOS bundle ids must be registered as explicit App IDs in the Apple developer account before signing; the `it.gov.crea.airtree.RunnerTests` id must be registered for the test targets.
- The four-component id (`it.gov.crea.airtree`) is valid on both platforms: Android requires ≥2 dot-separated segments starting with a letter; Apple's `CFBundleIdentifier` imposes no component-count limit (only the `[A-Za-z0-9.-]` character set), and Apple recommends but does not enforce reverse-DNS.
- The Android and Apple identifiers are independent — nothing at build time compares them. They are kept equal here by choice, not by requirement.

## References

**Repository (all paths relative to `/home/alessandro/aa/git/ring/modeling/airtree/app`)**
- `android/app/build.gradle` (lines 35, 49, 59), `android/app/src/main/kotlin/it/alivernini/airtree_app/MainActivity.kt`, `android/app/src/main/AndroidManifest.xml` (line 7), `android/app/src/debug/AndroidManifest.xml`, `android/app/src/profile/AndroidManifest.xml`, `android/settings.gradle` (AGP 9.1.0 / Kotlin 2.4.0), `android/build.gradle` (AGP 9 compatibility shim), `android/gradle/wrapper/gradle-wrapper.properties` (Gradle 9.3.1), `android/.gitignore`
- `ios/Runner.xcodeproj/project.pbxproj` (lines 369, 386, 404, 420, 547, 569), `ios/Runner/Info.plist` (line 12), `ios/Flutter/AppFrameworkInfo.plist` (line 10), `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`
- `macos/Runner/Configs/AppInfo.xcconfig` (lines 8, 11, 14), `macos/Runner.xcodeproj/project.pbxproj` (lines 387, 401, 415; `baseConfigurationReference` at 470, 596, 616), `macos/Runner/Info.plist` (line 12)
- `lib/map/osm_tiles.dart` (lines 19–21), `lib/widget.dart` (lines 1043–1045), `test/map/osm_tiles_test.dart` (line 11), `pubspec.yaml` (`name: Airtree`, `version: 1.0.8+14`), `CHANGELOG.md`, `README.md`, `.gitignore`, `AGENTS.md`
- Not modified, verified: `lib/export_import_database.dart:22`, `linux/CMakeLists.txt:7,10`, `linux/my_application.cc:43,47`, `windows/runner/Runner.rc:92-98`, `windows/CMakeLists.txt:3,7`, `windows/runner/main.cpp:30`, `web/manifest.json:2,3`, `web/index.html:26,32`

**Official documentation**
- OpenStreetMap Foundation — Tile Usage Policy: https://operations.osmfoundation.org/policies/tiles/ (§3.1 identification, §3.4 apps and library defaults, §7 enforcement)
- OSM Ops — image-based error responses / `x-blocked` header: https://community.openstreetmap.org/t/technical-updates-to-the-tile-openstreetmap-org-service-openstreetmap-org-standard-layer/133421
- Android — Set the application ID and the namespace: https://developer.android.com/build/configure-app-module
- Android — AGP 9.0 release notes (Kotlin Gradle Plugin compatibility): https://developer.android.com/build/releases/agp-9-0-0-release-notes
- Apple — `CFBundleIdentifier`: https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleidentifier
- Apple — glossary: bundle ID: https://developer.apple.com/help/glossary/bundle-id/
- Apple — register an App ID: https://developer.apple.com/help/account/manage-identifiers/register-an-app-id/
- Flutter — Android deployment / application id: https://docs.flutter.dev/deployment/android (Context7 `/websites/flutter_dev`)
- Flutter — iOS deployment: https://docs.flutter.dev/deployment/ios (Context7 `/websites/flutter_dev`)
- Flutter — flavors (bundle identifier per build configuration): https://docs.flutter.dev/deployment/flavors-ios (Context7 `/websites/flutter_dev`)
- Flutter — macOS deployment (`AppInfo.xcconfig`): https://docs.flutter.dev/deployment/macos (Context7 `/websites/flutter_dev`)
- Flutter SDK sources (local, 3.47.9): `packages/flutter_tools/lib/src/android/application_package.dart:201-202`, `packages/flutter_tools/lib/src/commands/create_base.dart:557,595`, `packages/flutter_tools/lib/src/template.dart:325-340`, `packages/flutter_tools/lib/src/commands/build_bundle.dart`

**Graph evidence**
- Project `home-alessandro-aa-git-ring-modeling-airtree-app`, generation `2026-12-02T10:20:32Z`, 1065 nodes / 2964 edges
- Queries used: `get_architecture` (overview/structure/entry_points/packages/languages), `search_code` (identifier sweep), `get_file_outline`, `get_code_snippet`, `trace_path` (`getPageList`, both directions, depth 2), `detect_changes` (scope impact, base `HEAD`), `check_index_coverage` (9 paths + 2 scopes), `query_graph` (chokepoints, untested hotspots, file→file coupling, hubs, test identity by `is_test`)
