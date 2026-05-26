-- migrations/001_create_extensions.sql
-- Enable required PostgreSQL extensions used across Stage 1.
-- Run before any other migration.

-- uuid-ossp: gen_random_uuid() for UUID primary keys
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- pgcrypto: gen_random_bytes(), crypt() — used by PII encryption helpers
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
