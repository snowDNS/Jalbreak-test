# AppState Lifecycle Harness

This Swift Package tests resource-ownership bookkeeping with an injected mock.

It covers:
- app-owned resources that should not acquire an external security scope;
- document-picker resources whose successful starts must be paired with one stop;
- failed starts that must not be registered or stopped;
- duplicate registration and idempotent removal/clear behavior.

## Important boundary

The harness does **not** call `sandbox_extension_consume`, issue or activate sandbox tokens, invoke private iOS APIs, inspect other apps' containers, or attempt a sandbox bypass. The mock records method calls only. Passing these tests validates this isolated bookkeeping model; it does not reproduce or prove runtime behavior of the archived BlobSwap app.

Run locally with Swift 5.9 or later:

```sh
swift test
```

GitHub Actions runs the same test suite on macOS.
