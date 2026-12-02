{# Calendar covering every TPC-H date (orders from 1992, planned receipts into early 1999). #}
with digits as (
    select 0 as d union all select 1 union all select 2 union all select 3 union all select 4
    union all select 5 union all select 6 union all select 7 union all select 8 union all select 9
),

numbers as (
    select a.d + 10 * b.d + 100 * c.d + 1000 * e.d as n
    from digits a cross join digits b cross join digits c cross join digits e
),

days as (
    select cast({{ dbt.dateadd('day', 'n', "cast('1992-01-01' as date)") }} as date) as date_day
    from numbers
)

select
    date_day,
    extract(year from date_day)                       as year_number,
    extract(quarter from date_day)                    as quarter_number,
    extract(month from date_day)                      as month_number,
    cast(date_trunc('month', date_day) as date)       as month_start,
    date_day <= {{ as_of_date() }}                    as is_on_or_before_as_of
from days
where date_day <= cast('1999-12-31' as date)
