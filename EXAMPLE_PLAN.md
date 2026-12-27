---
schema_version: 1
repo: arrrrny/zuraffa_wasm
layout: federated-plugin
primary_package: zuraffa_wasm@8.0.0-dev.66
generated_from_commit: 002c89d
existing_example_status: missing
packages:
  - name: zuraffa_wasm
    path: packages/zuraffa_wasm
    kind: flutter
    example_dir: packages/zuraffa_wasm/example
    entrypoint: packages/zuraffa_wasm/example/lib/main.dart
  - name: zuraffa_wasm_platform_interface
    path: packages/zuraffa_wasm_platform_interface
    kind: dart
    example_dir: packages/zuraffa_wasm_platform_interface/example
    entrypoint: packages/zuraffa_wasm_platform_interface/example/bin/zuraffa_wasm_platform_interface_example.dart
  - name: zuraffa_wasm_android
    path: packages/zuraffa_wasm_android
    kind: dart
    example_dir: packages/zuraffa_wasm_android/example
    entrypoint: packages/zuraffa_wasm_android/example/bin/zuraffa_wasm_android_example.dart
  - name: zuraffa_wasm_ios
    path: packages/zuraffa_wasm_ios
    kind: dart
    example_dir: packages/zuraffa_wasm_ios/example
    entrypoint: packages/zuraffa_wasm_ios/example/bin/zuraffa_wasm_ios_example.dart
  - name: zuraffa_wasm_macos
    path: packages/zuraffa_wasm_macos
    kind: dart
    example_dir: packages/zuraffa_wasm_macos/example
    entrypoint: packages/zuraffa_wasm_macos/example/bin/zuraffa_wasm_macos_example.dart
total_requirements: 8
---

# Example Plan — zuraffa_wasm

## 1. Package Mission, Ecosystem Role & Repo Rules

- **Mission**: WebAssembly execution for the Zuraffa ecosystem providing a pure-Dart `WasmPort` and `WasmService` over an injected platform channel, a real isolate-isolated WASM runtime fallback (`IsolateWasmPlatform`), typed WASM value codecs, a conformance suite, and federated Android, iOS, and macOS adapters.
- **Ecosystem role**: Federated plugin workspace (`zuraffa_wasm_workspace`, private root at `.`, version `8.0.0-dev.66`, Dart SDK `^3.14.0`). App-facing `zuraffa_wasm` (Flutter plugin with `default_package` endorsements for `_android`, `_ios`, `_macos`) depends on `zuraffa_wasm_platform_interface` (marked `plugin: true`), the 3 pure-Dart OS adapters, `zuraffa_core`, `zorphy`, and `zorphy_annotation`.
- **Package & barrel inventory**:
  - `zuraffa_wasm` (`packages/zuraffa_wasm`) — barrel: `lib/zuraffa_wasm.dart` (5 primary symbols + 9 Zorphy companions across 2 parents; re-exports `zuraffa_wasm_platform_interface.dart`).
  - `zuraffa_wasm_platform_interface` (`packages/zuraffa_wasm_platform_interface`) — barrels: `lib/zuraffa_wasm_platform_interface.dart` (22 primary symbols), `lib/testing.dart` (2 primary symbols).
  - `zuraffa_wasm_android` (`packages/zuraffa_wasm_android`) — barrel: `lib/zuraffa_wasm_android.dart` (3 primary symbols).
  - `zuraffa_wasm_ios` (`packages/zuraffa_wasm_ios`) — barrel: `lib/zuraffa_wasm_ios.dart` (3 primary symbols).
  - `zuraffa_wasm_macos` (`packages/zuraffa_wasm_macos`) — barrel: `lib/zuraffa_wasm_macos.dart` (3 primary symbols).
  - CLI executables: none (`executables: []`, `bin_files: []` across all 5 packages).
