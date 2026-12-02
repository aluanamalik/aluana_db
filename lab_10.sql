create database lab_10;


--3.1

drop table if exists accounts cascade;
drop table if exists products cascade;

create table accounts (
    id      serial primary key,
    name    varchar(100) not null,
    balance decimal(10, 2) default 0.00
);

create table products (
    id      serial primary key,
    shop    varchar(100) not null,
    product varchar(100) not null,
    price   decimal(10, 2) not null
);

insert into accounts (name, balance) values
    ('Alice', 1000.00),
    ('Bob', 500.00),
    ('Wally', 750.00);

insert into products (shop, product, price) values
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

select * from accounts order by id;
select * from products order by id;


--3.2
--task 1

begin;
update accounts set balance = balance - 100.00
where name = 'Alice';
update accounts set balance = balance + 100.00
where name = 'Bob';
commit;

select * from accounts order by id;
-- Q: a) What are the balances of Alice and Bob after the transaction?
-- A: alice 900 bob 600
-- Q: b) Why is it important to group these two UPDATE statements in a single transaction?
-- A: so both happen or none. if only one happens money disappears or appears from nowhere
-- Q: c) What would happen if the system crashed between the two UPDATE statements without a transaction?
-- A: alice loses 100 but bob never gets it so the money is lost


--3.3
--task 2

begin;
update accounts set balance = balance - 500.00
where name = 'Alice';
select * from accounts where name = 'Alice';
rollback;
select * from accounts where name = 'Alice';
-- Q: a) What was Alice's balance after the UPDATE but before ROLLBACK?
-- A: 400
-- Q: b) What is Alice's balance after ROLLBACK?
-- A: 900 because rollback undid the update
-- Q: c) In what situations would you use ROLLBACK in a real application?
-- A: when there is an error or the user cancels so the data does not get changed wrong


--3.4
--task 3

begin;
update accounts set balance = balance - 100.00
where name = 'Alice';
savepoint my_savepoint;
update accounts set balance = balance + 100.00
where name = 'Bob';
rollback to my_savepoint;
update accounts set balance = balance + 100.00
where name = 'Wally';
commit;

select * from accounts order by id;
-- Q: a) After COMMIT, what are the balances of Alice, Bob, and Wally?
-- A: alice 800 bob 600 wally 850
-- Q: b) Was Bob's account ever credited? Why or why not in the final state?
-- A: yes for a second inside the transaction but rollback to savepoint undid it so bob is still 600 at the end
-- Q: c) What is the advantage of using SAVEPOINT over starting a new transaction?
-- A: you undo only the wrong step and keep the good ones alice -100 stays so no need to start all over


--3.5
--task 4

-- scenario A read committed
-- step 1 terminal 1
begin transaction isolation level read committed;
select * from products where shop = 'Joe''s Shop';

-- step 2 terminal 2
begin;
delete from products where shop = 'Joe''s Shop';
insert into products (shop, product, price)
values ('Joe''s Shop', 'Fanta', 3.50);
commit;

-- step 3 terminal 1
select * from products where shop = 'Joe''s Shop';
commit;
-- Q: a) In Scenario A, what data does Terminal 1 see before and after Terminal 2 commits?
-- A: before commit it sees coke 2.50 and pepsi 3.00. after terminal 2 commits it sees only fanta 3.50 because read committed shows the newest committed data each select

-- reset products before scenario B
delete from products where shop = 'Joe''s Shop';
insert into products (shop, product, price) values
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

-- scenario B serializable
-- step 1 terminal 1
begin transaction isolation level serializable;
select * from products where shop = 'Joe''s Shop';

-- step 2 terminal 2
begin;
delete from products where shop = 'Joe''s Shop';
insert into products (shop, product, price)
values ('Joe''s Shop', 'Fanta', 3.50);
commit;

-- step 3 terminal 1
select * from products where shop = 'Joe''s Shop';
commit;
select * from products where shop = 'Joe''s Shop';
-- Q: b) In Scenario B, what data does Terminal 1 see?
-- A: both selects show coke and pepsi. terminal 1 sees the data from the start of its transaction. fanta shows up only after its own commit
-- Q: c) Explain the difference in behavior between READ COMMITTED and SERIALIZABLE.
-- A: read committed gives new data on each select. serializable keeps one same view for the whole transaction


