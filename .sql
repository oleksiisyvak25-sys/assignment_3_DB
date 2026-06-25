create table customers (
                           customer_id serial primary key,
                           full_name varchar(100) not null,
                           email varchar(100) unique not null,
                           balance numeric(10,2) default 0
);

create table products (
                          product_id serial primary key,
                          product_name varchar(100) not null,
                          price numeric(10,2) not null,
                          stock_quantity int not null
);

create table orders (
                        order_id serial primary key,
                        customer_id int references customers(customer_id),
                        order_date timestamp default current_timestamp,
                        total_amount numeric(10,2) default 0
);

create table order_items (
                             order_item_id serial primary key,
                             order_id int references orders(order_id),
                             product_id int references products(product_id),
                             quantity int not null,
                             price numeric(10,2) not null
);

create table order_log (
                           log_id serial primary key,
                           order_id int,
                           customer_id int,
                           action varchar(50),
                           log_date timestamp default current_timestamp
);

SELECT * FROM customers;
SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM order_log;

--Task 1
CREATE OR REPLACE FUNCTION calculate_order_total(p_order_id int)
    RETURNS numeric(10,2) AS $$
DECLARE
    v_total_amount numeric(10,2);
BEGIN
    SELECT COALESCE(SUM(quantity * price), 0.00)
    INTO v_total_amount
    FROM order_items
    WHERE order_id = p_order_id;
    RETURN v_total_amount;
END;
$$ LANGUAGE plpgsql;

SELECT calculate_order_total(3) AS test_total;

--Task 2
CREATE OR REPLACE PROCEDURE create_order(p_customer_id int)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        RAISE EXCEPTION 'Customer with ID % does not exist.', p_customer_id;
    END IF;

    INSERT INTO orders (customer_id, order_date, total_amount)
    VALUES (p_customer_id, CURRENT_TIMESTAMP, 0.00);
END;
$$ LANGUAGE plpgsql;

CALL create_order(999);
CALL create_order(4);

--Task 3
CREATE OR REPLACE PROCEDURE add_product_to_order(
    p_order_id INT,
    p_product_id INT,
    p_quantity INT
)
AS $$
DECLARE
    v_current_price NUMERIC(10,2);
    v_current_stock INT;
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than zero. Provided: %', p_quantity;
    END IF;

    SELECT price, stock_quantity
    INTO v_current_price, v_current_stock
    FROM products
    WHERE product_id = p_product_id;

    IF v_current_price IS NULL THEN
        RAISE EXCEPTION 'Product with ID % does not exist.', p_product_id;
    END IF;

    IF v_current_stock < p_quantity THEN
        RAISE EXCEPTION 'Not enough stock for product ID %. Available: %, Requested: %',
            p_product_id, v_current_stock, p_quantity;
    END IF;

    INSERT INTO order_items (order_id, product_id, quantity, price)
    VALUES (p_order_id, p_product_id, p_quantity, v_current_price);

    UPDATE products
    SET stock_quantity = stock_quantity - p_quantity
    where product_id = p_product_id;

END;
$$ LANGUAGE plpgsql;

CALL add_product_to_order(4, 4, -10);
CALL add_product_to_order(4, 4, 50);
CALL add_product_to_order(4, 4, 2);

--Task 4
CREATE OR REPLACE FUNCTION tg_refresh_order_total()
    RETURNS TRIGGER AS $$
DECLARE
    v_order_id INT;
BEGIN
    IF (TG_OP = 'DELETE') THEN
        v_order_id := OLD.order_id;
    ELSE
        v_order_id := NEW.order_id;
    END IF;

    UPDATE orders
    SET total_amount = calculate_order_total(v_order_id)
    WHERE order_id = v_order_id;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE TRIGGER trg_update_order_total
    AFTER INSERT OR UPDATE OR DELETE ON order_items
    FOR EACH ROW
EXECUTE FUNCTION tg_refresh_order_total();

SELECT order_id, total_amount FROM orders WHERE order_id = 4;
CALL add_product_to_order(4, 3, 1);
SELECT order_id, total_amount FROM orders WHERE order_id = 4;

--Task 5
CREATE OR REPLACE FUNCTION tg_log_new_order()
    RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO order_log (order_id, customer_id, action, log_date)
    VALUES (NEW.order_id, NEW.customer_id, 'ORDER_CREATED', CURRENT_TIMESTAMP);

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_order_audit_log
    AFTER INSERT ON orders
    FOR EACH ROW
EXECUTE FUNCTION tg_log_new_order();

CALL create_order(2);
SELECT * FROM order_log;

--Task 6
INSERT INTO customers (full_name, email, balance)
VALUES ('Oleksii Syvak', 'oleksii.syvak.25@kse.org.ua', 10000.00);

INSERT INTO products (product_name, price, stock_quantity)
VALUES ('Guitar', 150.00, 5);

CALL create_order(5);

SELECT * FROM order_log WHERE customer_id = 5;

CALL add_product_to_order(6, 6, 2);

SELECT order_id, customer_id, total_amount FROM orders WHERE order_id = 6;

SELECT product_id, product_name, stock_quantity FROM products WHERE product_id = 6;

--Additional task
explain analyze
select
    oi.order_id,
    p.product_name,
    oi.quantity,
    oi.price,
    oi.quantity * oi.price as item_total
from order_items oi
         join products p on oi.product_id = p.product_id
where oi.order_id = 1;
