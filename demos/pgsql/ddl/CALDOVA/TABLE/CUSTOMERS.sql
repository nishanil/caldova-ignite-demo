CREATE TABLE caldova.customers
(
    customer_id varchar(32) NOT NULL,
    full_name varchar(200) NOT NULL,
    CONSTRAINT pk_customers PRIMARY KEY (customer_id)
);