- **Mandatory repo rules** (from `AGENTS.md`, `README.md`, and `~/.agents/AGENTS.md`):
  - Note: `AGENTS.md` currently carries only the fleet pointer block (`~/.agents/AGENTS.md`), which enforces the misfire rule, `/tmp` clone rule, test concurrency cap (`flutter test --concurrency=2`, `dart test -j 2`), forklift PR ownership, and `arrrrny` spelling.
  - Zorphy/zfa CLI generation rule: `WasmCallConfig` and `WasmCompiledModule` are Zorphy v3 archetypes with `*.zorphy.dart` parts — never hand-write `$Entity` or hand-edit `*.zorphy.dart`.
  - Workspace pub resolution: `dart pub get` at root resolves all 5 members together without committed path overrides; `api.txt` goldens are committed in all 5 packages.
  - Spelling rule: GitHub owner is `arrrrny` (exactly four `r`s).

## 2. Current Example Audit & Pub.dev Compliance Gap

> **COMPLETE EXAMPLE ABSENCE (0 Dart files in ALL sibling packages)**: Every `example/` directory in `zuraffa_wasm` (root `example/` plus all 5 `packages/*/example/`) contains **0 Dart files**, no `example/pubspec.yaml`, and only an 11-line empty stub `README.md`.

| Check | Current State | Required Target | Gap? |
| ----- | ------------- | --------------- | ---- |
| Example directory location | Stub dirs only (0 Dart files in root `example/` and ALL 5 `packages/*/example/`) | Pub.dev-discoverable runnable `example/` inside each of the 5 publishable packages | **Yes (Critical)** |
| `example/pubspec.yaml` | Missing in root `example/` and all 5 `packages/*/example/` | `publish_to: none` + local `path:` dependency to working copy | **Yes** |
| `example/README.md` | 11-line empty stub in all 5 packages and root | Full feature × surface × assertion table + offline run commands | **Yes** |
| Entrypoint (`lib/main.dart` / `bin/*_example.dart`) | Missing in all 5 packages (0 lines) | Self-verifying runnable demos exiting non-zero on failure | **Yes** |
| Headless verification test (Flutter/plugins) | Missing in all 5 packages | `example/test/example_verification_test.dart` passing under `flutter test --concurrency=2` (and `dart run` for pure-Dart siblings) | **Yes** |
| Primary API coverage | **0 / 38** primary symbols across all 6 barrels (`0 / 5` app-facing, `0 / 22` platform interface, `0 / 2` `testing.dart`, `0 / 9` across 3 OS adapters) | 100% of primary and Zorphy companion symbols | **Yes** |

### Federated Package Audit Table

| Publishable Package | Path | Example Dir | Current Dart Files | Barrels | How Exercised in Plan |
| ------------------- | ---- | ----------- | ------------------ | ------- | --------------------- |
| `zuraffa_wasm` | `packages/zuraffa_wasm` | `packages/zuraffa_wasm/example` | 0 | `zuraffa_wasm.dart` | Flutter app + `example_verification_test.dart` (`REQ-01`, `REQ-02`) |
| `zuraffa_wasm_platform_interface` | `packages/zuraffa_wasm_platform_interface` | `packages/zuraffa_wasm_platform_interface/example` | 0 | `zuraffa_wasm_platform_interface.dart`, `testing.dart` | Pure-Dart runnable script with fake `ChannelInvoke` + `runZuraffaWasmPlatformConformance` (`REQ-03..REQ-05`) |
| `zuraffa_wasm_android` | `packages/zuraffa_wasm_android` | `packages/zuraffa_wasm_android/example` | 0 | `zuraffa_wasm_android.dart` | Pure-Dart runnable script with fake `AndroidWasmChannel` (`REQ-06`) |
| `zuraffa_wasm_ios` | `packages/zuraffa_wasm_ios` | `packages/zuraffa_wasm_ios/example` | 0 | `zuraffa_wasm_ios.dart` | Pure-Dart runnable script with fake `IosWasmChannel` (`REQ-07`) |
| `zuraffa_wasm_macos` | `packages/zuraffa_wasm_macos` | `packages/zuraffa_wasm_macos/example` | 0 | `zuraffa_wasm_macos.dart` | Pure-Dart runnable script with fake `MacosWasmChannel` (`REQ-08`) |

## 3. Execution & Verification Harness

