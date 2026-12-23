# Quality Assurance and Test Plan

**Project:** Ticket QR Code Generator Worker
**Ticket ID:** ENG-139055
**Testing Framework:** Jest or Vitest, proposed (`DEC-09`)
**Database Test Harness:** Disposable real PostgreSQL instance matching target version (not SQLite/in-memory mocks)
**Status:** Tests planned, not executed

## Database Testing

| ID | Scenario | Expected Result |
|---|---|---|
| DB-01 | Insert valid related records | Records accepted |
| DB-02 | Insert invalid foreign key | Database rejects record |
| DB-03 | Insert duplicate QR job | Duplicate rejected |
| DB-04 | Insert duplicate or invalid QR digest | Record rejected |
| DB-05 | Invalid job state or retry count | Constraint violation |
| DB-06 | Processing job without lease | Record rejected |
| DB-07 | Terminal job without finish time | Record rejected |
| DB-08 | Event with `ends_at <= starts_at` | Record rejected |
| DB-09 | Whitespace-only or untrimmed `external_ref`, `image_object_key`, `last_error_code`, `actor_ref`, `error_code`, or unsafe object key (`/` or `..`) | Record rejected |
| DB-10 | `processing`/`succeeded` job with `attempt_count = 0`, `updated_at < created_at`, or `finished_at < created_at` | Record rejected |
| DB-11 | `audit_events` mismatched `action`/`result`/`error_code` and nullable `ticket_id` on invalid verification | Constraint enforced; valid nullable audit accepted |
| DB-12 | Delete `event` with `tickets` or `ticket` with `qr_jobs`/`audit_events` | Deletion restricted (`ON DELETE RESTRICT`) |
| DB-13 | `qr_codes` row referencing a non-`succeeded` job | Verified via DB constraint (if `DEC-08` chooses DB-level) or integration test |
| DB-14 | `EXPLAIN` plan check on queue claim, lease recovery, and `GET /v1/qr-jobs` pagination | Expected indexes used (`idx_jobs_queue`, `idx_jobs_lease`, `idx_jobs_list_*`) |

## API Testing

| ID | Scenario | Expected Result |
|---|---|---|
| API-01 | Valid generation request | HTTP 202 |
| API-02 | Duplicate or concurrent request | Existing job returned |
| API-03 | Invalid ticket ID | HTTP 400 |
| API-04 | Missing or inaccessible ticket | HTTP 404 |
| API-05 | Expired or cancelled ticket | HTTP 409 |
| API-06 | Retrieve generated QR image | Valid PNG response |
| API-07 | Verify valid and invalid token | Correct verification result |
| API-08 | Empty job list | Empty array returned |
| API-09 | Duplicate `POST /qr-jobs` across `queued`/`processing`/`succeeded`/`failed` | `202` (`queued`/`processing`), `200` (`succeeded`), `409` (`failed`/ineligible; confirm `DEC-01`/`DEC-12`) |
| API-10 | Missing or unauthorized `ticketId`/`jobId` vs ineligible state | `404` returned before `409` (no existence enumeration) |
| API-11 | `GET /v1/qr-jobs` pagination, `status`/`eventId`/`ticketId` filters, `limit` boundaries (`0`, `1`, `100`, `101`), bad cursor | Valid cursor paging; invalid inputs return `400` |
| API-12 | Unexpected fields/non-empty body, oversized JSON, non-JSON `Content-Type`, non-canonical/padded base64url token | `400` (or `415` for unsupported media type) |
| API-13 | `POST /v1/qr-verifications` against ended event (and wrong `eventId` if `DEC-04` adopted) | Returns `valid: false, ticketId: null`; valid ticket remains unredeemed |
| API-14 | `429`/`503` responses, `X-Request-Id`, `Cache-Control: no-store`, `X-Content-Type-Options: nosniff` | Required headers present and object key never exposed |

## Worker Testing

