-- ===============================================
-- PROJECT: TICKET QR CODE GENERATOR WORKER
-- TICKET ID: ENG-139055
-- DATABASE: PROPOSED POSTGRESQL SCHEMA
-- ===============================================

BEGIN;

-- ===============================================
-- EVENTS TABLE
-- ===============================================

CREATE TABLE events (
    id UUID PRIMARY KEY,

    external_ref VARCHAR(128) NOT NULL UNIQUE
        CHECK (
            btrim(external_ref, E' \t\r\n') <> ''
            AND external_ref = btrim(external_ref, E' \t\r\n')
        ),

    starts_at TIMESTAMPTZ NOT NULL,

    ends_at TIMESTAMPTZ NOT NULL,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CHECK (
        ends_at > starts_at
    )
    -- [PENDING APPROVAL: DEC-07] Add updated_at if event schedules can be mutated.
);

-- ===============================================
-- TICKETS TABLE
-- ===============================================

CREATE TABLE tickets (
    id UUID PRIMARY KEY,

    event_id UUID NOT NULL
        REFERENCES events(id) ON DELETE RESTRICT,

    -- [PENDING APPROVAL: DEC-02] Confirm global UNIQUE vs UNIQUE (event_id, external_ref).
    external_ref VARCHAR(128) NOT NULL UNIQUE
        CHECK (
            btrim(external_ref, E' \t\r\n') <> ''
            AND external_ref = btrim(external_ref, E' \t\r\n')
        ),

    -- [PENDING APPROVAL: DEC-12] Confirm v1 ticket statuses exclude refunded/revoked/redeemed.
    -- [PENDING APPROVAL: DEC-04] Confirm whether future check-in/redemption state is needed.
    status VARCHAR(12) NOT NULL DEFAULT 'issued'
        CHECK (
            status IN ('issued', 'cancelled')
        ),

    expires_at TIMESTAMPTZ NOT NULL,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CHECK (updated_at >= created_at)
);

-- ===============================================
-- QR JOBS TABLE
-- ===============================================

CREATE TABLE qr_jobs (
    id UUID PRIMARY KEY,

    -- [PENDING APPROVAL: DEC-01] Replace UNIQUE(ticket_id) with a partial unique index
    -- on active jobs if operator retry after failure or QR token rotation is required.
    ticket_id UUID NOT NULL UNIQUE
        REFERENCES tickets(id) ON DELETE RESTRICT,

    status VARCHAR(12) NOT NULL DEFAULT 'queued'
        CHECK (
            status IN (
                'queued',
                'processing',
                'succeeded',
                'failed'
            )
        ),

    attempt_count INTEGER NOT NULL DEFAULT 0,

    max_attempts INTEGER NOT NULL DEFAULT 3
        CHECK (
            max_attempts BETWEEN 1 AND 10
        ),

    available_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    lease_token UUID,

    lease_expires_at TIMESTAMPTZ,

    last_error_code VARCHAR(64),

    finished_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CHECK (
        attempt_count BETWEEN 0 AND max_attempts
    ),

    CHECK (
        status NOT IN ('processing', 'succeeded')
        OR attempt_count >= 1
    ),

    CHECK (
        (
            status = 'processing'
            AND lease_token IS NOT NULL
            AND lease_expires_at IS NOT NULL
        )
        OR
        (
            status <> 'processing'
            AND lease_token IS NULL
            AND lease_expires_at IS NULL
        )
    ),

    CHECK (
        (
            status IN ('succeeded', 'failed')
            AND finished_at IS NOT NULL
            AND finished_at >= created_at
        )
        OR
        (
            status IN ('queued', 'processing')
            AND finished_at IS NULL
        )
    ),

    CHECK (
        last_error_code IS NULL
        OR (
            btrim(last_error_code, E' \t\r\n') <> ''
            AND last_error_code = btrim(last_error_code, E' \t\r\n')
        )
    ),

    CHECK (
        status <> 'failed'
        OR last_error_code IS NOT NULL
    ),

    CHECK (updated_at >= created_at)
);
-- Note: If a lease expires while attempt_count = max_attempts, recovery MUST
-- transition directly to 'failed' (never back to 'queued').
-- Canonical row-lock order across API and worker transactions: lock tickets before qr_jobs.
-- [PENDING APPROVAL: DEC-08] Confirm app-enforced vs DB-trigger/composite-FK enforcement
-- for updated_at maintenance and qr_jobs.status = 'succeeded' <-> qr_codes consistency.

-- ===============================================
-- QR CODES TABLE
-- ===============================================

