-- Sessions that have "arrived" by replay_date: simulates a warehouse that receives data daily.
select * from {{ source('landed', 'fct_sessions') }}
where session_date <= cast('{{ var("replay_date") }}' as date)
