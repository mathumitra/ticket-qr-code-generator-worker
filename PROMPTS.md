# AI Prompt Documentation

**Project:** Ticket QR Code Generator Worker  
**Ticket ID:** ENG-139055  
**Author:** Mathumitra M  
**Phase:** Database Schema – Capstone 1

## Actual ChatGPT Request

Tool: ChatGPT

Prompt:

ellathukume code kudu final la ellame code vume project compkte pandra mathri

*English translation/context:* "Provide code for everything so the project is complete at the end." *(Scope was subsequently constrained to architectural planning deliverables only; no feature code was implemented.)*

Purpose:

Prepare the complete proposed architectural deliverables for the client project.

Deliverables:

- README.md
- schema.sql
- ERD.md
- API-CONTRACTS.md
- TEST-PLAN.md
- PROMPTS.md

## Prepared Antigravity AI Prompts

The following prompts are prepared for review and future execution. They must not be treated as completed prompts until actually submitted.

### Prompt 1: Requirements Analysis

Act as a senior software architect.

Analyze the Ticket QR Code Generator Worker requirements for ENG-139055.

Identify functional requirements, non-functional requirements, architecture constraints, security requirements and failure scenarios.

Do not implement feature code.

### Prompt 2: Database Architecture

Act as a PostgreSQL database architect.

Review the proposed database schema containing events, tickets, QR jobs, QR codes and audit events.

Validate primary keys, foreign keys, normalization, indexes, uniqueness, retry states, ticket validity and data integrity.

Reference the approved target PostgreSQL version, scale/SLA targets, lease TTL, and backoff policy (`DEC-09`).

Identify any missing architectural requirements.

### Prompt 3: ERD Validation

Review the Mermaid entity relationship diagram.

Confirm that all entity attributes, relationships and cardinalities match the proposed PostgreSQL schema.

Identify inconsistencies and propose corrections.

### Prompt 4: API Contract Review

Review the proposed REST API contracts.

Validate endpoint design, request formats, response formats, authentication, authorization, duplicate request handling, error responses and status codes.

Do not implement application routes.

### Prompt 5: Security and Accessibility

Review the proposed architectural security and accessibility requirements.

Include XSS prevention, SQL injection prevention, secure QR tokens, private storage, keyboard navigation, ARIA labels, loading indicators, offline feedback, WCAG 2.2 AA contrast ratios, non-color status indicators, `prefers-reduced-motion`, and accessible QR `alt` text.

Identify potential design weaknesses.

### Prompt 6: Test-Driven Development

Execute only after architecture approval.

Generate a Jest or Vitest test suite based on the approved acceptance criteria.

Test valid inputs, invalid inputs, empty states, duplicate requests, worker retries, network failures, accessibility and security.

Run the initial tests and document actual failing results before implementing features.

### Prompt 7: Application Implementation

Execute only after architecture approval and initial test failures.

Implement the approved worker and API contracts.

Follow the approved database architecture and corporate monochromatic design system.

Execute the automated tests, linting and build checks.

Report real results and unresolved errors.

### Prompt 8: Quality Assurance

Review observed application failures.

Verify happy paths, unhappy paths, connectivity handling, accessibility, data integrity and input validation.

Identify actual errors and propose safe corrections.

Report verified test outcomes.

## Actual Antigravity Execution Log

> **Governance Warning:** Never paste credentials, secrets, customer PII, or internal URLs into AI prompts or this execution log.

For each prompt actually submitted, record:

- Date:
- Exact prompt:
- Tool:
- Commit SHA:
- Reviewer:
- Approval status:
- Observed AI response:
- Files modified:
- Errors identified:
- Actual test results:

### Session Log — 2026-12-23 (Architectural Review & Non-Disputed Corrections)

- **Tool:** Antigravity
- **Commit SHA:** Not committed (working tree only)
- **Reviewer:** Pending client / Tech Lead approval
- **Approval status:** Planning revisions applied for non-disputed technical corrections only; `DEC-01` through `DEC-12` remain open.
- **Actual test results:** None executed (architectural planning only).

#### Turn 1 — 2026-12-23T11:53:50+05:30

Exact prompt:

```text
Act as a senior database architect.

Review the Ticket QR Code Generator Worker
project, Ticket ID ENG-139055.

Read and review all six existing files:

1. README.md
2. schema.sql
3. ERD.md
4. API-CONTRACTS.md
5. TEST-PLAN.md
6. PROMPTS.md

Verify database relationships, constraints,
API contracts, error handling, security,
accessibility and client requirements.

Identify any missing requirements or errors.

The current client scope is architectural
planning only.

Do not implement feature code.
Do not create additional application files.
Do not modify existing files without approval.
Do not run database migrations.

Provide a detailed architecture review report
in the chat.
```

#### Turn 2 — 2026-12-23T11:56:37+05:30

Exact prompt:

```text
Continue the previous architecture review.

Review all six existing project files.

Provide the findings in chat only.

Do not modify files, implement features,
or execute database migrations.
```

- **Observed AI response (Turns 1–2):** Read all six files and delivered an architecture review report in chat confirming no PostgreSQL syntax errors, no extra repository files beyond `.git` and the six documents, and identifying schema, ERD, API, security, accessibility, test-plan, and documentation gaps.
- **Files modified:** None.

#### Turn 3 — 2026-12-23T12:02:36+05:30

Exact prompt:

```text
Summarize all open client decisions and
architecture review findings, including
P0, P1, P2 and P3 issues.

Separate confirmed errors from design
assumptions requiring client approval.

Prepare exact proposed corrections for the
existing six files.

Keep the scope strictly limited to
architectural planning.

Do not implement features, modify files,
create new files or execute database migrations.

Display the proposed revisions in chat
for my approval.
```

