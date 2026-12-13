# Erosion 1.0: iPhone13,2 On-Device Observation

Date: 2026-12-13

## Device and environment

- Device identifier reported by Erosion: iPhone13,2.
- iOS version reported by Erosion: 27.0.
- Previously recorded build for this device: 24A5355q.
- Erosion version: 1.0 (Release).
- App Group reported by Erosion: `group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY`.

## User-provided runtime log

The user supplied the following output (UUIDs and paths preserved as reported):

```text
[*] Erosion v1.0 (Release)
[*] Running on iOS 27.0, iPhone13,2
(wq) Using app group: group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY
(fs) trying to get container hashes with inode 100000...
(fs) pathleaking /var/mobile/Containers/Data/Application, max 100000
(fs) got 214 paths via pathleak
(fs) got match for com.apple.mobilephone: /var/mobile/Containers/Data/Application/7F68DC3F-C5E9-4787-9F66-FD137FE30668
(fs) got match for com.apple.PosterBoard: /var/mobile/Containers/Data/Application/667462D3-8B0F-499C-97D6-CCC909F251B7
(fs) pathleaking /var/mobile/Containers/Data/Application, max 100000
(fs) got 214 paths via pathleak
(fs) got match for com.apple.mobilephone: /var/mobile/Containers/Data/Application/7F68DC3F-C5E9-4787-9F66-FD137FE30668
(fs) got match for com.apple.PosterBoard: /var/mobile/Containers/Data/Application/667462D3-8B0F-499C-97D6-CCC909F251B7
(fs) pathleaking /var/mobile/Containers/Data/Application, max 7500000
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
```

## Follow-up runtime log: higher-range scans

The user subsequently reported:

```text
[*] Erosion v1.0 (Release)
[*] Running on iOS 27.0, iPhone13,2
(wq) Using app group: group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
(fs) pathleaking /var/containers/Shared/SystemGroup, max 7500000
(fs) pathleaking /var/containers/Shared/SystemGroup, max 7500000
(fs) got 17 paths via pathleak
(fs) got 17 paths via pathleak
(fs) got 35 paths via pathleak
(fs) got 35 paths via pathleak
```

Interpretation limited to the supplied output:
- The InternalDaemon scan was started twice; no returned-path count for that namespace is shown.
- The Shared/SystemGroup scan returned counts of 17 and 35 paths in repeated output.
- The repeated lines may reflect repeated/parallel reporting; do not sum them as unique paths without inspecting the app's output semantics.
- This is path enumeration evidence only, not proof that those paths can be opened, read, or modified.

## What this establishes

- Erosion launched and reported the expected iOS version and device identifier.
- Its path-leak routine returned 214 paths in the Application container namespace.
- It reported matches for the Phone and PosterBoard container paths.
- It repeated the Application scan and then began higher-range scans for Application and InternalDaemon.

## What this does not establish

- The final two log lines only show that scans were started. They do not show that the higher-range scans completed or returned paths.
- No successful InternalDaemon match is present in the supplied log.
- This is not evidence of root, kernel read/write, persistence, arbitrary system-file access, or a full jailbreak.
- The observation is user-supplied and has not been independently reproduced by this repository.

## Next safe validation

1. In Erosion Settings, follow the official README's documented troubleshooting for missing PosterBoard/Dialer container hashes: raise Container Fetching Intensity and use the in-app re-fetch action.
2. Record whether PosterBoard and Dialer controls become enabled and whether the app's own file browser can list the already-discovered containers.
3. Keep testing to Erosion's documented UI and non-destructive read-only inspection. Do not edit/delete system files, access other apps' private data, or attempt persistence/root escalation on the primary phone.
4. If re-fetch still ends without additional matches, capture the complete log and stop rather than repeatedly increasing settings blindly.

## Upstream references

- Erosion README: https://github.com/jailbreakdotparty/Erosion/blob/main/README.md
- Official FAQ says greyed-out PosterBoard/Dialer tools mean required container hashes were not found; raise Container Fetching Intensity in Settings and re-fetch.
