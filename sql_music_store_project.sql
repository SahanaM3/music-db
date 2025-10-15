-- SQL Music Store Project Script
-- Schema + Sample Data + Queries

-- Drop existing tables (to avoid conflicts if rerun)
DROP TABLE IF EXISTS invoice_line;
DROP TABLE IF EXISTS invoice;
DROP TABLE IF EXISTS track;
DROP TABLE IF EXISTS album;
DROP TABLE IF EXISTS artist;
DROP TABLE IF EXISTS genre;
DROP TABLE IF EXISTS customer;
DROP TABLE IF EXISTS employee;

-- =======================
-- Schema (DDL)
-- =======================

CREATE TABLE employee (
  employee_id INTEGER PRIMARY KEY,
  first_name TEXT,
  last_name TEXT,
  job_title TEXT,
  levels INTEGER
);

CREATE TABLE customer (
  customer_id INTEGER PRIMARY KEY,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  country TEXT,
  city TEXT
);

CREATE TABLE artist (
  artist_id INTEGER PRIMARY KEY,
  name TEXT
);

CREATE TABLE album (
  album_id INTEGER PRIMARY KEY,
  title TEXT,
  artist_id INTEGER REFERENCES artist(artist_id)
);

CREATE TABLE genre (
  genre_id INTEGER PRIMARY KEY,
  name TEXT
);

CREATE TABLE track (
  track_id INTEGER PRIMARY KEY,
  name TEXT,
  album_id INTEGER REFERENCES album(album_id),
  genre_id INTEGER REFERENCES genre(genre_id),
  milliseconds INTEGER
);

CREATE TABLE invoice (
  invoice_id INTEGER PRIMARY KEY,
  customer_id INTEGER REFERENCES customer(customer_id),
  invoice_date DATE,
  billing_country TEXT,
  billing_city TEXT,
  total NUMERIC(10,2)
);

CREATE TABLE invoice_line (
  invoice_line_id INTEGER PRIMARY KEY,
  invoice_id INTEGER REFERENCES invoice(invoice_id),
  track_id INTEGER REFERENCES track(track_id),
  unit_price NUMERIC(6,2),
  quantity INTEGER
);

-- =======================
-- Sample Data
-- =======================

INSERT INTO employee VALUES (1,'Alice','Wong','Junior Developer',1);
INSERT INTO employee VALUES (2,'Bob','Thomas','Senior Developer',4);
INSERT INTO employee VALUES (3,'Carol','Diaz','Lead Manager',5);
INSERT INTO employee VALUES (4,'Daniel','Lee','CTO',10);

INSERT INTO customer VALUES (1,'John','Smith','john.smith@example.com','USA','Seattle');
INSERT INTO customer VALUES (2,'Maria','Garcia','maria.garcia@example.com','Spain','Madrid');
INSERT INTO customer VALUES (3,'Wei','Zhang','wei.zhang@example.com','China','Beijing');
INSERT INTO customer VALUES (4,'Priya','Kumar','priya.kumar@example.com','India','Mumbai');

INSERT INTO artist VALUES (1,'The Rockers');
INSERT INTO artist VALUES (2,'Smooth Jazz Band');
INSERT INTO artist VALUES (3,'Pop Stars');

INSERT INTO album VALUES (1,'Rocking Hits',1);
INSERT INTO album VALUES (2,'Jazz Nights',2);
INSERT INTO album VALUES (3,'Pop Album',3);

INSERT INTO genre VALUES (1,'Rock');
INSERT INTO genre VALUES (2,'Jazz');
INSERT INTO genre VALUES (3,'Pop');

INSERT INTO track VALUES (1,'Rock Song A',1,1,210000);
INSERT INTO track VALUES (2,'Rock Ballad',1,1,250000);
INSERT INTO track VALUES (3,'Jazz Improvisation',2,2,300000);
INSERT INTO track VALUES (4,'Smooth Groove',2,2,230000);
INSERT INTO track VALUES (5,'Pop Hit',3,3,200000);

INSERT INTO invoice VALUES (1,1,'2025-08-01','USA','Seattle',9.98);
INSERT INTO invoice VALUES (2,1,'2025-08-10','USA','Seattle',19.96);
INSERT INTO invoice VALUES (3,2,'2025-07-03','Spain','Madrid',3.99);
INSERT INTO invoice VALUES (4,3,'2025-06-21','China','Beijing',5.98);
INSERT INTO invoice VALUES (5,4,'2025-08-22','India','Mumbai',11.97);