--3.6
--task 5

-- now products holds only Fanta 3.50
-- step 1 terminal 1
begin transaction isolation level repeatable read;
select max(price), min(price) from products
where shop = 'Joe''s Shop';

-- step 2 terminal 2
begin;
insert into products (shop, product, price)
values ('Joe''s Shop', 'Sprite', 4.00);
commit;

-- step 3 terminal 1
select max(price), min(price) from products
where shop = 'Joe''s Shop';
commit;
-- Q: a) Does Terminal 1 see the new product inserted by Terminal 2?
-- A: no. both selects show max 3.50 and min 3.50 because repeatable read keeps the same snapshot
-- Q: b) What is a phantom read?
-- A: the same select gives new rows the second time because another transaction added a row and committed it
-- Q: c) Which isolation level prevents phantom reads?
-- A: serializable. in postgres repeatable read also works


--3.7
--task 6

-- step 1 terminal 1
begin transaction isolation level read uncommitted;
select * from products where shop = 'Joe''s Shop';

-- step 2 terminal 2
begin;
update products set price = 99.99
where product = 'Fanta';

-- step 3 terminal 1 terminal 2 has not committed yet
select * from products where shop = 'Joe''s Shop';

-- step 4 terminal 2
rollback;

-- step 5 terminal 1
select * from products where shop = 'Joe''s Shop';
commit;
-- Q: a) Did Terminal 1 see the price of 99.99? Why is this problematic?
-- A: no. in postgres read uncommitted works like read committed so 99.99 is not shown
-- Q: b) What is a dirty read?
-- A: reading data that another transaction changed but did not commit yet
-- Q: c) Why should READ UNCOMMITTED be avoided in most applications?
-- A: the data can disappear after rollback so the results are wrong


--4

---exercise 1
-- transfer 200 from Bob to Wally only if Bob has enough money
begin;

do $$
declare
    bob_balance numeric;
begin
    select balance into bob_balance
    from accounts
    where name = 'Bob'
    for update;

    if bob_balance < 200.00 then
        raise exception 'not enough money on Bob account: %', bob_balance;
    end if;

    update accounts set balance = balance - 200.00 where name = 'Bob';
    update accounts set balance = balance + 200.00 where name = 'Wally';
end;
$$;

commit;
-- if there is not enough money the do block raises an error and the transaction is aborted then i run rollback
-- rollback;

select * from accounts order by id;
-- Bob 400.00 and Wally 1050.00 after the transfer

---exercise 2
begin;

insert into products (shop, product, price)
values ('Joe''s Shop', 'Lemonade', 2.00);
savepoint sp_after_insert;

update products set price = 2.80
where product = 'Lemonade';
savepoint sp_after_update;

delete from products where product = 'Lemonade';

rollback to sp_after_insert;
commit;

select * from products order by id;
-- final state: Lemonade is in the table with price 2.00 because rollback to the first savepoint undid the update and the delete but kept the insert
-- Fanta 3.50 and Sprite 4.00 are also there

---exercise 3
-- two users withdraw 700 from Alice at the same time
-- prepare
update accounts set balance = 1000.00 where name = 'Alice';

-- case 1 read committed with check first and update after
-- step 1 terminal 1
begin transaction isolation level read committed;
select balance from accounts where name = 'Alice';
-- sees 1000 so withdrawal 700 looks ok

-- step 2 terminal 2
begin transaction isolation level read committed;
select balance from accounts where name = 'Alice';
-- also sees 1000 so also looks ok

-- step 3 terminal 1
update accounts set balance = balance - 700.00 where name = 'Alice';
commit;

-- step 4 terminal 2
update accounts set balance = balance - 700.00 where name = 'Alice';
commit;
select balance from accounts where name = 'Alice';
-- result -400.00 because the check was done on old data so the account went negative

-- case 2 repeatable read or serializable
update accounts set balance = 1000.00 where name = 'Alice';
-- step 1 terminal 1
begin transaction isolation level repeatable read;
select balance from accounts where name = 'Alice';

-- step 2 terminal 2
begin transaction isolation level repeatable read;
select balance from accounts where name = 'Alice';