CREATE TABLE qr_codes (
    -- [PENDING APPROVAL: DEC-01] Switch PK/FK to job_id with revocation/supersede columns
    -- if QR token rotation or regeneration is required.
    ticket_id UUID PRIMARY KEY
        REFERENCES qr_jobs(ticket_id) ON DELETE RESTRICT,

    -- [PENDING APPROVAL: DEC-11] Add hash_algorithm/token_version if future crypto agility is required.
    token_digest BYTEA NOT NULL UNIQUE
        CHECK (
            octet_length(token_digest) = 32
        ),

    -- [PENDING APPROVAL: DEC-06] Confirm deterministic overwrite key vs storage_cleanup_queue
    -- table for orphan private-storage objects.
    image_object_key VARCHAR(255) NOT NULL UNIQUE
        CHECK (
            btrim(image_object_key, E' \t\r\n') <> ''
            AND image_object_key = btrim(image_object_key, E' \t\r\n')
            AND image_object_key NOT LIKE '/%'
            AND image_object_key !~ '(^|/)\.\.(/|$)'
        ),

    generated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);

-- ===============================================
-- AUDIT EVENTS TABLE
-- ===============================================

CREATE TABLE audit_events (
    id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,

    ticket_id UUID
        REFERENCES tickets(id) ON DELETE RESTRICT,

    actor_ref VARCHAR(128)
        CHECK (
            actor_ref IS NULL
            OR (
                btrim(actor_ref, E' \t\r\n') <> ''
                AND actor_ref = btrim(actor_ref, E' \t\r\n')
            )
        ),

    -- [PENDING APPROVAL: DEC-03] Confirm whether 'qr_retrieved', 'job_retried',
    -- 'lease_recovered', and 'ticket_cancelled' must be audited.
    action VARCHAR(40) NOT NULL
        CHECK (
            action IN (
                'generation_requested',
                'generation_succeeded',
                'generation_failed',
                'verification_completed'
            )
        ),

    result VARCHAR(12) NOT NULL
        CHECK (
            result IN (
                'accepted',
                'success',
                'failure',
                'invalid'
            )
        ),

    error_code VARCHAR(64)
        CHECK (
            error_code IS NULL
            OR (
                btrim(error_code, E' \t\r\n') <> ''
                AND error_code = btrim(error_code, E' \t\r\n')
            )
        ),

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CHECK (
        (action = 'generation_requested' AND result = 'accepted' AND error_code IS NULL)
        OR (action = 'generation_requested' AND result = 'failure' AND error_code IS NOT NULL)
        OR (action = 'generation_succeeded' AND result = 'success' AND error_code IS NULL)
        OR (action = 'generation_failed' AND result = 'failure' AND error_code IS NOT NULL)
        OR (action = 'verification_completed' AND result IN ('success', 'invalid') AND error_code IS NULL)
        OR (action = 'verification_completed' AND result = 'failure' AND error_code IS NOT NULL)
    )
);

-- ===============================================
-- DATABASE INDEXES
-- ===============================================

CREATE INDEX idx_tickets_event_status_expires
ON tickets(event_id, status, expires_at);

CREATE INDEX idx_jobs_queue
ON qr_jobs(available_at, id)
WHERE status = 'queued';

CREATE INDEX idx_jobs_lease
ON qr_jobs(lease_expires_at)
WHERE status = 'processing';

CREATE INDEX idx_jobs_list_created
ON qr_jobs(created_at DESC, id DESC);

CREATE INDEX idx_jobs_list_status_created
ON qr_jobs(status, created_at DESC, id DESC);

CREATE INDEX idx_audit_ticket
ON audit_events(ticket_id, created_at);

CREATE INDEX idx_audit_created
ON audit_events(created_at);

-- ===============================================
-- TABLE DOCUMENTATION
-- ===============================================

COMMENT ON TABLE events IS 'External event references (no PII) and event schedules.';
COMMENT ON TABLE tickets IS 'Ticket references (no PII), status, and expiration linked to events.';
COMMENT ON TABLE qr_jobs IS 'Asynchronous QR generation jobs with lease-based worker fencing.';
COMMENT ON TABLE qr_codes IS 'SHA-256 token digests (32 bytes) and private object storage keys for generated QR PNGs.';
COMMENT ON TABLE audit_events IS 'Append-only operational and verification audit records (enforce INSERT-only role grants).';

-- ===============================================
-- DATABASE GOVERNANCE NOTES (NOT EXECUTED)
-- ===============================================
-- Application IDs use UUID (no DEFAULT; confirm UUIDv4 vs UUIDv7 strategy with DEC-09).
-- Deploy with separate least-privilege DB roles (migrator, API, worker, read-only verifier).
-- Grant INSERT-only (no UPDATE/DELETE) on audit_events to runtime roles.
-- [PENDING APPROVAL: DEC-05] Enforce TLS (sslmode=verify-full) and define retention/pruning policy.
-- [PENDING APPROVAL: DEC-09] Confirm target PostgreSQL version (14/15/16/17) and partitioning needs.

-- ===============================================
-- DATABASE TRANSACTION COMPLETION
-- ===============================================

COMMIT;