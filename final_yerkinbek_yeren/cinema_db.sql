-- ============================================================
-- final project: cinema database
-- database name: cinema_db
-- schema name: cinema
--
-- create/connect to cinema_db first, then run this script.
-- ============================================================

-- ===== PART 2: CREATE =====

create schema if not exists cinema;
set search_path to cinema;

-- 3NF: customer_id determines all columns directly.
-- No partial or transitive dependencies.
create table if not exists cinema.customers (
    customer_id serial primary key,
    full_name   varchar(120) not null,
    email       varchar(120) not null unique,
    gender      char(1) check (gender in ('M', 'F', 'O')),
    date_of_birth date,
    created_at  timestamp not null default now()
);

-- 3NF: genre_id determines name. Single non-key column, no transitive dependency.
create table if not exists cinema.genres (
    genre_id serial primary key,
    name     varchar(60) not null unique
);

-- 3NF: hall_id determines all columns. hall_type does not determine total_seats.
create table if not exists cinema.halls (
    hall_id     serial primary key,
    name        varchar(60) not null unique,
    total_seats int not null check (total_seats > 0),
    hall_type   varchar(30) not null check (hall_type in ('Standard', 'IMAX', '4DX', 'VIP'))
);

-- 3NF: movie_id determines all columns. No non-key column depends on another non-key column.
create table if not exists cinema.movies (
    movie_id          serial primary key,
    title             varchar(200) not null unique,
    duration_min      int not null check (duration_min > 0),
    rating            varchar(10) not null check (rating in ('G', 'PG', 'PG-13', 'R', 'NC-17')),
    release_date      date not null check (release_date > date '2026-01-01'),
    ticket_base_price numeric(10,2) not null check (ticket_base_price >= 0)
);

-- 3NF: composite PK (movie_id, genre_id). No non-key columns, so 3NF is satisfied trivially.
create table if not exists cinema.movie_genre (
    movie_id int not null references cinema.movies(movie_id) on delete cascade,
    genre_id int not null references cinema.genres(genre_id) on delete cascade,
    primary key (movie_id, genre_id)
);

-- 3NF: seat_id determines all columns. row_letter and seat_number depend only on seat_id, not on each other.
create table if not exists cinema.seats (
    seat_id     serial primary key,
    hall_id     int not null references cinema.halls(hall_id) on delete cascade,
    row_letter  char(1) not null,
    seat_number int not null check (seat_number > 0),
    seat_type   varchar(20) not null check (seat_type in ('Regular', 'Premium', 'Accessible')),
    unique (hall_id, row_letter, seat_number)
);

-- 3NF: staff_id determines all columns. salary does not depend on staff_role; it depends on the individual.
create table if not exists cinema.staff (
    staff_id   serial primary key,
    full_name  varchar(120) not null,
    job_title  varchar(40) not null check (job_title in ('cashier', 'projectionist', 'manager', 'usher')),
    hall_id    int references cinema.halls(hall_id) on delete set null,
    hired_date date not null check (hired_date > date '2026-01-01'),
    salary     numeric(10,2) not null check (salary >= 0)
);

-- 3NF: screening_id determines all columns. end_time depends on screening_id, not on start_time alone.
create table if not exists cinema.screenings (
    screening_id    serial primary key,
    movie_id        int not null references cinema.movies(movie_id) on delete restrict,
    hall_id         int not null references cinema.halls(hall_id) on delete restrict,
    start_time      timestamp not null check (start_time > timestamp '2026-01-01 00:00:00'),
    end_time        timestamp not null,
    price_multiplier numeric(4,2) not null default 1.00 check (price_multiplier >= 0),
    check (end_time > start_time)
);

-- 3NF: ticket_id determines all columns. final_price depends on ticket_id, not on seat_id or screening_id alone.
create table if not exists cinema.tickets (
    ticket_id    serial primary key,
    screening_id int not null references cinema.screenings(screening_id) on delete restrict,
    customer_id  int not null references cinema.customers(customer_id) on delete restrict,
    seat_id      int not null references cinema.seats(seat_id) on delete restrict,
    final_price  numeric(10,2) not null check (final_price >= 0),
    status       varchar(20) not null default 'confirmed' check (status in ('confirmed', 'cancelled', 'used')),
    booked_at    timestamp not null default now()
);

-- 3NF: payment_id determines all columns. total_paid is a computed column (amount + service_fee), not a transitive dependency.
create table if not exists cinema.payments (
    payment_id  serial primary key,
    ticket_id   int not null references cinema.tickets(ticket_id) on delete restrict,
    amount      numeric(10,2) not null check (amount >= 0),
    service_fee numeric(10,2) not null default 0 check (service_fee >= 0),
    total_paid  numeric(10,2) generated always as (amount + service_fee) stored,
    method      varchar(20) not null check (method in ('card', 'cash', 'online')),
    status      varchar(20) not null check (status in ('paid', 'refunded', 'pending')),
    paid_at     timestamp not null default now()
);

