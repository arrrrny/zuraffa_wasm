## 8.0.0-dev.72 - 2026-12-30

Release 8.0.0-dev.72: core/codegen 8.0.0-dev.72, zorphy 3.11.8, zuraffa_ci 1.5.13, mutation_test 2.0.11, mutation_gate 0.20.2

## 8.0.0-dev.70 - 2026-12-28

Mono-version alignment to 8.0.0-dev.70 (zuraffa_core ^8.0.0-dev.70, zorphy 3.11.7, zuraffa_ci 1.5.12, mutation_gate 0.20.1, mutation_test 2.0.9).

## 8.0.0-dev.66 - 2026-12-25

8.0.0-dev.66 train line (core/codegen/zuraffa/flutter dev.66), zorphy 3.11.4, mutation_gate 0.19.0, mutation_test 2.0.7, zuraffa_ci 1.5.8.

## 8.0.0-dev.63 - 2026-12-23

dev.63 release: zorphy 3.11.2, zuraffa_ci 1.5.7, mutation_test 2.0.5, mutation_gate 0.18.7

## 8.0.0-dev.61 - 2026-12-23

dev.61 release: zorphy 3.11.1, zuraffa_ci 1.5.5, mutation_test 2.0.4, mutation_gate 0.18.6

## 8.0.0-dev.60 - 2026-12-22

dev.60 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.58 - 2026-12-21

### Changed
- Mono-version alignment to 8.0.0-dev.58: fleet deps and the mutation toolchain floors move together.

# Changelog

## 8.0.0-dev.41

- Adopt the federated plugin workspace blueprint (`zuraffa_codegen#751`): one
  root Dart pub workspace, a `zuraffa_wasm_platform_interface` member, lockstep
  `8.0.0-dev.41` versions and no committed `dependency_overrides`.
- Add a real isolate-isolated WASM runtime (`WasmIsolateRuntime` + the
  `WasmEngine` numeric interpreter) with mid-flight `ZfaContext` cancellation:
  a cancel or an elapsed deadline kills the running isolate.
- Harden the channel envelope: cancellation and the context deadline are raced
  against the in-flight platform call, not only checked before it.
- Upgrade to `lints ^6.1.0`, add `api.txt` goldens, `mutation-scope.xml`,
  SIP/hooksman automation and launch CI.

## 0.1.0

- Initial federated scaffold for `zuraffa_wasm` (EPIC #214 migration): the
  app-facing package, the shared `zuraffa_wasm_platform` envelope core, and the
  Android, iOS, macOS adapters.
