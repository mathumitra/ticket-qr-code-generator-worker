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
        uuid id PK
        string external_ref UK
        datetime starts_at
        datetime ends_at
        datetime created_at
    }

    TICKETS {
        uuid id PK
        uuid event_id FK
        string external_ref UK
        string status
        datetime expires_at
        datetime created_at
        datetime updated_at
    }

    QR_JOBS {
        uuid id PK
        uuid ticket_id FK,UK
        string status
        int attempt_count
        int max_attempts
        datetime available_at
        uuid lease_token
        datetime lease_expires_at
        string last_error_code
        datetime finished_at
        datetime created_at
        datetime updated_at
    }

    QR_CODES {
        uuid ticket_id PK,FK
        bytes token_digest UK
        string image_object_key UK
        datetime generated_at
    }

    AUDIT_EVENTS {
        bigint id PK
        uuid ticket_id FK
        string actor_ref
        string action
        string result
        string error_code
        datetime created_at
    }
```

## Database Relationships

| Parent Entity | Related Entity | Cardinality |
|---|---|---|
| Events | Tickets | One-to-Many |
| Tickets | QR Jobs | One-to-Zero-or-One |
| QR Jobs | QR Codes | One-to-Zero-or-One |
| Tickets | Audit Events | One-to-Many |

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

    queued --> processing: Worker claims job

    processing --> succeeded: Generation completed

    processing --> queued: Temporary failure or expired lease

    processing --> failed: Maximum retries or permanent error

    queued --> failed: Ticket no longer eligible

    succeeded --> [*]

    failed --> [*]
```

## Database Key Definitions

- PK: Primary Key
- FK: Foreign Key
- UK: Unique Key

## Data Integrity

- Foreign keys prevent orphan records.
- Unique constraints prevent duplicate QR jobs.
- Token digest uniqueness prevents duplicate tokens.
- Check constraints validate supported states and retry limits.
- Transactions maintain consistent state.
- Indexes improve database lookup performance.

## Transaction Rules

The future service must verify ticket eligibility and current worker lease ownership before marking a job as succeeded.

QR metadata and successful job state must be committed together.

A stale worker must not complete a job after losing its lease.

The service must update updated_at whenever a record changes.

## Architecture Assumptions

- One QR generation job per ticket.
- One generated QR record per successful job.
- Existing client identity management supplies authentication.
- Event-level authorization is handled by the service.
- Ticket verification is read-only.
- Private object storage stores QR images.