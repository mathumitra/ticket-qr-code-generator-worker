# Ticket QR Code Generator Worker

**Ticket ID:** ENG-139055  
**Epic:** Core Infrastructure Overhaul  
**Priority:** P1 – High  
**Story Points:** 5  
**Developer:** Mathumitra M  
**Project Phase:** Database Schema – Capstone 1

---

## Project Overview

The Ticket QR Code Generator Worker is designed to replace manual ticket management processes with a secure and reliable digital QR code generation system.

The proposed architecture supports ticket validation, background processing, QR generation, error recovery and consistent database management.

## Engineering Objectives

- Generate unique QR codes for valid tickets.
- Prevent duplicate QR generation.
- Process generation requests asynchronously.
- Maintain reliable database records.
- Handle invalid inputs and network failures.
- Protect sensitive information.
- Support accessible user interactions.

## Proposed Technology Stack

| Technology | Purpose |
|---|---|
| PostgreSQL | Relational database |
| SQL | Database schema |
| Mermaid | ERD and architecture diagrams |
| REST API | API communication |
| Antigravity AI | AI-assisted engineering |
| Jest or Vitest | Future automated testing |
| Git and GitHub | Version control |

## System Architecture

```mermaid
flowchart TD
    A[Authorized Staff] --> B[REST API]
    B --> C[Ticket Validation]
    C --> D[PostgreSQL Database]
    D --> E[QR Job Queue]
    E --> F[Background Worker]
    F --> D
    F --> G[QR Code Generation]
    G --> H[Private Image Storage]
    F --> I[Job Status and Audit Records]
    I --> D
    B --> J[QR Status and Retrieval]
    J --> D
    J --> H
```

## Database Entities

| Entity | Responsibility |
|---|---|
| Events | Stores event information |
| Tickets | Stores ticket references and validity |
| QR Jobs | Manages background processing |
| QR Codes | Stores token digests and image references |
| Audit Events | Records operational activities |

## Worker Processing Lifecycle

1. An authorized user requests QR generation.
2. The system validates ticket eligibility.
3. The API creates or retrieves a unique generation job.
4. The worker claims the queued job using a database transaction and lease.
5. A secure random QR token is generated.
6. The QR image is saved in private storage.
7. QR metadata is stored in the database.
8. The job is marked as succeeded.
9. Authorized users retrieve the generated QR image.

## Error Handling

- Empty data: display "No data found".
- Invalid input: highlight incorrect fields with descriptive errors.
- Slow connectivity: display accessible loading indicators.
- Offline connection: provide safe retry options.
- Duplicate requests: return the existing generation job.
- Temporary worker errors: retry with bounded backoff.
- Permanent errors: mark the job as failed.
- Expired worker leases: recover the job safely.

## Non-Functional Requirements

### Accessibility

- Target WCAG 2.2 AA compliance (with manual keyboard and screen-reader testing, in addition to Lighthouse 100%).
- Semantic form labels and ARIA attributes (`aria-live` / `role="status"` / `role="alert"`, `aria-busy`, `aria-invalid`, `aria-describedby`).
- Keyboard navigation, visible focus indicators, and defined focus management on errors/completion.
- Screen reader support, including meaningful `alt` text for QR images (ticket reference and status — never the raw token) and non-visual workflow clarification (`DEC-10`).
- Accessible contrast ratios in the monochromatic palette (`>= 4.5:1` normal text, `>= 3:1` large text, controls, and focus indicators) and non-color state indicators (text labels + icons/shapes).
- Respect `prefers-reduced-motion`, 200%–400% zoom reflow, minimum touch/click target sizes, and a clear white quiet zone around QR codes for scanning.
- Accessible error and loading messages.

### Security

