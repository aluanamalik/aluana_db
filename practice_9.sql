create database practice_9;

---Part A

DROP TABLE IF EXISTS rentals, bikes;
CREATE TABLE bikes (
bike_id INT PRIMARY KEY, model VARCHAR(30) NOT NULL,
daily_rate NUMERIC(6,2) NOT NULL);
CREATE TABLE rentals (
rental_id INT PRIMARY KEY, bike_id INT NOT NULL REFERENCES bikes(bike_id),
member VARCHAR(30) NOT NULL, days INT, fee NUMERIC(8,2));
INSERT INTO bikes VALUES
(1,'City Cruiser',4.50), (2,'Mountain X',7.00),
(3,'Road Sprint',9.25), (4,'Folding Mini',3.75);
INSERT INTO rentals VALUES
(1,1,'Aisha',3,13.50), (2,2,'Aisha',5,35.00), (3,3,'Daniyar',2,18.50),
(4,1,'Daniyar',7,31.50), (5,2,'Marta',4,28.00), (6,3,'Marta',8,74.00),
(7,4,'Omar',6,22.50), (8,1,'Aisha',1,4.50), (9,2,'Omar',NULL,NULL);




---1
CREATE OR REPLACE FUNCTION member_stats(p_member VARCHAR,
OUT rental_cnt INT, OUT total_fee NUMERIC, OUT longest INT) AS $$
BEGIN
SELECT COUNT(*), COALESCE(SUM(fee),0), MAX(days) INTO rental_cnt, total_fee, longest
FROM rentals WHERE member = p_member;
END; $$ LANGUAGE plpgsql;
SELECT member_stats('Aisha');
SELECT * FROM member_stats('Aisha');
SELECT * FROM member_stats('Omar');


-- select member_stats gives one composite value
    ----



--2

CREATE OR REPLACE FUNCTION fee_total(p_member VARCHAR) RETURNS NUMERIC AS $$
BEGIN RETURN (SELECT COALESCE(SUM(fee),0) FROM rentals WHERE member = p_member); END; $$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION fee_total(p_member VARCHAR, p_min_days INT DEFAULT 4)
RETURNS NUMERIC AS $$
BEGIN RETURN (SELECT COALESCE(SUM(fee),0) FROM rentals
WHERE member = p_member AND days >= p_min_days); END; $$ LANGUAGE plpgsql;
SELECT fee_total('Aisha');
DROP FUNCTION fee_total(VARCHAR);
SELECT fee_total('Aisha');

---  ERROR: function fee_total(unknown) is not unique
  ---Hint: Could not choose a best candidate function. You might need to add explicit type casts.
  drop function fee_total(p_member VARCHAR)

  select fee_total('Aisha');

--- after the drop default value fee_total 35
---not 53 because only rentals with days <=4 are counted


--3

CREATE OR REPLACE FUNCTION bikes_over(p_rate NUMERIC)
RETURNS TABLE (bike_id INT, model VARCHAR) AS $$
BEGIN
RETURN QUERY SELECT bike_id, model FROM bikes WHERE daily_rate >= p_rate;
END; $$ LANGUAGE plpgsql;
SELECT * FROM bikes_over(7.00);

--- ERROR: column reference "bike_id" is ambiguous
 ---- Detail: It could refer to either a PL/pgSQL variable or a table column.
 ---- Where: PL/pgSQL function bikes_over(numeric) line 3 at RETURN QUERY



---- first way fix: rename output
drop function if exists bikes_over(p_rate NUMERIC);

create or replace function bikes_over(p_rate numeric)
returns table (bike_id int, model varchar) as $$
begin
    return query select bike_id, model
    from bikes
    where daily_rate >= p_rate;
end; $$ language plpgsql;

select* from bikes_over (7.00);

