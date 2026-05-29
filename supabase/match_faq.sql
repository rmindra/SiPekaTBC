-- Creates/updates the RPC used by Flutter to search FAQ first.
-- Matches the current table schema: faq(id uuid, question text, answer text, keywords text[])

create or replace function public.match_faq(user_message text)
returns table (
  id uuid,
  answer text,
  similarity real
)
language sql
stable
security definer
set search_path = public
as $$
  with q as (
    select lower(trim(user_message)) as query_text
  )
  select
    f.id,
    f.answer,
    greatest(
      case
        when lower(f.question) = q.query_text then 1.0
        when lower(f.question) like '%' || q.query_text || '%' then 0.9
        when q.query_text like '%' || lower(f.question) || '%' then 0.8
        else 0.0
      end,
      coalesce(
        (
          select max(
            case
              when lower(k) = q.query_text then 1.0
              when lower(k) like '%' || q.query_text || '%' then 0.85
              when q.query_text like '%' || lower(k) || '%' then 0.75
              else 0.0
            end
          )
          from unnest(coalesce(f.keywords, array[]::text[])) as k
        ),
        0.0
      )
    )::real as similarity
  from faq f
  cross join q
  where
    lower(f.question) like '%' || q.query_text || '%'
    or q.query_text like '%' || lower(f.question) || '%'
    or exists (
      select 1
      from unnest(coalesce(f.keywords, array[]::text[])) as k
      where lower(k) like '%' || q.query_text || '%'
         or q.query_text like '%' || lower(k) || '%'
    )
  order by similarity desc
  limit 1;
$$;

grant execute on function public.match_faq(text) to anon, authenticated;
