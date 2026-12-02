{{ config(materialized='table') }}

select * from {{ ref('int_order_lines__fulfillment') }}
