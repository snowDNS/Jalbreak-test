# iPhone-Only Feasibility: AirLift

Date: 2026-12-13

## Decision

**AirLift cannot be run as-is from an iPhone-only setup (iPhone + a-Shell + internet).** A truthful iPhone-only port is not currently supported by the published implementation. Do not spend time wrapping the existing Python entry point in a-Shell or presenting a mock success screen.

## Source-confirmed dependencies

The upstream project describes a paired Mac with Python 3 and Xcode, and its cleanroom instructions explicitly require pairing the iPhone with that Mac and connecting it over USB:

- Upstream cleanroom README: https://github.com/0xjohnnydev/airlift/blob/main/cleanroom/README.md
- Upstream host implementation: https://github.com/0xjohnnydev/airlift/blob/main/Sources/airtraffic_host.m
- Upstream device helper: https://github.com/0xjohnnydev/airlift/blob/main/Sources/device_helper.m
- Upstream Python orchestrator: https://github.com/0xjohnnydev/airlift/blob/main/airlift.py

The host side uses macOS-only Apple device frameworks and private AirTraffic host interfaces. The device helper establishes a paired device session, opens AFC, stages the archive through `com.apple.streaming_zip_conduit`, and performs device-side bookkeeping. The Python script orchestrates preflight, staging, AirTraffic sync, read-back verification, and cleanup.

The cleanroom README states that archive upload and AFC read-back use a direct device connection. It also documents a Mac + Python 3 + Xcode build/run requirement. This is not a self-contained iOS Python program.

## Why a-Shell is not a drop-in host

- a-Shell runs on iOS; it does not provide macOS `MobileDevice.framework`, `AirTrafficHost.framework`, Xcode command-line tools, or the upstream native helper binaries.
- A GitHub Actions macOS runner can compile host binaries, but it does not create a USB connection to the user's iPhone.
- A cloud Mac would still need a valid pairing relationship and a transport path to the physical phone. With no Mac/PC available to establish pairing or provide USB-over-IP, this does not solve the user's current setup.
- A wrapper, downloaded binary, or terminal script cannot replace those missing host services.

## Compatibility caveats

The upstream cleanroom README documents iOS 27.0 build `24A437` and an iPhone 18 Pro (`iPhone19,2`) as its tested configuration. Do not generalize that result to other builds or devices.

Upstream issue tracker entries report:
- iOS 27.2 build `24B119`: ATAirlock reportedly materializes the symlink into a directory and the escape no longer works.
- iOS 27.0 build `24A437`: a report says `streaming_zip_conduit` is entitlement-gated and the PoC cannot stage on that configuration.

These are upstream issue reports, not independently reproduced results in this repository. They make build-specific verification essential.

## Decision for this project

1. Do not create an iPhone-only AirLift launcher that cannot perform the native host operations.
2. Keep the upstream AirLift source and this repository's archived BlobSwap source unchanged.
3. Record the exact iOS version, build, and hardware identifier before selecting any new research lead.
4. For a strict iPhone-only workflow, prioritize research whose vulnerable entry point and proof-of-concept can genuinely execute on-device without a paired desktop host.
5. Treat AirLift as unavailable for the current hardware setup unless a real paired host/transport becomes available.

## Evidence standard

A run is not successful because a script starts. Any claimed reproduction must include the actual device/build identity, operation result, byte-for-byte read-back (where applicable), and cleanup result. A test that cannot reach the required Apple host services must report an explicit unsupported-environment result.
