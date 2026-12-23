# Entity Relationship Diagram

**Project:** Ticket QR Code Generator Worker  
**Ticket ID:** ENG-139055  
**Database:** Proposed PostgreSQL

---

## Database Relationship Diagram

```mermaid
erDiagram
    EVENTS ||--o{ TICKETS : contains
    TICKETS ||--o| QR_JOBS : requests
    QR_JOBS ||--o| QR_CODES : generates
    TICKETS o|--o{ AUDIT_EVENTS : records

    EVENTS {
        uuid id PK "NOT NULL"
        varchar_128 external_ref UK "NOT NULL, trimmed non-blank"
        timestamptz starts_at "NOT NULL"
        timestamptz ends_at "NOT NULL, > starts_at"
        timestamptz created_at "NOT NULL"
    }

    TICKETS {
        uuid id PK "NOT NULL"
        uuid event_id FK "NOT NULL, ON DELETE RESTRICT"
        varchar_128 external_ref UK "NOT NULL, trimmed non-blank"
        varchar_12 status "NOT NULL (issued|cancelled)"
        timestamptz expires_at "NOT NULL"
        timestamptz created_at "NOT NULL"
        timestamptz updated_at "NOT NULL, >= created_at"
    }

    QR_JOBS {
        uuid id PK "NOT NULL"
        uuid ticket_id FK,UK "NOT NULL, ON DELETE RESTRICT"
        varchar_12 status "NOT NULL (queued|processing|succeeded|failed)"
        int attempt_count "NOT NULL, 0..max_attempts (>=1 when processing/succeeded)"
        int max_attempts "NOT NULL, 1..10"
        timestamptz available_at "NOT NULL"
        uuid lease_token "NULLABLE, required iff processing"
        timestamptz lease_expires_at "NULLABLE, required iff processing"
        varchar_64 last_error_code "NULLABLE, required when failed, trimmed non-blank"
        timestamptz finished_at "NULLABLE, required iff succeeded/failed, >= created_at"
        timestamptz created_at "NOT NULL"
        timestamptz updated_at "NOT NULL, >= created_at"
    }

    QR_CODES {
        uuid ticket_id PK,FK "NOT NULL, ON DELETE RESTRICT"
        bytea_32 token_digest UK "NOT NULL, 32 bytes SHA-256"
        varchar_255 image_object_key UK "NOT NULL, relative non-blank"
        timestamptz generated_at "NOT NULL"
    }

    AUDIT_EVENTS {
        bigint id PK "NOT NULL, identity"
        uuid ticket_id FK "NULLABLE, ON DELETE RESTRICT"
        varchar_128 actor_ref "NULLABLE, trimmed non-blank"
        varchar_40 action "NOT NULL"
        varchar_12 result "NOT NULL, coupled to action/error_code"
        varchar_64 error_code "NULLABLE, trimmed non-blank"
        timestamptz created_at "NOT NULL"
    }
```

## Database Relationships

| Parent Entity | Related Entity | Cardinality |
|---|---|---|
| Events | Tickets | One-to-Zero-or-Many |
| Tickets | QR Jobs | One-to-Zero-or-One |
| QR Jobs | QR Codes | One-to-Zero-or-One |
| Tickets | Audit Events | Zero-or-One-to-Zero-or-Many |

An audit record may have no associated ticket when verification cannot identify a valid ticket.

## Entity Responsibilities

### Events

Stores external event references and event schedules.

### Tickets

Stores ticket references, event relationships, ticket status and expiration.

### QR Jobs

Stores generation requests, background processing status, worker leases and retry information.

### QR Codes

Stores unique token digests and private QR image references.

### Audit Events

Records generation requests, successful operations, failures and verification outcomes.

## Worker State Diagram

```mermaid
stateDiagram-v2
    [*] --> queued

    queued --> processing: Worker claims job (attempt_count + 1)

    processing --> succeeded: Eligibility re-checked, QR stored and committed

    processing --> queued: Temporary failure or expired lease [attempt_count < max_attempts]

    processing --> failed: Permanent error, max retries reached [attempt_count = max_attempts], or ticket no longer eligible

    queued --> failed: Ticket no longer eligible

    succeeded --> [*]

    failed --> [*]
```

## Database Key Definitions

- PK: Primary Key
- FK: Foreign Key
- UK: Unique Key

## Data Integrity

- Foreign keys (`ON DELETE RESTRICT`) prevent orphan database records; private-storage orphan cleanup strategy requires client approval (`DEC-06`).
- Unique constraints prevent duplicate QR jobs (pending confirmation in `DEC-01`).
- Token digest uniqueness prevents duplicate tokens.
- Check constraints validate supported states, non-blank trimmed identifiers/codes, `attempt_count >= 1` for `processing`/`succeeded`, timestamp ordering, and `audit_events` `action`/`result`/`error_code` coupling.
- Transactions maintain consistent state; `qr_jobs.status = 'succeeded'` to `qr_codes` coupling is currently application-enforced (DB-level enforcement pending `DEC-08`).
- Indexes support event eligibility lookups (`idx_tickets_event_status_expires`), worker claiming (`idx_jobs_queue`), lease recovery (`idx_jobs_lease`), job list pagination (`idx_jobs_list_created`, `idx_jobs_list_status_created`), and audit lookups (`idx_audit_ticket`, `idx_audit_created`).
- Runtime roles should have `INSERT`-only access on `audit_events` to preserve append-only audit integrity.

## Transaction Rules

The future service must verify ticket eligibility (including parent event validity) and current worker lease ownership before marking a job as succeeded.

If a lease expires while `attempt_count = max_attempts`, lease recovery must transition the job directly to `failed` (never back to `queued`).

Use a canonical row-lock order across API and worker transactions (lock `tickets` before `qr_jobs`) to prevent deadlocks.

QR metadata and successful job state must be committed together.

A stale worker must not complete a job after losing its lease.

The service must update `updated_at` whenever a record changes on `tickets` and `qr_jobs` (DB trigger vs application enforcement pending `DEC-08`).

## Architecture Assumptions (Pending Approval)

- One QR generation job per ticket forever (`DEC-01` — confirm retry after failure / QR rotation).
- Global uniqueness on `tickets.external_ref` (`DEC-02` — confirm global vs per-event uniqueness).
- Audit action set covers 4 actions (`DEC-03` — confirm `qr_retrieved`, `job_retried`, `lease_recovered`, `ticket_cancelled`).
- Ticket verification is read-only with respect to ticket state (no redemption), while still writing an `audit_events` record (`DEC-04` — confirm future check-in/redemption and `eventId` gate scoping).
- Existing client identity management supplies authentication; event-level authorization is handled by the service (`DEC-05` — confirm JWT vs cookie/CSRF, encryption, retention, and no-PII boundary).
- Private object storage stores QR images; orphan cleanup strategy pending (`DEC-06`).
- Upstream systems own `events` and `tickets` creation, updates, and cancellation (`DEC-07`).
- Application transactions enforce `qr_jobs` ↔ `qr_codes` coupling and `updated_at` updates (`DEC-08`).
- Target PostgreSQL version, backend runtime, lease TTL, heartbeat/renewal policy, retry backoff formula, and scale/SLA targets remain pending (`DEC-09`).
- Ticket statuses in v1 are limited to `issued` and `cancelled` (`DEC-12`).
- Token digest algorithm is fixed to 32-byte SHA-256 without a version discriminator (`DEC-11`).