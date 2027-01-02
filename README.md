<!-- ZURAFFA-LAUNCH-PROMO (valid until Dec 1, 2026) -->
## 🦒 [Zuraffa Browser](https://zuraffa.com) — now live

<div align="center">
  <a href="https://zuraffa.com"><img src="https://zuraffa.com/img/zuraffa-browser-home.jpg" alt="Zuraffa Browser — 10 Browsers. One window." width="800"></a>
</div>

**[Zuraffa Browser](https://zuraffa.com)** — the multi-tasking browser for AI agents & humans — is live on the [Mac App Store](https://apps.apple.com/app/id6811352058).

🎁 **Launch offer: 6 months free with code `ZURAFFA`** — no credit card, no subscription, no payment. Redeem in-app until **Dec 1, 2026**.

---

# zuraffa_wasm — monorepo

WebAssembly for the Zuraffa ecosystem: a pure-Dart port over an injected platform channel with federated android, ios, and macos adapters.

Built on the [Zuraffa](https://pub.dev/packages/zuraffa) framework as part
of the zuraffa-native package family (EPIC #214).

## Packages

| Package | Description |
| --- | --- |
| [`packages/zuraffa_wasm`](packages/zuraffa_wasm/) | App-facing package: `WasmModule`, `WasmService`, platform selection, API golden |
| [`packages/zuraffa_wasm_platform_interface`](packages/zuraffa_wasm_platform_interface/) | Platform contract (`ZuraffaWasmPlatform`), channel envelope with mid-flight cancellation, real isolate-isolated WASM runtime |
| [`packages/zuraffa_wasm_android`](packages/zuraffa_wasm_android/) | Android adapter (typed taxonomy over the injected channel) |
| [`packages/zuraffa_wasm_ios`](packages/zuraffa_wasm_ios/) | iOS adapter (typed taxonomy over the injected channel) |
| [`packages/zuraffa_wasm_macos`](packages/zuraffa_wasm_macos/) | macOS adapter (typed taxonomy over the injected channel) |

The repository is one Dart pub workspace: `dart pub get` at the root resolves
every member together (no path overrides), and every package shares the
lockstep `8.0.0-dev.*` version.

```sh
dart pub get
dart run zuraffa_ci:zci workspace all --test-concurrency 2  # the workspace suite: format, analyze, test per member (Flutter members run under flutter test)
dart analyze --fatal-infos
```

Publish from each package directory (`packages/<name>`); the federated
siblings depend on each other via hosted dependencies — see
[`PUBLISH.md`](PUBLISH.md) and `scripts/` for the publish pipeline.

See [`specs/`](specs/) for the spec-driven development records.

Repository: https://github.com/arrrrny/zuraffa_wasm
