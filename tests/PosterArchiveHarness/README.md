# Poster Archive Harness

This package validates archive metadata against explicit resource and path budgets using ZIPFoundation 0.9.21, the version pinned by the archived project.

## Coverage

- Inspects real, synthetic ZIP files created inside a temporary test directory.
- Rejects archives above the configured entry-count limit.
- Rejects individual entries and aggregate expanded content above configured byte limits.
- Rejects absolute paths, parent traversal components, duplicate paths, and symbolic links.
- Confirms that a small, ordinary synthetic archive is accepted.

The default example policy is deliberately conservative and is a test policy, not a claim about the archived app's actual production limits. The harness does not modify the archived app or access PosterBoard/system containers.

## Important boundary

These tests exercise a standalone validation component against synthetic archives owned by the test process. They do not attempt sandbox escape, privilege escalation, cross-app access, code execution, or modification of system data. Passing the tests does not establish that the archived BlobSwap import path is exploitable or that the proposed guard has been integrated into that app.

## Run

```sh
swift test
```

GitHub Actions runs the suite on macOS with the same Swift Package command.