-- ===== PART 3: ALTER TABLE =====

-- customers may add phone numbers after online registration
alter table cinema.customers add column if not exists phone varchar(20);

-- a seat can be sold only once per screening
alter table cinema.tickets drop constraint if exists uq_screening_seat;
alter table cinema.tickets add constraint uq_screening_seat unique (screening_id, seat_id);

-- hall names may include longer sponsor or branch names
alter table cinema.halls alter column name type varchar(100);

-- phone is optional, missing values stored as a clear default
alter table cinema.customers alter column phone set default 'unknown';

-- staff_role is a clearer column name for business users
alter table cinema.staff rename column job_title to staff_role;

-- ===== PART 4: INSERT =====

truncate table
    cinema.payments,
    cinema.tickets,
    cinema.seats,
    cinema.screenings,
    cinema.movie_genre,
    cinema.genres,
    cinema.movies,
    cinema.staff,
    cinema.halls,
    cinema.customers
restart identity cascade;

insert into cinema.customers (full_name, email, gender, date_of_birth) values
    ('Elnazar Amanzhan',        'elnazar.amanzhan@mail.kz',        'M', date '2009-01-12'),
    ('Amina Kurmangazy',        'amina.kurmangazy@mail.kz',        'F', date '2009-01-28'),
    ('Adeliya Umbetalieva',     'adeliya.umbetalieva@mail.kz',     'F', date '2009-02-07'),
    ('Alikhan Salimov',         'alikhan.salimov@mail.kz',         'M', date '2009-02-11'),
    ('Aziza Erbolatkyzy',       'aziza.erbolatkyzy@mail.kz',       'F', date '2009-02-24'),
    ('Anuar Kuanysh',           'anuar.kuanysh@mail.kz',           'M', date '2008-03-04'),
    ('Nurmuhammed Kuanyshkali', 'nurmuhammed.kuanyshkali@mail.kz', 'M', date '2009-03-09'),
    ('Karina Sharonova',        'karina.sharonova@mail.kz',        'F', date '2008-03-17'),
    ('Zhansaya Atlas',          'zhansaya.atlas@mail.kz',          'F', date '2009-04-30'),
    ('Rasul Orazakhay',         'rasul.orazakhay@mail.kz',         'M', date '2009-06-10');

insert into cinema.genres (name) values
    ('Action'),
    ('Drama'),
    ('Comedy'),
    ('Sci-Fi'),
    ('Thriller');

insert into cinema.halls (name, total_seats, hall_type) values
    ('Hall A',   120, 'Standard'),
    ('Hall B',    80, 'Standard'),
    ('IMAX 1',   200, 'IMAX'),
    ('VIP Hall',  40, 'VIP'),
    ('4DX Hall',  60, '4DX');

insert into cinema.movies (title, duration_min, rating, release_date, ticket_base_price) values
    ('Inception II',   148, 'PG-13', date '2026-03-15', 1500.00),
    ('Nomad Returns',  120, 'PG',    date '2026-04-01', 1200.00),
    ('The Lost Signal',135, 'R',     date '2026-05-10', 1800.00),
    ('Laugh Out Loud',  95, 'PG',    date '2026-02-14', 1000.00),
    ('Steppe Thunder', 110, 'PG-13', date '2026-06-20', 1300.00);

insert into cinema.movie_genre (movie_id, genre_id)
select m.movie_id, g.genre_id
from cinema.movies m
cross join cinema.genres g
where (m.title = 'Inception II'   and g.name in ('Sci-Fi', 'Thriller'))
   or (m.title = 'Nomad Returns'  and g.name in ('Drama', 'Action'))
   or (m.title = 'The Lost Signal'and g.name in ('Thriller'))
   or (m.title = 'Laugh Out Loud' and g.name in ('Comedy'))
   or (m.title = 'Steppe Thunder' and g.name in ('Action', 'Drama'));

