-- EventHive Event Booking Management System · queries.sql
-- Database: PostgreSQL
-- Tables used: users, events, bookings

-- Query 1
-- Booking history: every booking with attendee name and event details.
-- Include cancelled bookings; INNER JOIN across all three tables, booking ID ascending.
SELECT
    b.id AS booking_id,
    u.name AS attendee_name,
    e.id AS event_id,
    e.title AS event_title,
    b.tickets_booked AS tickets_booked,
    b.total_price AS total_price,
    b.status AS status
FROM
    bookings AS b
    INNER JOIN events AS e ON e.id = b.event_id
    INNER JOIN users AS u ON u.id = b.attendee_id
ORDER BY
    b.id ASC;

-- Query 2
-- Events with no booking history, including no cancelled bookings.
-- NOT EXISTS excludes an event if any booking record references it.
SELECT
    e.id AS event_id,
    e.title AS title,
    e.category AS category
FROM
    events AS e
WHERE
    NOT EXISTS (
        SELECT
            1
        FROM
            bookings b
        WHERE
            e.id = b.event_id
    )
ORDER BY
    e.id;

-- Query 3
-- Tech events with available seats starting on or after 1 February 2027,
-- 09:00 Dhaka time (+06). Sort by event start time, then event ID.
SELECT
    id AS event_id,
    title AS title,
    available_seats AS available_seats,
    price AS price
FROM
    events
WHERE
    category = 'tech'
    AND available_seats > 0
    AND date >= timestamptz '2027-02-01 09:00:00+06'
ORDER BY
    date,
    id;

    -- Query 4
-- Events with more than two confirmed bookings: booking count, tickets and revenue.
-- WHERE excludes cancelled bookings before grouping; HAVING filters groups.
-- Group by event ID to keep different events with the same title separate.
SELECT
    e.id AS event_id,
    e.title AS title,
    COUNT(b.id) AS confirmed_bookings,
    SUM(b.tickets_booked) AS tickets_sold,
    SUM(b.total_price) AS revenue
FROM
    events AS e
    INNER JOIN bookings AS b ON e.id = b.event_id
WHERE
    b.status = 'confirmed'
GROUP BY
    e.id, e.title
HAVING
    COUNT(b.id) > 2
ORDER BY
    revenue DESC,
    event_id ASC;