INSERT INTO invoice_line VALUES (1,1,1,0.99,1);
INSERT INTO invoice_line VALUES (2,1,5,0.99,1);
INSERT INTO invoice_line VALUES (3,2,1,0.99,2);
INSERT INTO invoice_line VALUES (4,3,3,0.99,1);
INSERT INTO invoice_line VALUES (5,4,4,0.99,1);
INSERT INTO invoice_line VALUES (6,5,2,0.99,3);

-- =======================
-- Queries (Easy)
-- =======================

-- Q1: Most senior employee
SELECT * FROM employee ORDER BY levels DESC LIMIT 1;

-- Q2: Countries with most invoices
SELECT billing_country, COUNT(*) AS invoice_count
FROM invoice GROUP BY billing_country ORDER BY invoice_count DESC;

-- Q3: Top 3 invoice totals
SELECT invoice_id, customer_id, total FROM invoice ORDER BY total DESC LIMIT 3;

-- Q4: City with highest invoice total
SELECT billing_city, SUM(total) AS total_by_city
FROM invoice GROUP BY billing_city ORDER BY total_by_city DESC LIMIT 1;

-- Q5: Customer who spent the most
SELECT c.customer_id, c.first_name, c.last_name, SUM(i.total) AS total_spent
FROM customer c JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name ORDER BY total_spent DESC LIMIT 1;

-- =======================
-- Queries (Moderate)
-- =======================

-- Q1: Customers who listen to Rock music
SELECT DISTINCT c.email, c.first_name, c.last_name
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE g.name = 'Rock';

-- Q2: Top 10 Rock artists by track count
SELECT ar.artist_id, ar.name, COUNT(t.track_id) AS rock_track_count
FROM artist ar
JOIN album al ON ar.artist_id = al.artist_id
JOIN track t ON al.album_id = t.album_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE g.name = 'Rock'
GROUP BY ar.artist_id, ar.name
ORDER BY rock_track_count DESC
LIMIT 10;

-- Q3: Tracks longer than average
SELECT name, milliseconds FROM track
WHERE milliseconds > (SELECT AVG(milliseconds) FROM track);

-- =======================
-- Queries (Advanced)
-- =======================

-- Q1: Customer spending by artist
WITH artist_earnings AS (
  SELECT il.invoice_id, ar.artist_id, ar.name AS artist_name,
         SUM(il.unit_price * il.quantity) AS earnings
  FROM invoice_line il
  JOIN invoice inv ON il.invoice_id = inv.invoice_id
  JOIN track t ON il.track_id = t.track_id
  JOIN album a ON t.album_id = a.album_id
  JOIN artist ar ON a.artist_id = ar.artist_id
  GROUP BY il.invoice_id, ar.artist_id, ar.name
), customer_artist AS (
  SELECT c.customer_id, c.first_name, c.last_name,
         ae.artist_id, ae.artist_name,
         SUM(ae.earnings) AS total_spent
  FROM artist_earnings ae
  JOIN invoice i ON ae.invoice_id = i.invoice_id
  JOIN customer c ON i.customer_id = c.customer_id
  GROUP BY c.customer_id, c.first_name, c.last_name, ae.artist_id, ae.artist_name
)
SELECT * FROM customer_artist ORDER BY customer_id, total_spent DESC;

-- Q2: Most popular genre by country
WITH country_genre_count AS (
  SELECT i.billing_country, g.genre_id, g.name AS genre_name, COUNT(*) AS purchases
  FROM invoice i
  JOIN invoice_line il ON i.invoice_id = il.invoice_id
  JOIN track t ON il.track_id = t.track_id
  JOIN genre g ON t.genre_id = g.genre_id
  GROUP BY i.billing_country, g.genre_id, g.name
), ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY billing_country ORDER BY purchases DESC) AS rn
  FROM country_genre_count
)
SELECT billing_country, genre_name, purchases
FROM ranked WHERE rn = 1 ORDER BY billing_country;

-- Q3: Top-spending customer per country
WITH customer_country_spend AS (
  SELECT c.customer_id, c.first_name, c.last_name, i.billing_country,
         SUM(i.total) AS total_spent
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  GROUP BY c.customer_id, c.first_name, c.last_name, i.billing_country
), ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY billing_country ORDER BY total_spent DESC) AS rn
  FROM customer_country_spend
)
SELECT billing_country, customer_id, first_name, last_name, total_spent
FROM ranked WHERE rn = 1 ORDER BY billing_country;
