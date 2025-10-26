BEGIN;

DROP TABLE IF EXISTS payment                CASCADE;
DROP TABLE IF EXISTS order_item             CASCADE;
DROP TABLE IF EXISTS order_header           CASCADE;
DROP TABLE IF EXISTS reservation_table      CASCADE;
DROP TABLE IF EXISTS reservation            CASCADE;
DROP TABLE IF EXISTS menu_item              CASCADE;
DROP TABLE IF EXISTS dining_table           CASCADE;
DROP TABLE IF EXISTS employee               CASCADE;
DROP TABLE IF EXISTS customer               CASCADE;

--Base reference tables

CREATE TABLE customer (
    customer_id   BIGSERIAL PRIMARY KEY,
    full_name     TEXT        NOT NULL,
    phone         TEXT        NOT NULL UNIQUE,
    email         TEXT        UNIQUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE employee (
    employee_id   BIGSERIAL PRIMARY KEY,
    full_name     TEXT        NOT NULL,
    hire_date     DATE        NOT NULL,
    phone         TEXT        NOT NULL UNIQUE,
    role          TEXT        NOT NULL,
    manager_id    BIGINT      NULL,
    CONSTRAINT fk_employee_manager
        FOREIGN KEY (manager_id) REFERENCES employee(employee_id)
        ON UPDATE RESTRICT ON DELETE SET NULL
);

CREATE TABLE dining_table (
    table_id      BIGSERIAL PRIMARY KEY,
    table_number  INT         NOT NULL UNIQUE,
    capacity      INT         NOT NULL,
    location      TEXT        NOT NULL,
    CONSTRAINT chk_dining_table_capacity CHECK (capacity > 0)
);

CREATE TABLE menu_item (
    item_id       BIGSERIAL PRIMARY KEY,
    name          TEXT        NOT NULL,
    course_type   TEXT        NOT NULL DEFAULT 'other',
    price         NUMERIC(10,2) NOT NULL,
    is_active     BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_menu_item_price      CHECK (price >= 0),
    CONSTRAINT chk_menu_item_course     CHECK (course_type IN ('appetizer','main','dessert','drink','other'))
);

--Reservation & seating

CREATE TABLE reservation (
    reservation_id    BIGSERIAL PRIMARY KEY,
    customer_id       BIGINT       NOT NULL,
    reserved_for      TIMESTAMPTZ  NOT NULL,
    duration_minutes  INT          NOT NULL,
    status            TEXT         NOT NULL DEFAULT 'planned',
    notes             TEXT,
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT fk_reservation_customer
        FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_reservation_duration CHECK (duration_minutes BETWEEN 15 AND 300),
    CONSTRAINT chk_reservation_status   CHECK (status IN ('planned','seated','cancelled','no_show'))
);


CREATE TABLE reservation_table (
    reservation_id  BIGINT NOT NULL,
    table_id        BIGINT NOT NULL,
    PRIMARY KEY (reservation_id, table_id),
    CONSTRAINT fk_reservation_table_reservation
        FOREIGN KEY (reservation_id) REFERENCES reservation(reservation_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_reservation_table_table
        FOREIGN KEY (table_id)       REFERENCES dining_table(table_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
);

--Orders & payments

CREATE TABLE order_header (
    order_id      BIGSERIAL PRIMARY KEY,
    reservation_id BIGINT      NULL,
    customer_id   BIGINT       NOT NULL,
    server_id     BIGINT       NOT NULL,
    order_time    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    status        TEXT         NOT NULL DEFAULT 'open',
    CONSTRAINT fk_order_reservation
        FOREIGN KEY (reservation_id) REFERENCES reservation(reservation_id)
        ON UPDATE RESTRICT ON DELETE SET NULL,
    CONSTRAINT fk_order_customer
        FOREIGN KEY (customer_id)    REFERENCES customer(customer_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_order_employee
        FOREIGN KEY (server_id)      REFERENCES employee(employee_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_order_status CHECK (status IN ('open','paid','void'))
);


CREATE TABLE order_item (
    order_id     BIGINT        NOT NULL,
    item_id      BIGINT        NOT NULL,
    qty          INT           NOT NULL,
    unit_price   NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, item_id),
    CONSTRAINT fk_order_item_order
        FOREIGN KEY (order_id) REFERENCES order_header(order_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_order_item_menu
        FOREIGN KEY (item_id)  REFERENCES menu_item(item_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_order_item_qty        CHECK (qty > 0),
    CONSTRAINT chk_order_item_unit_price CHECK (unit_price >= 0)
);


CREATE TABLE payment (
    payment_id  BIGSERIAL PRIMARY KEY,
    order_id    BIGINT        NOT NULL UNIQUE,
    amount      NUMERIC(10,2) NOT NULL,
    method      TEXT          NOT NULL,
    paid_at     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT fk_payment_order
        FOREIGN KEY (order_id) REFERENCES order_header(order_id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT chk_payment_amount CHECK (amount >= 0),
    CONSTRAINT chk_payment_method CHECK (method IN ('cash','card','online'))
);


COMMIT;