| ID | Scenario | Expected Result |
|---|---|---|
| JOB-01 | Successful generation | QR record and successful job committed |
| JOB-02 | Temporary processing failure | Safe retry scheduled |
| JOB-03 | Permanent failure or retry limit reached | Job marked failed |
| JOB-04 | Worker crash or expired lease | Job recovered safely |
| JOB-05 | Storage success but database failure | Safe retry and orphan cleanup (strategy pending `DEC-06`) |
| JOB-06 | Concurrent workers claiming queued jobs (`FOR UPDATE SKIP LOCKED`) | No job is double-claimed |
| JOB-07 | Stale worker with expired `lease_token` attempts completion | Update rejected; new owner unaffected |
| JOB-08 | Lease expires on final attempt (`attempt_count = max_attempts`) | Transitions directly to `failed` (never back to `queued`) |
| JOB-09 | Ticket cancelled after queueing and during processing | Transitions to `failed`; deadlock-free canonical lock order (`tickets` before `qr_jobs`) |
| JOB-10 | Temporary failure retry backoff | `available_at` updated per approved bounded backoff (`DEC-09`) |

## Security Testing

| ID | Scenario | Expected Result |
|---|---|---|
| SEC-01 | Unauthorized access | Request rejected |
| SEC-02 | XSS or SQL injection attempt | No malicious execution |
| SEC-03 | Inspect system logs | No sensitive information exposed |
| SEC-04 | Cross-event horizontal privilege escalation (IDOR) across all 5 endpoints | Unauthorized access rejected without leaking existence |
| SEC-05 | Security headers (`HSTS`, `CSP`, `nosniff`, `Referrer-Policy`) and CSRF (if cookies per `DEC-05`) | Headers present; CSRF enforced when applicable |
| SEC-06 | Inspect DB `qr_codes`, API errors, logs, and analytics | Raw QR token never persisted or leaked |

## User Acceptance Testing

| ID | Scenario | Expected Result |
|---|---|---|
| UI-01 | Empty records | No data found message |
| UI-02 | Slow connectivity | Loading indicator displayed |
| UI-03 | Offline connection | Retry and error feedback |
| UI-04 | Invalid input | Accessible validation errors |
| UI-05 | Keyboard and screen reader access | Accessible navigation |
| UI-06 | Lighthouse accessibility audit | Target score 100 |
| UI-07 | Primary action completed | Simulated analytics event |
| UI-08 | Design system review | Corporate monochromatic styling |
| UI-09 | Manual WCAG 2.2 AA check (contrast `>= 4.5:1` / `>= 3:1`, non-color status badges, QR `alt` text, 200%–400% zoom reflow, `prefers-reduced-motion`) | Passes manual accessibility review (pending UI scope `DEC-10`) |

## Test-Driven Development Workflow

1. Obtain architecture approval.
2. Provide acceptance criteria to Antigravity AI.
3. Generate automated Jest or Vitest tests before implementation.
4. Execute the initial test suite.
5. Record actual failing tests.
6. Implement approved application features.
7. Execute automated tests again.
8. Refactor and resolve verified issues.
9. Verify happy and unhappy paths.
10. Record actual testing results.

## Current Architecture Checklist

- [x] Project overview documented.
- [x] Database schema proposed.
- [x] Entity relationships documented.
- [x] API contracts outlined.
- [x] Error handling planned.
- [x] Security requirements documented.
- [x] Accessibility requirements documented.
- [x] Test cases defined.
- [ ] Architecture approved.
- [ ] Automated tests executed.
- [ ] Application implemented.
- [ ] Deployment completed.

## Definition of Done

After implementation approval:

- All automated tests pass.
- No critical runtime errors.
- Zero ESLint warnings (once runtime/tooling approved per `DEC-09`).
- Happy and unhappy paths verified.
- Security and accessibility verified.
- PROMPTS.md contains actual AI prompt history.
- No hardcoded credentials.
- GitHub repository and approved deployment submitted.

## Conclusion

This test plan defines the validation strategy for the proposed Ticket QR Code Generator Worker.

Actual tests and deployment remain pending implementation approval.

No test results are claimed during architectural planning.