Exact commands `package-example-build` must run to bootstrap, analyze, format, and verify every package example offline and deterministically:

```bash
# App-facing primary pub.dev example
cd packages/zuraffa_wasm/example
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/example_verification_test.dart

# Platform interface + 3 pure-Dart OS adapters (offline fake channel invoke)
for pkg in zuraffa_wasm_platform_interface zuraffa_wasm_android zuraffa_wasm_ios zuraffa_wasm_macos; do
  cd "../../$pkg/example"
  dart pub get
  dart format --output=none --set-exit-if-changed .
  dart analyze --fatal-infos
  dart run "bin/${pkg}_example.dart"
done
```

- **Exit-code & output contract**: Prints `[PASS] REQ-XX: <title>` for each requirement, `[WORKAROUND arrrrny/<repo>#N]` or `[BLOCKED arrrrny/<repo>#N]` if an issue was filed, and ends with `ALL CHECKS PASSED` (exit 0). Any unexpected assertion failure exits non-zero.
- **Offline determinism strategy**:
  - Uses synthetic minimal WASM byte fixtures (in-memory `Uint8List`) for `compile`/`execute`/`unload` checks and fake `ChannelInvoke` closures returning scripted payloads, error envelopes, or delayed futures for mid-flight cancellation tests.
  - Uses `FakeZuraffaWasmPlatform` and `runZuraffaWasmPlatformConformance` from `testing.dart` for contract verification.
  - No native Android/iOS/macOS WASM runtime host or network access is required.

## 4. Exhaustive Requirements Matrix