- Server-side input validation.
- Context-appropriate output encoding to prevent XSS.
- Parameterized SQL queries and least-privilege DB roles (`INSERT`-only on `audit_events`).
- Authentication and event-level authorization (`DEC-05`: confirm JWT vs cookie sessions + CSRF).
- HTTPS communication, PostgreSQL TLS (`sslmode=verify-full`), and standard HTTP security headers (`HSTS`, `CSP`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`).
- Cryptographically secure QR tokens (encode only the opaque token inside QR images).
- Private QR image storage with encryption at rest (SSE-KMS) and retention/deletion lifecycle (`DEC-05`, `DEC-06`).
- No hardcoded credentials or sensitive personal information in `external_ref`, `actor_ref`, logs, or analytics.

### Telemetry

The future implementation will simulate the following analytics event after a successful primary action (never include PII, ticket IDs, or QR tokens; confirm dev/demo gating per `DEC-10`):

[Analytics] User interacted with Ticket QR Code Generator Worker

### Design System

- Monochromatic corporate interface.
- Consistent visual hierarchy.
- Standard 16px and 32px spacing.
- Responsive and accessible layout.
- Approved corporate design tokens.

## Project Structure

```text
ticket-qr-code-generator-worker/
├── README.md
├── schema.sql
├── ERD.md
├── API-CONTRACTS.md
├── TEST-PLAN.md
└── PROMPTS.md
```

## Database Validation

After architecture approval, execute the schema against an existing disposable PostgreSQL database:

```bash
psql -v ON_ERROR_STOP=1 -d qr_architecture_test -f schema.sql
```

Do not execute the proposed schema against a production database.

## Development Status

This repository covers architectural planning, database schema design, ERD diagrams, API contracts and test planning.

Feature implementation and deployment are pending approval.

PostgreSQL, private image storage, retry limits and token verification policies are proposed architectural decisions.

## Open Client / Tech Lead Decisions Pending Approval

| ID | Priority | Decision Required | Current Assumption |
|---|---|---|---|
| DEC-01 | P0 | Operator retry after terminal `failed` job and QR token rotation/reissue | One job per ticket forever (`qr_jobs.ticket_id UNIQUE`) |
| DEC-02 | P0 | `tickets.external_ref` uniqueness scope | Globally unique across all events |
| DEC-03 | P1 | Additional audit actions (`qr_retrieved`, `job_retried`, `lease_recovered`, `ticket_cancelled`, duplicate-request logging) | Four core actions only |
| DEC-04 | P1 | Optional/required `eventId` gate scoping on verification and future redemption/check-in roadmap | No `eventId` filter; verification does not redeem |
| DEC-05 | P1 | Auth mechanism (JWT vs cookie/CSRF), SSE-KMS & PNG retention policy, no-PII boundary | Unspecified identity mechanism |
| DEC-06 | P1 | Orphan private-storage cleanup strategy | No cleanup queue table yet |
| DEC-07 | P2 | Upstream ownership of `events`/`tickets` lifecycle and schedule mutability (`events.updated_at`) | Upstream-owned; out of scope for `/v1` API |
| DEC-08 | P2 | App-enforced vs DB-enforced `qr_jobs.status = 'succeeded'` ↔ `qr_codes` coupling and `updated_at` triggers | Application transaction enforcement |
| DEC-09 | P2 | Target PostgreSQL version, backend runtime, test runner (`Jest` vs `Vitest`), lease TTL, retry backoff, scale/SLA targets, and JSON body limit | Proposed defaults pending confirmation |
| DEC-10 | P2 | Future web UI scope, WCAG 2.2 AA sign-off, QR non-visual workflow, and dev/demo telemetry gating | UI requirements documented without wireframes |
| DEC-11 | P3 | Token hash algorithm/version discriminator on `qr_codes` | Fixed 32-byte SHA-256 |
| DEC-12 | P3 | Additional v1 ticket statuses (`refunded`, `revoked`, `suspended`) and cancelled-after-succeeded precedence | `issued` and `cancelled` only |

## Author

Mathumitra M