insert into cinema.seats (hall_id, row_letter, seat_number, seat_type) values
    ((select hall_id from cinema.halls where name = 'Hall A'), 'A', 1, 'Regular'),
    ((select hall_id from cinema.halls where name = 'Hall A'), 'A', 2, 'Regular'),
    ((select hall_id from cinema.halls where name = 'Hall A'), 'A', 3, 'Premium'),
    ((select hall_id from cinema.halls where name = 'Hall A'), 'B', 1, 'Regular'),
    ((select hall_id from cinema.halls where name = 'Hall A'), 'B', 2, 'Accessible'),
    ((select hall_id from cinema.halls where name = 'IMAX 1'), 'A', 1, 'Premium'),
    ((select hall_id from cinema.halls where name = 'IMAX 1'), 'A', 2, 'Premium'),
    ((select hall_id from cinema.halls where name = 'IMAX 1'), 'B', 1, 'Regular'),
    ((select hall_id from cinema.halls where name = 'VIP Hall'), 'A', 1, 'Premium'),
    ((select hall_id from cinema.halls where name = 'VIP Hall'), 'A', 2, 'Premium');

insert into cinema.staff (full_name, staff_role, hall_id, hired_date, salary) values
    ('Alikhan Zholzhanov', 'manager',       (select hall_id from cinema.halls where name = 'Hall A'),  date '2026-02-01', 350000.00),
    ('David Basiev',       'cashier',       (select hall_id from cinema.halls where name = 'Hall A'),  date '2026-02-01', 200000.00),
    ('Ilya Kopytov',       'projectionist', (select hall_id from cinema.halls where name = 'IMAX 1'),  date '2026-03-01', 250000.00),
    ('Albina Marat',       'usher',         (select hall_id from cinema.halls where name = 'Hall B'),  date '2026-02-15', 180000.00),
    ('Gaukhar Marat',      'cashier',       (select hall_id from cinema.halls where name = 'VIP Hall'),date '2026-03-10', 210000.00);

insert into cinema.screenings (movie_id, hall_id, start_time, end_time, price_multiplier) values
    ((select movie_id from cinema.movies where title = 'Inception II'),   (select hall_id from cinema.halls where name = 'IMAX 1'),  timestamp '2026-06-01 10:00:00', timestamp '2026-06-01 12:28:00', 1.50),
    ((select movie_id from cinema.movies where title = 'Inception II'),   (select hall_id from cinema.halls where name = 'IMAX 1'),  timestamp '2026-06-01 15:00:00', timestamp '2026-06-01 17:28:00', 1.50),
    ((select movie_id from cinema.movies where title = 'Nomad Returns'),  (select hall_id from cinema.halls where name = 'Hall A'),  timestamp '2026-06-01 11:00:00', timestamp '2026-06-01 13:00:00', 1.00),
    ((select movie_id from cinema.movies where title = 'Nomad Returns'),  (select hall_id from cinema.halls where name = 'Hall A'),  timestamp '2026-06-01 18:00:00', timestamp '2026-06-01 20:00:00', 1.20),
    ((select movie_id from cinema.movies where title = 'The Lost Signal'),(select hall_id from cinema.halls where name = 'Hall B'),  timestamp '2026-06-02 14:00:00', timestamp '2026-06-02 16:15:00', 1.00),
    ((select movie_id from cinema.movies where title = 'Laugh Out Loud'), (select hall_id from cinema.halls where name = 'Hall A'),  timestamp '2026-06-02 12:00:00', timestamp '2026-06-02 13:35:00', 1.00),
    ((select movie_id from cinema.movies where title = 'Steppe Thunder'), (select hall_id from cinema.halls where name = 'VIP Hall'),timestamp '2026-06-02 19:00:00', timestamp '2026-06-02 20:50:00', 2.00),
    ((select movie_id from cinema.movies where title = 'Steppe Thunder'), (select hall_id from cinema.halls where name = '4DX Hall'),timestamp '2026-06-03 16:00:00', timestamp '2026-06-03 17:50:00', 1.80),
    ((select movie_id from cinema.movies where title = 'Inception II'),   (select hall_id from cinema.halls where name = 'Hall A'),  timestamp '2026-06-03 20:00:00', timestamp '2026-06-03 22:28:00', 1.20),
    ((select movie_id from cinema.movies where title = 'Nomad Returns'),  (select hall_id from cinema.halls where name = 'Hall B'),  timestamp '2026-06-04 10:00:00', timestamp '2026-06-04 12:00:00', 1.00);

