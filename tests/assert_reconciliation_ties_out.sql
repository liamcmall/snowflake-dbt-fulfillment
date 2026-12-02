-- Fails if any row in the reconciliation table has a non-zero difference.
select * from {{ ref('rpt_reconciliation') }}
where difference <> 0 or difference is null
