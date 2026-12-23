# REST API Contracts

**Project:** Ticket QR Code Generator Worker  
**Ticket ID:** ENG-139055  
**Version:** v1  
**Status:** Architectural Proposal

## Endpoint Summary

| HTTP Method | Endpoint | Purpose |
|---|---|---|
| POST | /v1/tickets/{ticketId}/qr-jobs | Request QR generation |
| GET | /v1/qr-jobs/{jobId} | Retrieve job status |
| GET | /v1/qr-jobs | List generation jobs |
| GET | /v1/tickets/{ticketId}/qr | Retrieve QR image |
| POST | /v1/qr-verifications | Verify QR token |

## 1. Request QR Generation

Method:

POST

Endpoint:

/v1/tickets/{ticketId}/qr-jobs

Request body: None (non-empty request bodies return HTTP 400).

The ticket must exist, be authorized for the caller, be `issued`, and not be expired (and its parent event must not have ended).

### Success Response

HTTP 202 Accepted

`Cache-Control: no-store`

```json
{
    "jobId": "b91f8ee8-a743-4ac1-b0e8-9527bba5db9a",
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302",
    "status": "queued",
    "attemptCount": 0,
    "maxAttempts": 3,
    "qrUrl": null,
    "lastErrorCode": null,
    "createdAt": "2026-12-23T06:00:00Z",
    "updatedAt": "2026-12-23T06:00:00Z",
    "finishedAt": null
}
```

Check order to prevent enumeration: (1) authenticate (`401`), (2) validate UUID (`400`), (3) verify existence and event authorization (`404`), (4) verify ticket eligibility and job state (`409`).

Repeated requests for an existing `queued` or `processing` job return HTTP 202 with the existing job without duplicate generation.

A previously succeeded job returns HTTP 200 (default safe rule if the ticket is now cancelled/expired: HTTP 409; confirm precedence in `DEC-01`/`DEC-12`).

An ineligible ticket or terminal failed job returns HTTP 409.

`[PENDING APPROVAL: DEC-01]` Operator retry after terminal failure or QR token rotation endpoint is pending approval.

`[PENDING APPROVAL: DEC-03]` Confirm whether duplicate idempotent requests suppress or record an additional `generation_requested` audit event.

## 2. Retrieve Job Status

Method:

GET

Endpoint:

/v1/qr-jobs/{jobId}

### Success Response

HTTP 200 OK

`Cache-Control: no-store`

```json
{
    "jobId": "b91f8ee8-a743-4ac1-b0e8-9527bba5db9a",
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302",
    "status": "succeeded",
    "attemptCount": 1,
    "maxAttempts": 3,
    "qrUrl": "/v1/tickets/2276b5ca-96d8-49d5-91bf-5d620a1aa302/qr",
    "lastErrorCode": null,
    "createdAt": "2026-12-23T06:00:00Z",
    "updatedAt": "2026-12-23T06:00:05Z",
    "finishedAt": "2026-12-23T06:00:05Z"
}
```

### Failed Job Response Example

HTTP 200 OK

```json
{
    "jobId": "b91f8ee8-a743-4ac1-b0e8-9527bba5db9a",
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302",
    "status": "failed",
    "attemptCount": 3,
    "maxAttempts": 3,
    "qrUrl": null,
    "lastErrorCode": "STORAGE_UNAVAILABLE",
    "createdAt": "2026-12-23T06:00:00Z",
    "updatedAt": "2026-12-23T06:05:12Z",
    "finishedAt": "2026-12-23T06:05:12Z"
}
```

Supported job statuses:

- queued
- processing
- succeeded
- failed

Missing or unauthorized `jobId` returns HTTP 404. Malformed `jobId` returns HTTP 400.

Failed jobs return a safe `lastErrorCode` from an allowlisted catalog (e.g., `TICKET_CANCELLED`, `TICKET_EXPIRED`, `STORAGE_UNAVAILABLE`, `MAX_ATTEMPTS_EXCEEDED`, `INTERNAL_ERROR`).

Clients should poll with bounded backoff while `status` is `queued` or `processing` and pause polling when offline (exact interval pending `DEC-09`).

## 3. List Generation Jobs

Method:

GET

Endpoint:

/v1/qr-jobs

### Query Parameters

| Parameter | Description |
|---|---|
| status | Optional job status (`queued`, `processing`, `succeeded`, `failed`) |
| eventId | Optional UUID filter (restricted to authorized events) |
| ticketId | Optional UUID filter (restricted to authorized events) |
| limit | Integer, default 20, minimum 1, maximum 100 |
| cursor | Opaque keyset pagination cursor (HTTP 400 if malformed/invalid) |

### Response

HTTP 200 OK

`Cache-Control: no-store`

```json
{
    "items": [],
    "nextCursor": null
}
```

- Sort order: `createdAt DESC, id DESC` (supported by `idx_jobs_list_created` and `idx_jobs_list_status_created`).
- Each element in `items` uses the same job object schema as `GET /v1/qr-jobs/{jobId}`.
- Reject unknown query parameters, invalid `status`, malformed UUID filters, invalid `cursor`, or out-of-range `limit` with HTTP 400.

If the result is empty, the future interface should display:

No data found.

Only authorized jobs are returned.

## 4. Retrieve Generated QR Image

Method:

GET

Endpoint:

/v1/tickets/{ticketId}/qr

### Success Response

HTTP 200 OK

Content-Type: image/png

Cache-Control: no-store

X-Content-Type-Options: nosniff

Content-Disposition: inline

The service retrieves the image from private storage.

The storage object key is never exposed to any external API client.

Check order to prevent enumeration: (1) authenticate (`401`), (2) validate UUID (`400`), (3) verify existence and event authorization (`404` for missing or inaccessible), (4) verify ticket eligibility and job readiness (`409`).

Transient private-storage failures return HTTP 503 with `Retry-After`. If a `qr_codes` record exists but the storage object is missing, log an operational alert and return HTTP 500.

`[PENDING APPROVAL: DEC-03]` Confirm whether QR image retrieval must emit a `qr_retrieved` audit event.

## 5. Verify QR Code

Method:

POST

Endpoint:

/v1/qr-verifications

### Request Body

```json
{
    "token": "<opaque-base64url-token>"
}
```

The proposed QR token contains 32 cryptographically random bytes encoded using unpadded base64url (exactly 43 characters matching `^[A-Za-z0-9_-]{43}$`).

The server validates canonical encoding (decoding to 32 bytes and re-encoding to the exact input string so unused trailing padding bits must be zero), then calculates its SHA-256 digest.

The server verifies:

- Token digest.
- Event authorization.
- Ticket existence.
- Ticket status (`issued`).
- Ticket expiration (`expires_at > now`).
- Parent event end time (`events.ends_at > now`).

`[PENDING APPROVAL: DEC-04]` Confirm whether an optional/required `eventId` parameter should be accepted to scope gate scanners to a single event, and whether one-time redemption is planned for a future phase.

### Valid Response

HTTP 200 OK

`Cache-Control: no-store`

```json
{
    "valid": true,
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302"
}
```

### Invalid Response

HTTP 200 OK

`Cache-Control: no-store`

```json
{
    "valid": false,
    "ticketId": null
}
```

Failure reasons are intentionally omitted on invalid responses to prevent ticket state or existence oracle leaks.

Malformed inputs return HTTP 400. Apply strict rate limiting to prevent `audit_events` write amplification from invalid token probes.

This endpoint verifies a ticket without redeeming it (ticket state is read-only; an `audit_events` record is still written).

## Standard Error Response

```json
{
    "error": {
        "code": "INVALID_INPUT",
        "message": "Check the highlighted fields.",
        "requestId": "9a1c3f4e-2b5d-4c8a-9e1f-0a2b3c4d5e6f",
        "fields": {
            "ticketId": "A valid UUID is required."
        }
    }
}
```

- `requestId` is echoed in the `X-Request-Id` response header for support tracing without exposing stack traces.
- `fields` is optional when there is no field-specific validation error.
- Standard API error codes should map cleanly to HTTP status codes (`INVALID_INPUT` → 400, `UNAUTHORIZED` → 401, `FORBIDDEN` → 403, `NOT_FOUND` → 404, `STATE_CONFLICT` → 409, `UNSUPPORTED_MEDIA_TYPE` → 415, `RATE_LIMITED` → 429, `INTERNAL_ERROR` → 500, `SERVICE_UNAVAILABLE` → 503).

## HTTP Status Codes

| Code | Meaning |
|---|---|
| 200 | Successful request |
| 202 | Background request accepted |
| 400 | Invalid input |
| 401 | Authentication required |
| 403 | Forbidden action |
| 404 | Resource not found (or inaccessible to prevent enumeration) |
| 409 | Job or ticket state conflict |
| 415 | Unsupported media type (JSON required for request bodies) |
| 429 | Rate limit exceeded (`Retry-After` header required) |
| 500 | Internal server error |
| 503 | Temporary service unavailable (`Retry-After` header required) |

## Validation and Security

- Authenticate all requests (`[PENDING APPROVAL: DEC-05]` confirm JWT Bearer vs cookie session + CSRF protection).
- Authorize access by event.
- Validate UUID format.
- Reject unexpected request fields and non-empty bodies on bodyless endpoints.
- Enforce concrete request size limits (proposed default: 4 KB for JSON endpoints; confirm with `DEC-09`).
- Use parameterized SQL queries.
- Apply context-appropriate output encoding.
- Encode only the opaque base64url token inside QR images (no URLs or query strings).
- Never log raw QR tokens or PII.
- Use HTTPS, rate limiting, and standard HTTP security headers (`Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `Content-Security-Policy`, `Referrer-Policy`).
- Never expose internal stack traces or storage object keys.
- `[PENDING APPROVAL: DEC-07]` Confirm upstream systems own `events`/`tickets` creation, updates, and cancellation (operational `/healthz` and `/readyz` probes are out of `/v1` public contracts).

## Connectivity Handling

- Show loading feedback during asynchronous operations.
- Prevent duplicate submissions while processing.
- Provide user-friendly offline messages.
- Retry requests safely.
- Pause status polling when offline.
- Confirm server success before updating the application state.

## Scope

These API contracts define the proposed architecture.

Actual API routes and worker implementation require approval.