insert into cinema.tickets (screening_id, customer_id, seat_id, final_price, status) values
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-01 10:00:00'),
        (select customer_id  from cinema.customers  where email = 'elnazar.amanzhan@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'IMAX 1'   and s.row_letter = 'A' and s.seat_number = 1),
        2250.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-01 10:00:00'),
        (select customer_id  from cinema.customers  where email = 'amina.kurmangazy@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'IMAX 1'   and s.row_letter = 'A' and s.seat_number = 2),
        2250.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-01 11:00:00'),
        (select customer_id  from cinema.customers  where email = 'adeliya.umbetalieva@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'Hall A'   and s.row_letter = 'A' and s.seat_number = 1),
        1200.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-01 11:00:00'),
        (select customer_id  from cinema.customers  where email = 'alikhan.salimov@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'Hall A'   and s.row_letter = 'A' and s.seat_number = 2),
        1200.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-01 18:00:00'),
        (select customer_id  from cinema.customers  where email = 'aziza.erbolatkyzy@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'Hall A'   and s.row_letter = 'A' and s.seat_number = 3),
        1440.00, 'cancelled'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-02 14:00:00'),
        (select customer_id  from cinema.customers  where email = 'anuar.kuanysh@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'IMAX 1'   and s.row_letter = 'B' and s.seat_number = 1),
        1800.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-02 19:00:00'),
        (select customer_id  from cinema.customers  where email = 'nurmuhammed.kuanyshkali@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'VIP Hall' and s.row_letter = 'A' and s.seat_number = 1),
        2600.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-02 19:00:00'),
        (select customer_id  from cinema.customers  where email = 'karina.sharonova@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'VIP Hall' and s.row_letter = 'A' and s.seat_number = 2),
        2600.00, 'confirmed'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-03 20:00:00'),
        (select customer_id  from cinema.customers  where email = 'zhansaya.atlas@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'Hall A'   and s.row_letter = 'B' and s.seat_number = 1),
        1500.00, 'used'
    ),
    (
        (select screening_id from cinema.screenings where start_time = timestamp '2026-06-03 20:00:00'),
        (select customer_id  from cinema.customers  where email = 'rasul.orazakhay@mail.kz'),
        (select s.seat_id from cinema.seats s join cinema.halls h on h.hall_id = s.hall_id where h.name = 'Hall A'   and s.row_letter = 'B' and s.seat_number = 2),
        1500.00, 'confirmed'
    );

insert into cinema.payments (ticket_id, amount, service_fee, method, status) values
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'elnazar.amanzhan@mail.kz'        limit 1), 2250.00, 0.00, 'card',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'amina.kurmangazy@mail.kz'        limit 1), 2250.00, 0.00, 'online', 'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'adeliya.umbetalieva@mail.kz'     limit 1), 1200.00, 0.00, 'cash',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'alikhan.salimov@mail.kz'         limit 1), 1200.00, 0.00, 'card',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'aziza.erbolatkyzy@mail.kz'       limit 1), 1440.00, 0.00, 'online', 'refunded'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'anuar.kuanysh@mail.kz'           limit 1), 1800.00, 0.00, 'card',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'nurmuhammed.kuanyshkali@mail.kz' limit 1), 2600.00, 0.00, 'card',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'karina.sharonova@mail.kz'        limit 1), 2600.00, 0.00, 'cash',   'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'zhansaya.atlas@mail.kz'          limit 1), 1500.00, 0.00, 'online', 'paid'),
    ((select t.ticket_id from cinema.tickets t join cinema.customers c on c.customer_id = t.customer_id where c.email = 'rasul.orazakhay@mail.kz'         limit 1), 1500.00, 0.00, 'card',   'paid');

-- ===== PART 5: UPDATE + DELETE =====

-- raise VIP screening prices by 10% for premium demand
update cinema.screenings
set price_multiplier = price_multiplier * 1.10
where hall_id = (
    select hall_id from cinema.halls where name = 'VIP Hall'
);

-- refund payments for tickets cancelled by customers
update cinema.payments p
set status = 'refunded'
from cinema.tickets t
where p.ticket_id = t.ticket_id
  and t.status = 'cancelled';

commit;

-- remove cancelled tickets to keep the database clean (rolled back to preserve data for defense)
begin;

delete from cinema.payments
where ticket_id in (
    select ticket_id from cinema.tickets where status = 'cancelled'
)
returning payment_id, ticket_id, status;

delete from cinema.tickets
where status = 'cancelled'
returning ticket_id, customer_id, status;

rollback;

-- ===== PART 6: GRANT + REVOKE =====

-- create roles (drop first to make the script re-runnable)
drop role if exists cinema_readonly;
drop role if exists cinema_writer;
create role cinema_readonly;
create role cinema_writer;

-- cinema_readonly: for managers who audit schedules and sales reports
grant usage on schema cinema to cinema_readonly;
grant select on all tables in schema cinema to cinema_readonly;

-- cinema_writer: for cashiers who sell tickets and register payments
grant usage on schema cinema to cinema_writer;
grant insert, update on cinema.tickets  to cinema_writer;
grant insert, update on cinema.payments to cinema_writer;

-- cashiers must not edit payment records after they are submitted
revoke update on cinema.payments from cinema_writer;

commit;
