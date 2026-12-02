-- One-time setup for a Snowflake trial account. Run in a Snowsight worksheet as ACCOUNTADMIN.
-- Creates: a small warehouse with a credit cap, the ANALYTICS database, a role for dbt,
-- a read-only role for Power BI, and a key-pair service user for dbt.
use role accountadmin;

-- 1. Compute, capped so a forgotten query cannot burn the trial credits.
create warehouse if not exists transform_wh
  warehouse_size = xsmall
  auto_suspend = 60
  auto_resume = true
  initially_suspended = true;

create resource monitor if not exists trial_guard
  with credit_quota = 25
  triggers on 75 percent do notify
           on 100 percent do suspend;
alter warehouse transform_wh set resource_monitor = trial_guard;

-- 2. Where dbt builds.
create database if not exists analytics;

-- 3. Roles.
create role if not exists transformer;   -- dbt: builds everything in ANALYTICS
create role if not exists reporter;      -- Power BI: reads marts and reporting only

grant usage on warehouse transform_wh to role transformer;
grant usage on warehouse transform_wh to role reporter;
grant all on database analytics to role transformer;

-- Reporter sees what dbt builds, including schemas created later.
grant usage on database analytics to role reporter;
grant usage on future schemas in database analytics to role reporter;
grant select on future tables in database analytics to role reporter;
grant select on future views in database analytics to role reporter;

-- 4. Source data. Every account can mount Snowflake's sample share.
--    If SNOWFLAKE_SAMPLE_DATA is missing from your Databases list, run this first:
-- create database snowflake_sample_data from share sfc_samples.sample_data;
grant imported privileges on database snowflake_sample_data to role transformer;

-- 5. A service user for dbt that signs in with a key pair instead of a password.
--    Make the key on your machine first (see README), then paste the public key body below.
create user if not exists dbt_svc
  type = service
  default_role = transformer
  default_warehouse = transform_wh
  rsa_public_key = '<paste the public key, without the BEGIN/END lines>';
grant role transformer to user dbt_svc;

-- 6. Let your own login use both roles in Snowsight.
set me = current_user();
grant role transformer to user identifier($me);
grant role reporter to user identifier($me);

-- Check: should return 6,001,215 at SF1.
use role transformer;
use warehouse transform_wh;
select count(*) from snowflake_sample_data.tpch_sf1.lineitem;
