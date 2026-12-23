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
    F --> G[QR Code Generation]
    G --> H[Private Image Storage]
    F --> I[Job Status and Audit Records]
    I --> D
    B --> J[QR Status and Retrieval]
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

- Semantic form labels.
- Keyboard navigation.
- Visible focus indicators.
- Screen reader support.
- Accessible error and loading messages.
- Lighthouse accessibility target of 100%.

### Security

- Server-side input validation.
- Context-appropriate output encoding to prevent XSS.
- Parameterized SQL queries.
- Authentication and authorization.
- HTTPS communication.
- Cryptographically secure QR tokens.
- Private QR image storage.
- No hardcoded credentials or sensitive personal information.

### Telemetry

The future implementation will simulate the following analytics event after a successful primary action:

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

## Author

Mathumitra M