- **Observed AI response:** Separated confirmed technical defects (`ERR-01`–`ERR-17`, P0–P3) from design assumptions pending approval (`DEC-01`–`DEC-12`, P0–P3) and presented exact proposed revisions in chat.
- **Files modified:** None.

#### Turn 4 — 2026-12-23T12:05:10+05:30

Exact prompt:

```text
Apply the non-disputed technical corrections
ERR-01 through ERR-17 only when they do not
depend on unresolved client decisions.

Keep DEC-01 through DEC-12 documented as
pending client or Tech Lead approval.

Update only the existing six project files.

Maintain consistency between the database
schema, ERD, API contracts and test plan.

Update PROMPTS.md with the exact prompts
actually used in this Antigravity conversation
and the actual review findings.

Do not claim tests were executed.
Do not implement features.
Do not create new files.
Do not execute database migrations.
Do not commit or push to GitHub.

After updating, list the modified files and
summarize every correction.
```

- **Observed AI response / Actual Review Findings Recorded:**
  - Confirmed errors addressed in documentation/schema (no unapproved client decisions baked in):
    - **ERR-01 (P0):** Added `[attempt_count < max_attempts]` guard to `processing --> queued` and final-attempt `failed` recovery rule (`ERD.md`, `schema.sql`).
    - **ERR-02 (P0):** Added `401` → `400` → `404` → `409` anti-enumeration check order (`API-CONTRACTS.md`).
    - **ERR-03 (P1):** Replaced `idx_tickets_event` with `idx_tickets_event_status_expires` and added `idx_jobs_list_created` and `idx_jobs_list_status_created` (`schema.sql`, `ERD.md`, `API-CONTRACTS.md`, `TEST-PLAN.md`).
    - **ERR-04 (P1):** Documented `qr_jobs.status = 'succeeded'` ↔ `qr_codes` coupling as currently app-enforced; DB-level enforcement kept pending `DEC-08` (`schema.sql`, `ERD.md`, `TEST-PLAN.md`).
    - **ERR-05 (P1):** Documented orphan storage cleanup strategy as pending `DEC-06` (`schema.sql`, `ERD.md`, `TEST-PLAN.md`).
    - **ERR-06 (P1):** Added canonical 43-char unpadded base64url validation and `events.ends_at > now` check to `POST /v1/qr-verifications` (`API-CONTRACTS.md`).
    - **ERR-07 (P2):** Fixed `ERD.md` cardinality table (`One-to-Zero-or-Many` and `Zero-or-One-to-Zero-or-Many`).
    - **ERR-08 (P2):** Added ticket-ineligible reason to `processing --> failed`, scoped `updated_at` to `tickets`/`qr_jobs`, and clarified read-only ticket verification still writes `audit_events` (`ERD.md`, `API-CONTRACTS.md`).
    - **ERR-09 (P2):** Tightened `CHECK` constraints (`btrim(..., E' \t\r\n')`, no leading/trailing whitespace, object-key `/` and `..` rejection, `attempt_count >= 1` for `processing`/`succeeded`, `updated_at >= created_at`, `finished_at >= created_at`, `audit_events` `action`/`result`/`error_code` cross-check) (`schema.sql`).
    - **ERR-10 (P2):** Completed API contracts (`202` on duplicate `queued`/`processing`, non-empty body `400`, failed-job example + allowlisted `lastErrorCode`, `eventId`/`ticketId` filters, sort order/cursor rules, `nosniff`/`Content-Disposition`/`Cache-Control: no-store`, `503`/`500` storage errors, `requestId`/`X-Request-Id`, `415`, `Retry-After`, security headers, opaque QR payload) (`API-CONTRACTS.md`).
    - **ERR-11 (P2):** Added `idx_audit_created`, canonical lock order (`tickets` before `qr_jobs`), and least-privilege/append-only DB role notes (`schema.sql`, `ERD.md`).
    - **ERR-12 (P2):** Expanded `TEST-PLAN.md` (`DB-08`–`DB-14`, `API-09`–`API-14`, `JOB-06`–`JOB-10`, `SEC-04`–`SEC-06`, `UI-09`) and specified real PostgreSQL test harness requirement.
    - **ERR-13 (P3):** Fixed escaped `\# REST API Contracts` heading (`API-CONTRACTS.md`).
    - **ERR-14 (P3):** Updated `README.md` Mermaid diagram to connect `F` → `D`, `J` → `D`, and `J` → `H`.
    - **ERR-15 (P3):** Added explicit types, lengths, constraints, and nullability markers to `ERD.md`.
    - **ERR-16 (P3):** Added English gloss beneath the verbatim Tanglish ChatGPT prompt, governance warning, and session log in `PROMPTS.md`.
    - **ERR-17 (P3):** Added explicit `ON DELETE RESTRICT` clauses, `COMMENT ON TABLE` statements, and governance/UUID notes in `schema.sql`.
  - **Open decisions left unchanged and documented as pending approval:** `DEC-01` through `DEC-12`.
- **Files modified:** `README.md`, `schema.sql`, `ERD.md`, `API-CONTRACTS.md`, `TEST-PLAN.md`, `PROMPTS.md`.
- **Actual test results:** None executed.

## AI Usage Declaration

ChatGPT was used to prepare the initial proposed architectural deliverables.

Antigravity was used in this session strictly for read-only architecture review and applying non-disputed planning-document corrections.

No feature implementation, automated test execution, database migration, Git commit, or deployment is claimed.