| ID | Package / Barrel | Feature Area | Public Surface | Core Assertions | Status |
| -- | ---------------- | ------------ | -------------- | --------------- | ------ |
| REQ-01 | `zuraffa_wasm` / `zuraffa_wasm.dart` | Zorphy v3 WASM config & compiled module archetypes | `WasmCallConfig`, `WasmCompiledModule` (+ 9 companions) | Wire round-trip, `copyWith`, patch, mock data, lenses/fields & equality | PASS |
| REQ-02 | `zuraffa_wasm` / `zuraffa_wasm.dart` | `WasmModule`, `WasmService` & `UnwiredWasmPort` | `WasmModule`, `WasmService`, `UnwiredWasmPort` | `UnwiredWasmPort` returns typed failure; module start/stop lifecycle | WORKAROUND(#32) |
| REQ-03 | `zuraffa_wasm_platform_interface` / `zuraffa_wasm_platform_interface.dart` | Value types, engine, exceptions & helpers | `CompiledWasmModule`, `WasmEngine`, `WasmEngineException`, `WasmKind`, `WasmException`, `WasmExecutionRequest`, `WasmValue`, `WasmI32`, `WasmI64`, `WasmF32`, `WasmF64`, `decodeWasmValues`, `unloadWasmModule` | Exhaustive `WasmValue`/`WasmKind` round-trip, decode errors, unload helper | PASS |
| REQ-04 | `zuraffa_wasm_platform_interface` / `zuraffa_wasm_platform_interface.dart` | Channel envelope, error mapper, isolate pool & default platform | `IsolateComputePool`, `ChannelInvoke`, `PlatformErrorMapper`, `PlatformWasmEnvelope`, `defaultWasmFailure`, `WasmIsolateRuntime`, `WasmPort`, `ZuraffaWasmPlatform`, `IsolateWasmPlatform` | Mid-flight `ZfaContext` cancel/timeout, `defaultWasmFailure` taxonomy, isolate execution | PASS |
| REQ-05 | `zuraffa_wasm_platform_interface` / `testing.dart` | Platform conformance suite | `FakeZuraffaWasmPlatform`, `runZuraffaWasmPlatformConformance` | Conformance suite passes on `FakeZuraffaWasmPlatform` and adapter fakes | PASS |
| REQ-06 | `zuraffa_wasm_android` / `zuraffa_wasm_android.dart` | Android adapter offline | `AndroidWasmChannel`, `mapAndroidWasmFailure`, `AndroidWasmPort` | `registerWith(channel: ...)`, `isSupported`/`compile`/error mapping, null channel no-op | PASS |
| REQ-07 | `zuraffa_wasm_ios` / `zuraffa_wasm_ios.dart` | iOS adapter offline | `IosWasmChannel`, `mapIosWasmFailure`, `IosWasmPort` | `registerWith(channel: ...)`, `isSupported`/`compile`/error mapping, null channel no-op | PASS |
| REQ-08 | `zuraffa_wasm_macos` / `zuraffa_wasm_macos.dart` | macOS adapter offline | `MacosWasmChannel`, `mapMacosWasmFailure`, `MacosWasmPort` | `registerWith(channel: ...)`, `isSupported`/`compile`/error mapping, null channel no-op | PASS |

### REQ-01: Zorphy v3 WASM Config & Compiled Module Archetypes

- **Package & Barrel(s)**: `zuraffa_wasm` — `package:zuraffa_wasm/zuraffa_wasm.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm/example/lib/main.dart`, `packages/zuraffa_wasm/example/test/example_verification_test.dart`
- **Public Surface Covered**: `WasmCallConfig`, `WasmCompiledModule` (plus 9 Zorphy companions rolled up under these 2 parent archetypes)
- **Scenario to Implement**: Construct `WasmCallConfig` and `WasmCompiledModule` instances; exercise JSON/wire round-trips, `copyWith`, generated `Patch`, `MockData`, `Lenses`/`Fields`, and value equality.
- **Assertions Required**:
  - Both archetypes round-trip through JSON/wire identically.
  - Patching/copying updates targeted fields without mutating originals.
  - All 9 companions resolve directly from generated `*.zorphy.dart` parts.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check clearing nullable fields on `WasmCallConfig` via `copyWith`/patch.

### REQ-02: `WasmModule`, `WasmService` & `UnwiredWasmPort` Lifecycle

- **Package & Barrel(s)**: `zuraffa_wasm` — `package:zuraffa_wasm/zuraffa_wasm.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm/example/lib/main.dart`, `packages/zuraffa_wasm/example/test/example_verification_test.dart`
- **Public Surface Covered**: `WasmModule`, `WasmService`, `UnwiredWasmPort`
- **Scenario to Implement**: Exercise `WasmService` over `UnwiredWasmPort` (confirming typed failure on every operation) and inside `WasmModule` with a `FakeZuraffaWasmPlatform` driving `start`, `isSupported`, `compile`, `execute`, `unload`, and idempotent `stop`.
- **Assertions Required**:
  - `UnwiredWasmPort` returns typed `Err(AppFailure)` on every method — never throws.
  - `WasmModule` lifecycle passes `ZfaContext` through cleanly and disposes on `stop()`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `zuraffa_wasm.dart` re-exports `zuraffa_wasm_platform_interface.dart` cleanly with no symbol clashes.

### REQ-03: WASM Value Types, Engine, Exceptions & Helpers

- **Package & Barrel(s)**: `zuraffa_wasm_platform_interface` — `package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_platform_interface/example/bin/zuraffa_wasm_platform_interface_example.dart`
- **Public Surface Covered**: `CompiledWasmModule`, `WasmEngine`, `WasmEngineException`, `WasmKind`, `WasmException`, `WasmExecutionRequest`, `WasmValue`, `WasmI32`, `WasmI64`, `WasmF32`, `WasmF64`, `decodeWasmValues`, `unloadWasmModule`
- **Scenario to Implement**: Construct `WasmI32`, `WasmI64`, `WasmF32`, and `WasmF64` values matching every `WasmKind`; build `CompiledWasmModule` and `WasmExecutionRequest`; decode valid and malformed value lists with `decodeWasmValues`; construct and inspect `WasmEngineException` / `WasmException`; invoke `unloadWasmModule` over a fake `WasmEngine` / `WasmPort`.
- **Assertions Required**:
  - Every `WasmValue` subtype (`WasmI32`, `WasmI64`, `WasmF32`, `WasmF64`) and `WasmKind` encodes/decodes via `decodeWasmValues` without precision or type loss.
  - Malformed payloads surface typed failures / `WasmException` rather than uncaught `CastError`.
  - `unloadWasmModule` invokes teardown cleanly even for unknown module IDs.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check edge numeric values (`NaN`, `Infinity`, `0`, `-1`, 64-bit extremes) through `WasmF32`/`WasmF64`/`WasmI64` decoding.

### REQ-04: Channel Envelope, Error Mapper, Isolate Pool & Default Platform

- **Package & Barrel(s)**: `zuraffa_wasm_platform_interface` — `package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_platform_interface/example/bin/zuraffa_wasm_platform_interface_example.dart`
- **Public Surface Covered**: `IsolateComputePool`, `ChannelInvoke`, `PlatformErrorMapper`, `PlatformWasmEnvelope`, `defaultWasmFailure`, `WasmIsolateRuntime`, `WasmPort`, `ZuraffaWasmPlatform`, `IsolateWasmPlatform`
- **Scenario to Implement**: Drive `PlatformWasmEnvelope` over a fake `ChannelInvoke` and `defaultWasmFailure` (plus custom `PlatformErrorMapper`) across success, native error, pre-cancelled `ZfaContext`, and mid-flight cancellation / timeout overrun. Run `IsolateComputePool`, `WasmIsolateRuntime`, and `IsolateWasmPlatform` as the default `ZuraffaWasmPlatform.instance` over a fake `WasmEngine`, verifying `WasmPort` contract compliance.
- **Assertions Required**:
  - `defaultWasmFailure` preserves unknown native error codes verbatim as `AppFailure.unexpected`.
  - Mid-flight `ZfaContext` cancellation discards late channel responses and completes once with abort/timeout failure.
  - `IsolateWasmPlatform` executes cleanly in a separate isolate and cleans up on dispose.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `IsolateComputePool` shuts down cleanly so the Dart CLI process exits immediately with code 0 (no dangling isolate ports).

### REQ-05: Platform Interface Conformance Suite

- **Package & Barrel(s)**: `zuraffa_wasm_platform_interface` — `package:zuraffa_wasm_platform_interface/testing.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_platform_interface/example/bin/zuraffa_wasm_platform_interface_example.dart`
- **Public Surface Covered**: `FakeZuraffaWasmPlatform`, `runZuraffaWasmPlatformConformance`
- **Scenario to Implement**: Execute `runZuraffaWasmPlatformConformance` against `FakeZuraffaWasmPlatform` and verify all assertions pass cleanly in pure Dart.
- **Assertions Required**:
  - `runZuraffaWasmPlatformConformance` completes without errors or skipped checks.
  - `testing.dart` imports zero Flutter dependencies.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `FakeZuraffaWasmPlatform.dispose()` resets cleanly and allows re-running conformance multiple times in one process.

### REQ-06: Android Adapter Offline Verification

- **Package & Barrel(s)**: `zuraffa_wasm_android` — `package:zuraffa_wasm_android/zuraffa_wasm_android.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_android/example/bin/zuraffa_wasm_android_example.dart`
- **Public Surface Covered**: `AndroidWasmChannel`, `mapAndroidWasmFailure`, `AndroidWasmPort`
- **Scenario to Implement**: Call `AndroidWasmPort.registerWith()` with `null` (verify no-op keeps previous platform installed), then call `registerWith(channel: AndroidWasmChannel(invoke: fakeInvoke))`; exercise `isSupported`, `compile`, `execute`, `unload`, error envelopes mapped via `mapAndroidWasmFailure`, and cancelled `ZfaContext`.
- **Assertions Required**:
  - `registerWith(channel: null)` leaves the default `ZuraffaWasmPlatform.instance` intact.
  - `mapAndroidWasmFailure` delegates to `defaultWasmFailure` preserving unknown codes verbatim.
  - Full `AndroidWasmPort` lifecycle passes offline over fake `ChannelInvoke`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Missing `'supported'` key in `isSupported` payload must evaluate safely to `false` without throwing.

### REQ-07: iOS Adapter Offline Verification

- **Package & Barrel(s)**: `zuraffa_wasm_ios` — `package:zuraffa_wasm_ios/zuraffa_wasm_ios.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_ios/example/bin/zuraffa_wasm_ios_example.dart`
- **Public Surface Covered**: `IosWasmChannel`, `mapIosWasmFailure`, `IosWasmPort`
- **Scenario to Implement**: Call `IosWasmPort.registerWith()` with `null` (no-op) and with a fake `IosWasmChannel`; verify `isSupported`, `compile`, `execute`, `unload`, `mapIosWasmFailure`, and cancelled `ZfaContext`.
- **Assertions Required**:
  - `registerWith(channel: null)` leaves the previous platform intact.
  - `mapIosWasmFailure` preserves unknown codes verbatim as `AppFailure.unexpected`.
  - Full `IosWasmPort` lifecycle passes offline with zero Flutter engine binding.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Cross-check parity with `AndroidWasmPort` and `MacosWasmPort` failure mapping and payload decoding.

### REQ-08: macOS Adapter Offline Verification

- **Package & Barrel(s)**: `zuraffa_wasm_macos` — `package:zuraffa_wasm_macos/zuraffa_wasm_macos.dart`
- **Target Example File(s)**: `packages/zuraffa_wasm_macos/example/bin/zuraffa_wasm_macos_example.dart`
- **Public Surface Covered**: `MacosWasmChannel`, `mapMacosWasmFailure`, `MacosWasmPort`
- **Scenario to Implement**: Call `MacosWasmPort.registerWith()` with `null` (no-op) and with a fake `MacosWasmChannel`; verify `isSupported`, `compile`, `execute`, `unload`, `mapMacosWasmFailure`, and cancelled `ZfaContext`.
- **Assertions Required**:
  - `registerWith(channel: null)` leaves the previous platform intact.
  - `mapMacosWasmFailure` preserves unknown codes verbatim as `AppFailure.unexpected`.
  - Full `MacosWasmPort` lifecycle passes offline with zero Flutter engine binding.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `zuraffa_wasm_macos` can run `runZuraffaWasmPlatformConformance` when wired to a fake channel implementing all protocol verbs.

## 5. Public API Coverage Accounting

| Package | Barrel | Total Symbols | Primary Symbols | Zorphy Companions (Parents) | Covered by REQs | Unaccounted |
| ------- | ------ | ------------- | --------------- | --------------------------- | --------------- | ----------- |
| `zuraffa_wasm` | `zuraffa_wasm.dart` | `14` | `5` | `9` (`2`: `WasmCallConfig`, `WasmCompiledModule`) | `REQ-01`, `REQ-02` | `0` |
| `zuraffa_wasm_platform_interface` | `zuraffa_wasm_platform_interface.dart` | `22` | `22` | `0` (`0`) | `REQ-03`, `REQ-04` | `0` |
| `zuraffa_wasm_platform_interface` | `testing.dart` | `2` | `2` | `0` (`0`) | `REQ-05` | `0` |
| `zuraffa_wasm_android` | `zuraffa_wasm_android.dart` | `3` | `3` | `0` (`0`) | `REQ-06` | `0` |
| `zuraffa_wasm_ios` | `zuraffa_wasm_ios.dart` | `3` | `3` | `0` (`0`) | `REQ-07` | `0` |
| `zuraffa_wasm_macos` | `zuraffa_wasm_macos.dart` | `3` | `3` | `0` (`0`) | `REQ-08` | `0` |

## 6. Gap & Workaround Log

Appended in real time by `package-example-build` whenever a real package or ecosystem misfire is discovered and filed via `/oracle-create-issue`.

| Req ID | Owning Repo | Misfire Summary | Issue (`/oracle-create-issue`) | Workaround / Status |
| ------ | ----------- | --------------- | ------------------------------ | ------------------- |
| REQ-02 | `arrrrny/zuraffa_wasm` | `default_package` endorsements lack `flutter.plugin.platforms` metadata in sibling packages | https://github.com/arrrrny/zuraffa_wasm/issues/32 | WORKAROUND(#32): documented 3 expected plugin-resolver warnings in `example_verification_test.dart`; see `.workarounds/federated-plugin-metadata/workaround.md` |
