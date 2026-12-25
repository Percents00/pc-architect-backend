-- Bootstrap for an empty database. The application also accepts the existing Django schema.
BEGIN;

CREATE TABLE users (
    id uuid PRIMARY KEY,
    username varchar(40) NOT NULL UNIQUE,
    email varchar(254) NOT NULL UNIQUE,
    password varchar(128) NOT NULL,
    first_name varchar(150) NOT NULL,
    last_name varchar(150) NOT NULL,
    is_staff boolean NOT NULL,
    is_active boolean NOT NULL,
    is_superuser boolean NOT NULL,
    date_joined timestamptz NOT NULL,
    last_login timestamptz
);
CREATE UNIQUE INDEX users_username_ci ON users (lower(username));
CREATE UNIQUE INDEX users_email_ci ON users (lower(email));

CREATE TABLE component_categories (
    id uuid PRIMARY KEY,
    code_slug varchar(50) NOT NULL UNIQUE,
    name varchar(120) NOT NULL,
    icon_name varchar(80) NOT NULL DEFAULT '',
    display_order smallint NOT NULL CHECK (display_order >= 0)
);

CREATE TABLE processors (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    socket varchar(80) NOT NULL,
    base_tdp smallint NOT NULL CHECK (base_tdp > 0),
    supported_memory_type varchar(80) NOT NULL
);

CREATE TABLE motherboards (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    socket varchar(80) NOT NULL,
    form_factor varchar(80) NOT NULL,
    ram_type varchar(80) NOT NULL,
    ram_slots_count smallint NOT NULL CHECK (ram_slots_count > 0)
);

CREATE TABLE graphics_cards (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    length_mm smallint NOT NULL CHECK (length_mm > 0),
    tdp smallint NOT NULL CHECK (tdp > 0),
    recommended_psu_wattage smallint NOT NULL CHECK (recommended_psu_wattage > 0)
);

CREATE TABLE ram_modules (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    memory_type varchar(80) NOT NULL,
    capacity_gb smallint NOT NULL CHECK (capacity_gb > 0),
    height_mm smallint NOT NULL CHECK (height_mm > 0)
);

CREATE TABLE power_supplies (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    wattage smallint NOT NULL CHECK (wattage > 0),
    form_factor varchar(80) NOT NULL,
    efficiency_certificate varchar(80) NOT NULL
);

CREATE TABLE pc_cases (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    supported_motherboard_formats varchar(80)[] NOT NULL,
    max_gpu_length_mm smallint NOT NULL CHECK (max_gpu_length_mm > 0),
    max_cooler_height_mm smallint NOT NULL CHECK (max_cooler_height_mm > 0)
);

CREATE TABLE coolers (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    max_tdp_dissipation smallint NOT NULL CHECK (max_tdp_dissipation > 0),
    height_mm smallint NOT NULL CHECK (height_mm > 0),
    supported_sockets varchar(80)[] NOT NULL
);

CREATE TABLE pc_builds (
    id uuid PRIMARY KEY,
    user_id uuid NOT NULL REFERENCES users (id),
    title varchar(120) NOT NULL,
    description varchar(2000) NOT NULL,
    is_public boolean NOT NULL,
    share_slug varchar(64) NOT NULL UNIQUE,
    is_compatible boolean NOT NULL,
    total_tdp smallint CHECK (total_tdp >= 0),
    cpu_id uuid REFERENCES processors (id),
    motherboard_id uuid REFERENCES motherboards (id),
    gpu_id uuid REFERENCES graphics_cards (id),
    ram_id uuid REFERENCES ram_modules (id),
    psu_id uuid REFERENCES power_supplies (id),
    case_id uuid REFERENCES pc_cases (id),
    cooler_id uuid REFERENCES coolers (id),
    ram_count smallint NOT NULL,
    created_at timestamptz NOT NULL,
    updated_at timestamptz NOT NULL,
    CONSTRAINT build_ram_count CHECK (
        (ram_id IS NULL AND ram_count = 0) OR (ram_id IS NOT NULL AND ram_count BETWEEN 1 AND 16)
    )
);
CREATE INDEX pc_builds_user_updated ON pc_builds (user_id, updated_at DESC, id);

CREATE TABLE refresh_tokens (
    id uuid PRIMARY KEY,
    user_id uuid NOT NULL REFERENCES users (id),
    family_id uuid NOT NULL,
    token_hash varchar(64) NOT NULL UNIQUE,
    created_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL CHECK (expires_at > created_at),
    used_at timestamptz,
    revoked_at timestamptz
);
CREATE INDEX refresh_tokens_family ON refresh_tokens (family_id);

CREATE TABLE login_throttle (
    key varchar(64) PRIMARY KEY,
    failures smallint NOT NULL CHECK (failures >= 0),
    window_started timestamptz NOT NULL
);

COMMIT;
