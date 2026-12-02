CREATE TABLE caldova.home_policies
(
    policy_number varchar(32) NOT NULL,
    customer_id varchar(32) NOT NULL,
    policy_status varchar(20) NOT NULL,
    coverage_start_date timestamp(0) without time zone NOT NULL,
    coverage_end_date timestamp(0) without time zone NOT NULL,
    CONSTRAINT pk_home_policies PRIMARY KEY (policy_number),
    CONSTRAINT ck_home_policies_status
        CHECK (policy_status IN ('Active', 'Inactive')),
    CONSTRAINT ck_home_policies_dates
        CHECK (coverage_end_date >= coverage_start_date)
);
