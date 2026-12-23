\# REST API Contracts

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

Request body: None.

The ticket must exist, be issued and not expired.

### Success Response

HTTP 202 Accepted

```json
{
    "jobId": "b91f8ee8-a743-4ac1-b0e8-9527bba5db9a",
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302",
    "status": "queued",
    "attemptCount": 0,
    "maxAttempts": 3,
    "qrUrl": null
}
```

Repeated requests return the existing job without duplicate generation.

A previously succeeded job returns HTTP 200.

An ineligible ticket or terminal failed job returns HTTP 409.

## 2. Retrieve Job Status

Method:

GET

Endpoint:

/v1/qr-jobs/{jobId}

### Success Response

HTTP 200 OK

```json
{
    "jobId": "b91f8ee8-a743-4ac1-b0e8-9527bba5db9a",
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302",
    "status": "succeeded",
    "attemptCount": 1,
    "maxAttempts": 3,
    "qrUrl": "/v1/tickets/2276b5ca-96d8-49d5-91bf-5d620a1aa302/qr"
}
```

Supported job statuses:

- queued
- processing
- succeeded
- failed

Failed jobs return a safe error code.

## 3. List Generation Jobs

Method:

GET

Endpoint:

/v1/qr-jobs

### Query Parameters

| Parameter | Description |
|---|---|
| status | Optional job status |
| limit | Default 20, maximum 100 |
| cursor | Pagination cursor |

### Response

HTTP 200 OK

```json
{
    "items": [],
    "nextCursor": null
}
```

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

The service retrieves the image from private storage.

The storage object key is never exposed to unauthorized users.

Return HTTP 409 when the QR image is not ready or the ticket is ineligible.

Return HTTP 404 when the resource is missing or inaccessible.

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

The proposed QR token contains 32 cryptographically random bytes encoded using unpadded base64url.

The server decodes the token and calculates its SHA-256 digest.

The server verifies:

- Token digest.
- Event authorization.
- Ticket existence.
- Ticket status.
- Ticket expiration.

### Valid Response

HTTP 200 OK

```json
{
    "valid": true,
    "ticketId": "2276b5ca-96d8-49d5-91bf-5d620a1aa302"
}
```

### Invalid Response

HTTP 200 OK

```json
{
    "valid": false,
    "ticketId": null
}
```

Malformed inputs return HTTP 400.

This endpoint verifies a ticket without redeeming it.

## Standard Error Response

```json
{
    "error": {
        "code": "INVALID_INPUT",
        "message": "Check the highlighted fields.",
        "fields": {
            "ticketId": "A valid UUID is required."
        }
    }
}
```

## HTTP Status Codes

| Code | Meaning |
|---|---|
| 200 | Successful request |
| 202 | Background request accepted |
| 400 | Invalid input |
| 401 | Authentication required |
| 403 | Forbidden action |
| 404 | Resource not found |
| 409 | Job or ticket state conflict |
| 429 | Rate limit exceeded |
| 500 | Internal server error |
| 503 | Temporary service unavailable |

## Validation and Security

- Authenticate all requests.
- Authorize access by event.
- Validate UUID format.
- Reject unexpected request fields.
- Enforce request size limits.
- Use parameterized SQL queries.
- Apply context-appropriate output encoding.
- Never log raw QR tokens.
- Use HTTPS and rate limiting.
- Never expose internal stack traces.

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