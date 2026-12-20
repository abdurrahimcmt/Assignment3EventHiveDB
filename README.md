# EventHive - Event Booking Management System

**PostgreSQL | Batch 8 | Assignment 3**

## Project Overview

EventHive is a PostgreSQL database design for an event booking platform. Organizers create events, and users reserve one or more tickets for events. The database tracks event capacity, booking history, and the amount paid at the time of each booking.

The project demonstrates relational database design, primary and foreign keys, constraints, and SQL reporting.

## Design Considerations

- The database has three tables: `users`, `events`, and `bookings`.
- Users have one of two roles: `attendee` (default) or `organizer`. Either role may book tickets, but organizers cannot book their own events.
- Each event has one organizer; event titles are not required to be unique.
- Each booking belongs to one user and one event. A user may book the same event multiple times.
- Each booking reserves at least one ticket and starts with status `confirmed`; it may later become `cancelled`.
- An event starts with `available_seats = total_seats`. Seats must stay between zero and the positive capacity.
- Confirmed bookings consume seats. Cancellation restores seats without deleting the booking record.
- Prices are nonnegative and stored to two decimal places. A booking's `total_price` is a snapshot of `tickets_booked × event price` at booking time, so later price changes do not alter past totals.
- Every table includes automatically populated `created_at` and `updated_at` timestamps. `updated_at` must be refreshed when records change.
- Email addresses are unique, and passwords are stored as hashes rather than plaintext.

## Database Tables

### Users Table

Stores user accounts, including attendees and organizers.

| Column       | PostgreSQL type                  | Rules                                        |
| ------------ | -------------------------------- | -------------------------------------------- |
| `id`         | `INTEGER` (identity/serial)      | Primary key                                  |
| `name`       | `VARCHAR(50)`                    | Required                                     |
| `email`      | `VARCHAR(50)`                    | Required, unique                             |
| `password`   | `VARCHAR(100)`                   | Required, hashed                             |
| `role`       | `ENUM` (`attendee`, `organizer`) | Required, default `attendee`                 |
| `created_at` | `TIMESTAMPTZ`                    | Required, default `NOW()`                    |
| `updated_at` | `TIMESTAMPTZ`                    | Required, default `NOW()`; refresh on update |

### Events Table

Stores events created by organizers.

| Column            | PostgreSQL type             | Rules                                        |
| ----------------- | --------------------------- | -------------------------------------------- |
| `id`              | `INTEGER` (identity/serial) | Primary key                                  |
| `title`           | `VARCHAR(255)`              | Required                                     |
| `description`     | `TEXT`                      | Required                                     |
| `category`        | `VARCHAR(50)`               | Required                                     |
| `date`            | `TIMESTAMPTZ`               | Required; date and time                      |
| `location`        | `VARCHAR(255)`              | Required                                     |
| `total_seats`     | `INTEGER`                   | Required, greater than 0                     |
| `available_seats` | `INTEGER`                   | Required, between 0 and `total_seats`        |
| `price`           | `NUMERIC(8,2)`              | Required, at least 0.00                      |
| `organizer_id`    | `INTEGER`                   | Required, foreign key to `users(id)`         |
| `created_at`      | `TIMESTAMPTZ`               | Required, default `NOW()`                    |
| `updated_at`      | `TIMESTAMPTZ`               | Required, default `NOW()`; refresh on update |

### Bookings Table

Stores each ticket reservation, including cancelled reservations retained for history.

| Column           | PostgreSQL type                   | Rules                                                  |
| ---------------- | --------------------------------- | ------------------------------------------------------ |
| `id`             | `INTEGER` (identity/serial)       | Primary key                                            |
| `event_id`       | `INTEGER`                         | Required, foreign key to `events(id)`                  |
| `attendee_id`    | `INTEGER`                         | Required, foreign key to `users(id)`; either user role |
| `tickets_booked` | `INTEGER`                         | Required, greater than 0                               |
| `total_price`    | `NUMERIC(8,2)`                    | Required, at least 0; fixed at booking time            |
| `status`         | `ENUM` (`confirmed`, `cancelled`) | Required, default `confirmed`                          |
| `created_at`     | `TIMESTAMPTZ`                     | Required, default `NOW()`                              |
| `updated_at`     | `TIMESTAMPTZ`                     | Required, default `NOW()`; refresh on update           |