-- step 3 terminal 1
update accounts set balance = balance - 700.00 where name = 'Alice';
commit;

-- step 4 terminal 2
update accounts set balance = balance - 700.00 where name = 'Alice';
-- ERROR:  could not serialize access due to concurrent update
rollback;
select balance from accounts where name = 'Alice';
-- result 300.00 only one withdrawal succeeded and the second one must be retried

-- case 3 read committed with select for update
update accounts set balance = 1000.00 where name = 'Alice';
-- step 1 terminal 1
begin;
select balance from accounts where name = 'Alice' for update;
update accounts set balance = balance - 700.00 where name = 'Alice';
commit;

-- step 2 terminal 2 started right after step 1 select
begin;
select balance from accounts where name = 'Alice' for update;
-- waits until terminal 1 commits then sees 300 so the app can refuse the withdrawal
rollback;
-- conclusion: read committed alone allows a wrong result repeatable read and serializable stop it with an error and for update makes the second user wait and see the right balance

---exercise 4
drop table if exists sells;
create table sells (
    shop    varchar(100),
    product varchar(100),
    price   numeric(10, 2)
);
insert into sells values
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

-- problem without transactions
-- step 1 Sally
select max(price) from sells where shop = 'Joe''s Shop';
-- gives 3.00

-- step 2 Joe
delete from sells where shop = 'Joe''s Shop';
insert into sells values ('Joe''s Shop', 'Fanta', 3.50);

-- step 3 Sally
select min(price) from sells where shop = 'Joe''s Shop';
-- gives 3.50 so Sally sees max 3.00 and min 3.50 and max is less than min

-- reset
delete from sells where shop = 'Joe''s Shop';
insert into sells values
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

-- fix with transactions
-- step 1 Sally terminal 1
begin transaction isolation level repeatable read;
select max(price) from sells where shop = 'Joe''s Shop';
-- 3.00

-- step 2 Joe terminal 2
begin;
delete from sells where shop = 'Joe''s Shop';
insert into sells values ('Joe''s Shop', 'Fanta', 3.50);
commit;

-- step 3 Sally terminal 1
select min(price) from sells where shop = 'Joe''s Shop';
-- 2.50 so max 3.00 and min 2.50 are from the same moment and consistent
commit;
-- note: with read committed inside a transaction the problem can still happen so use repeatable read or serializable for Sally


--5

-- Q: 1. Explain each ACID property with a practical example.
-- A: atomic all or nothing like a money transfer
--    consistent constraints stay true like balance cant go negative
--    isolated transactions dont mess with each other
--    durable data stays after commit even if the server crashes

-- Q: 2. What is the difference between COMMIT and ROLLBACK?
-- A: commit saves the changes rollback cancels them

-- Q: 3. When would you use a SAVEPOINT instead of a full ROLLBACK?
-- A: when only the last step is wrong so i go back to the savepoint and keep the first steps

-- Q: 4. Compare and contrast the four SQL isolation levels.
-- A: serializable is the strictest. repeatable read keeps the same data inside the transaction. read committed sees only committed data but it can change between selects. read uncommitted can see uncommitted data but in postgres it works like read committed

-- Q: 5. What is a dirty read and which isolation level allows it?
-- A: dirty read is reading uncommitted data of another transaction. only read uncommitted allows it in the standard

-- Q: 6. What is a non-repeatable read? Give an example scenario.
-- A: non repeatable read is when you read the same row twice and it changed because another transaction updated and committed it. for example coke 2.50 then 3.00. possible in read committed

-- Q: 7. What is a phantom read? Which isolation levels prevent it?
-- A: phantom read is when the same query gives new rows the second time. serializable prevents it. in postgres repeatable read too

-- Q: 8. Why might you choose READ COMMITTED over SERIALIZABLE in a high-traffic application?
-- A: read committed is faster and has fewer errors. serializable can give errors and you must retry so busy apps often use read committed

-- Q: 9. Explain how transactions help maintain database consistency during concurrent access.
-- A: transactions give a consistent view and apply all changes together so nobody sees half done work

-- Q: 10. What happens to uncommitted changes if the database system crashes?
-- A: uncommitted changes are lost after a crash. the database goes back to the last commit
