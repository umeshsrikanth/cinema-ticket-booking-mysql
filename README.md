Cinema Ticket Booking System (MySQL 8.0+)

Author: Nachavala Umesh Srikanth (Solo Project)
Batch: DA_08

Project Overview

A relational MySQL 8.0+ database (cinema_ticket_booking) designed to manage multiplex cinema workflows end-to-end — including movie & theatre masters, screen seat maps (Silver, Gold, Recliner), show scheduling with cleaning intervals, 10-minute seat holds, transactional seat booking, food & beverage add-ons, membership discounts, payments, and automated cancellation refunds.

Key Features
Zero Double-Booking: booking_seats uses generated columns (active_show_id, active_seat_id) with a UNIQUE index (uq_active_show_seat) so only one active booking can hold a seat per show while cancelled seats can be re-booked.
10-Minute Seat Holds: seat_holds temporarily reserves seats during checkout via sp_hold_seats and frees expired holds via sp_release_expired_holds.
Automated Business Rules (7 Triggers): Rejects overlapping shows or short cleaning gaps, prevents booking held seats, applies valid membership discounts, adds snack order amounts to booking totals, and generates refunds when a show is cancelled.
Reusable Operations (8 Procedures & 2 Functions): Transactional seat booking (sp_book_seats), snack ordering (sp_add_snacks), cancellations (sp_cancel_booking, sp_cancel_show), daily collections, fn_ticket_price(), and fn_seats_left().
Reporting & Analytics (8 Views, 7 Indexes, 12 Queries): Real-time seat maps, movie collections, seat-category revenue, snack sales, occupancy reports, and scenario validations (including the child-under-5 seating rule).
Tech Stack
Database: MySQL 8.0.16+
Client Tools: MySQL Workbench / MySQL CLI
Documentation & Diagrams: Chen's Notation ER Diagram (cinema_er_diagram_chen.png), Presentation (Cinema_Ticket_Booking_System.pptx)
Database Notes
15 Tables: movies, theatres, screens, seat_categories, seats, shows, customers, memberships, bookings, booking_seats, payments, snack_items, snack_orders, seat_holds, refunds
Database Objects: 7 Triggers · 8 Views · 7 Indexes · 8 Stored Procedures · 2 Functions · 12 Reporting & Scenario Queries
Setup & Run Commands
Open MySQL Workbench (or MySQL CLI) connected to a MySQL 8.0+ server.
Execute the main SQL script:
sql
SOURCE Cinema_Ticket_Booking_System_Corrected.sql;
(Note: The script starts with DROP DATABASE IF EXISTS cinema_ticket_booking; and recreates the schema, triggers, views, procedures, functions, and sample data.)
Run the 12 mandatory reporting and scenario queries at the bottom of the script individually to verify results.
Contributor
Nachavala Umesh Srikanth (DA_08) — Schema design, ER diagram, SQL implementation (tables, triggers, procedures, views, functions, indexes, queries), and presentation.