## Table Relationships

| Relationship                | Cardinality      | Description                                                                                                                     |
| --------------------------- | ---------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Users → Events              | 1:N              | A user with the organizer role can organize zero or many events; every event has one organizer.                                 |
| Users → Bookings            | 1:N              | A user can make zero or many bookings; every booking belongs to one user.                                                       |
| Events → Bookings           | 1:N              | An event can have zero or many bookings; every booking refers to one event.                                                     |
| Users ↔ Events (attendance) | M:N via Bookings | Users can book multiple events and events can have multiple users. The bookings table connects them and stores booking details. |

## ERD

[View the EventHive ERD on DrawSQL](https://drawsql.app/teams/abdur-rahim/diagrams/eventhive)

The ERD illustrates the three tables, their keys and fields, and the relationships between them.

### Query 1: Booking History (INNER JOIN)

**Requirement:** Return each booking's ID, attendee name, event ID, event title, number of tickets, original total, and status. Include cancelled bookings and sort by booking ID ascending.

**Explanation:** `bookings b` is joined to `events e` using `b.event_id = e.id` and to `users u` using `b.attendee_id = u.id`. Both joins are `INNER JOIN`s. There is no status filter, so cancelled bookings remain in the history. `ORDER BY b.id ASC`.

### Query 2: Events Without Booking History (NOT EXISTS)

**Requirement:** Return the ID, title, and category of events that have never had a booking, ordered by event ID ascending.

**Explanation:** For each event, the subquery looks for any booking with the same `event_id`. `NOT EXISTS` returns the event only when there is no matching booking at all. This means an event with cancelled bookings is still considered to have booking history.

### Query 3: Available Tech Events (WHERE, AND, ORDER BY)

**Requirement:** Find tech events with at least one seat available and a start time on or after February 1, 2027 at 09:00 in Dhaka.

**Explanation:** The `WHERE` clause combines `category = 'tech'`, `available_seats > 0`, and `date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'` using `AND`. The fixed timezone-aware cutoff is not based on the current date. `ORDER BY date, id` sorts by event start time and then by ID, both ascending.

### Query 4: Ticket Sales and Revenue (WHERE, GROUP BY, HAVING, COUNT, SUM)

**Requirement:** Show events with more than two confirmed bookings, including the number of confirmed bookings, total tickets sold, and revenue. Sort by highest revenue, then lowest event ID.

**Explanation:** `INNER JOIN` connects events to their bookings. `WHERE b.status = 'confirmed'` removes cancelled bookings before aggregation. `GROUP BY e.id` groups by the event primary key, so different events sharing a title remain separate. PostgreSQL permits selecting `e.title` because it is functionally dependent on the grouped primary key. `COUNT(b.id)` counts confirmed bookings, `SUM(b.tickets_booked)` totals tickets, and `SUM(b.total_price)` calculates revenue using stored booking totals. `HAVING COUNT(b.id) > 2` keeps only qualifying event groups. `ORDER BY revenue DESC, event_id ASC` applies the required ranking.

## Key Features

- Three-table relational model with primary and foreign keys
- Organizer and attendee roles
- Event capacity and availability constraints
- Multiple-ticket bookings and preserved cancellation history
- Historical booking-price snapshots
- Timestamp fields for record tracking (automatic update requires additional logic)
- SQL reporting requirements covering joins, existence checks, filtering, and aggregation

## Viva Video

**Video link:** (https://drive.google.com/drive/folders/1fJxnjvo_H5vhPJN9vXWApZKHRr2p2Mro?usp=sharing)

## Conclusion

EventHive structures the essential data required for event creation and ticket booking within PostgreSQL. Its relationships enable tracking of booking history and sales reports, while its constraints and documented business rules ensure data consistency.
