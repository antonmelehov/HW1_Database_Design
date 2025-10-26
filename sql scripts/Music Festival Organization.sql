BEGIN;

DROP TABLE IF EXISTS performance_equipment    CASCADE;
DROP TABLE IF EXISTS staff_assignment         CASCADE;
DROP TABLE IF EXISTS ticket                   CASCADE;
DROP TABLE IF EXISTS performance              CASCADE;
DROP TABLE IF EXISTS event                    CASCADE;
DROP TABLE IF EXISTS festival_sponsor         CASCADE;
DROP TABLE IF EXISTS sponsor                  CASCADE;
DROP TABLE IF EXISTS artist_genre             CASCADE;
DROP TABLE IF EXISTS genre                    CASCADE;
DROP TABLE IF EXISTS artist                   CASCADE;
DROP TABLE IF EXISTS stage                    CASCADE;
DROP TABLE IF EXISTS equipment                CASCADE;
DROP TABLE IF EXISTS venue                    CASCADE;
DROP TABLE IF EXISTS staff                    CASCADE;
DROP TABLE IF EXISTS festival                 CASCADE;

--Core reference tables

CREATE TABLE festival (
    festival_id  BIGSERIAL   PRIMARY KEY,
    name         TEXT        NOT NULL,
    start_date   DATE        NOT NULL,
    end_date     DATE        NOT NULL,
    city         TEXT        NOT NULL,
    country      TEXT        NOT NULL,
    CONSTRAINT chk_festival_dates CHECK (end_date >= start_date)
);

CREATE TABLE venue (
    venue_id   BIGSERIAL PRIMARY KEY,
    name       TEXT      NOT NULL,
    address    TEXT      NOT NULL,
    capacity   INT       NOT NULL,
    CONSTRAINT chk_venue_capacity CHECK (capacity > 0)
);

CREATE TABLE stage (
    stage_id   BIGSERIAL PRIMARY KEY,
    venue_id   BIGINT    NOT NULL,
    name       TEXT      NOT NULL,
    capacity   INT       NOT NULL,
    CONSTRAINT fk_stage_venue
        FOREIGN KEY (venue_id) REFERENCES venue(venue_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_stage_capacity CHECK (capacity > 0),
    CONSTRAINT uq_stage_per_venue UNIQUE (venue_id, name)
);

CREATE TABLE artist (
    artist_id  BIGSERIAL PRIMARY KEY,
    name       TEXT      NOT NULL,
    is_band    BOOLEAN   NOT NULL,
    country    TEXT      NOT NULL
);

CREATE TABLE genre (
    genre_id   BIGSERIAL PRIMARY KEY,
    name       TEXT      NOT NULL UNIQUE
);

CREATE TABLE artist_genre (
    artist_id  BIGINT NOT NULL,
    genre_id   BIGINT NOT NULL,
    PRIMARY KEY (artist_id, genre_id),
    CONSTRAINT fk_artist_genre_artist
        FOREIGN KEY (artist_id) REFERENCES artist(artist_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_artist_genre_genre
        FOREIGN KEY (genre_id)  REFERENCES genre(genre_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE TABLE sponsor (
    sponsor_id BIGSERIAL PRIMARY KEY,
    name       TEXT      NOT NULL UNIQUE,
    tier       TEXT      NOT NULL,
    CONSTRAINT chk_sponsor_tier CHECK (tier IN ('gold','silver','bronze'))
);

CREATE TABLE festival_sponsor (
    festival_id   BIGINT        NOT NULL,
    sponsor_id    BIGINT        NOT NULL,
    contribution  NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (festival_id, sponsor_id),
    CONSTRAINT fk_fs_festival
        FOREIGN KEY (festival_id) REFERENCES festival(festival_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_fs_sponsor
        FOREIGN KEY (sponsor_id)  REFERENCES sponsor(sponsor_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_fs_contribution CHECK (contribution >= 0)
);

--Events, performances, tickets

CREATE TABLE event (
    event_id    BIGSERIAL PRIMARY KEY,
    festival_id BIGINT     NOT NULL,
    stage_id    BIGINT     NOT NULL,
    event_date  DATE       NOT NULL,
    name        TEXT       NOT NULL,
    starts_at   TIME       NOT NULL,
    ends_at     TIME       NOT NULL,
    CONSTRAINT fk_event_festival
        FOREIGN KEY (festival_id) REFERENCES festival(festival_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_event_stage
        FOREIGN KEY (stage_id)    REFERENCES stage(stage_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_event_times CHECK (ends_at > starts_at)
);

CREATE TABLE performance (
    performance_id BIGSERIAL   PRIMARY KEY,
    event_id       BIGINT      NOT NULL,
    artist_id      BIGINT      NOT NULL,
    slot_start     TIMESTAMPTZ NOT NULL,
    slot_end       TIMESTAMPTZ NOT NULL,
    CONSTRAINT fk_performance_event
        FOREIGN KEY (event_id)  REFERENCES event(event_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_performance_artist
        FOREIGN KEY (artist_id) REFERENCES artist(artist_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_performance_interval CHECK (slot_end > slot_start)
);

CREATE TABLE ticket (
    ticket_id    BIGSERIAL     PRIMARY KEY,
    festival_id  BIGINT        NOT NULL,
    ticket_type  TEXT          NOT NULL,
    valid_date   DATE          NULL,
    price        NUMERIC(10,2) NOT NULL,
    CONSTRAINT fk_ticket_festival
        FOREIGN KEY (festival_id) REFERENCES festival(festival_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT chk_ticket_type CHECK (ticket_type IN ('day','full','vip')),
    CONSTRAINT chk_ticket_price CHECK (price >= 0),
    CONSTRAINT chk_ticket_valid_date
        CHECK (
            (ticket_type = 'day'  AND valid_date IS NOT NULL) OR
            (ticket_type IN ('full','vip') AND valid_date IS NULL)
        )
);

--Staff & equipment

CREATE TABLE staff (
    staff_id    BIGSERIAL PRIMARY KEY,
    full_name   TEXT      NOT NULL,
    role        TEXT      NOT NULL,
    manager_id  BIGINT    NULL,
    CONSTRAINT fk_staff_manager
        FOREIGN KEY (manager_id) REFERENCES staff(staff_id)
        ON UPDATE RESTRICT ON DELETE SET NULL
);

CREATE TABLE staff_assignment (
    performance_id BIGINT  NOT NULL,
    staff_id       BIGINT  NOT NULL,
    duty           TEXT    NOT NULL,
    PRIMARY KEY (performance_id, staff_id),
    CONSTRAINT fk_sa_performance
        FOREIGN KEY (performance_id) REFERENCES performance(performance_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_sa_staff
        FOREIGN KEY (staff_id)       REFERENCES staff(staff_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE TABLE equipment (
    equipment_id BIGSERIAL PRIMARY KEY,
    name         TEXT      NOT NULL,
    category     TEXT      NOT NULL,
    quantity     INT       NOT NULL,
    CONSTRAINT chk_equipment_qty CHECK (quantity > 0)
);

CREATE TABLE performance_equipment (
    performance_id BIGINT NOT NULL,
    equipment_id   BIGINT NOT NULL,
    qty            INT    NOT NULL,
    PRIMARY KEY (performance_id, equipment_id),
    CONSTRAINT fk_pe_performance
        FOREIGN KEY (performance_id) REFERENCES performance(performance_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_pe_equipment
        FOREIGN KEY (equipment_id)   REFERENCES equipment(equipment_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_pe_qty CHECK (qty > 0)
);

COMMIT;