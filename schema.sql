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
        CHECK (btrim(external_ref) <> ''),

    starts_at TIMESTAMPTZ NOT NULL,

    ends_at TIMESTAMPTZ NOT NULL,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CHECK (ends_at > starts_at)
);

-- ===============================================
-- TICKETS TABLE
-- ===============================================

CREATE TABLE tickets (
    id UUID PRIMARY KEY,

    event_id UUID NOT NULL
        REFERENCES events(id),

    external_ref VARCHAR(128) NOT NULL UNIQUE
        CHECK (btrim(external_ref) <> ''),

    status VARCHAR(12) NOT NULL DEFAULT 'issued'
        CHECK (
            status IN ('issued', 'cancelled')
        ),

    expires_at TIMESTAMPTZ NOT NULL,

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);

-- ===============================================
-- QR JOBS TABLE
-- ===============================================

CREATE TABLE qr_jobs (
    id UUID PRIMARY KEY,

    ticket_id UUID NOT NULL UNIQUE
        REFERENCES tickets(id),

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
        )
        OR
        (
            status IN ('queued', 'processing')
            AND finished_at IS NULL
        )
    ),

    CHECK (
        status <> 'failed'
        OR last_error_code IS NOT NULL
    )
);

-- ===============================================
-- QR CODES TABLE
-- ===============================================

CREATE TABLE qr_codes (
    ticket_id UUID PRIMARY KEY
        REFERENCES qr_jobs(ticket_id),

    token_digest BYTEA NOT NULL UNIQUE
        CHECK (
            octet_length(token_digest) = 32
        ),

    image_object_key VARCHAR(255) NOT NULL UNIQUE
        CHECK (
            btrim(image_object_key) <> ''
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
        REFERENCES tickets(id),

    actor_ref VARCHAR(128),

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

    error_code VARCHAR(64),

    created_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);

-- ===============================================
-- DATABASE INDEXES
-- ===============================================

CREATE INDEX idx_tickets_event
ON tickets(event_id);

CREATE INDEX idx_jobs_queue
ON qr_jobs(available_at, id)
WHERE status = 'queued';

CREATE INDEX idx_jobs_lease
ON qr_jobs(lease_expires_at)
WHERE status = 'processing';

CREATE INDEX idx_audit_ticket
ON audit_events(ticket_id, created_at);

-- ===============================================
-- DATABASE TRANSACTION COMPLETION
-- ===============================================

COMMIT;