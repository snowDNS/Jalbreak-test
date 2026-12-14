# Entitlement helper — Core Foundation ownership review

Date: 2026-12-13  
Repository: `snowDNS/Jalbreak-test`  
Reviewed source snapshot: `blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b`  
File: `blobswap/exploit/utils.h`

## Scope

Static ownership review of the archived entitlement helper only. No entitlement was queried on a device, no private service was invoked, and the archived source was not modified.

## ENT-01 — `SecTaskRef` is not released

**Status:** Source-confirmed Core Foundation ownership leak.  
**Priority:** Low; repeated-call impact depends on call frequency.

The helper obtains a task object using `SecTaskCreateFromSelf(NULL)`. This Create-rule API returns an owned object. The function releases the copied entitlement value on the normal non-null path, but it does not release the task object:

- If task creation fails, it returns false (no object to release).
- If entitlement lookup returns null, it returns false without releasing the task.
- If lookup succeeds, it evaluates the value, releases the copied value, then returns without releasing the task.

The helper is called as a utility for checking an entitlement. The leak is independent of whether the entitlement is present.

**Impact:** each successful task creation can leave one retained Core Foundation object unreleased for the process lifetime. The source does not establish a privilege escalation, memory corruption, or sandbox boundary change.

**Safe remediation direction:** use a single cleanup path or scoped ownership so the task is released on every path after successful creation. Keep the existing release of the copied entitlement value. Add a small ownership-focused test or static assertion where feasible; do not log entitlement contents.

## Verification boundary

| Claim | Evidence |
|---|---|
| Task object is created with Create-rule API | Source-confirmed |
| Task object is released | Not present in reviewed function |
| Copied entitlement value is released on success path | Source-confirmed |
| Device-level resource exhaustion | Not measured |
| Sandbox escape / privilege escalation / jailbreak | Not demonstrated |

This is a defensive resource-management finding only. It does not validate or improve the archived BlobSwap authorization path.
