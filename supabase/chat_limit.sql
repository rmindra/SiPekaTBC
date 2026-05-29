-- Chat rate limit for SiPekaTBC.
-- Rule: only applies to Gemini/bot AI requests.
-- FAQ replies remain free and are not counted.

create table if not exists public.chat_rate_limits (
  user_id uuid primary key references auth.users(id) on delete cascade,
  minute_window_start timestamptz not null default timezone('utc', now()),
  minute_count integer not null default 0,
  day_window_start date not null default (timezone('utc', now())::date),
  day_count integer not null default 0,
  updated_at timestamptz not null default timezone('utc', now())
);

create or replace function public.consume_chat_quota()
returns table (
  allowed boolean,
  limit_scope text,
  remaining_minute integer,
  remaining_daily integer,
  retry_after_seconds integer,
  next_reset_at timestamptz,
  message text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_now timestamptz := timezone('utc', now());
  v_minute_start timestamptz := date_trunc('minute', v_now);
  v_day_start date := v_now::date;
  v_row chat_rate_limits%rowtype;
  v_minute_reset timestamptz;
  v_day_reset timestamptz;
begin
  if v_user_id is null then
    raise exception 'AUTH_REQUIRED' using errcode = 'P0001';
  end if;

  insert into chat_rate_limits (
    user_id,
    minute_window_start,
    minute_count,
    day_window_start,
    day_count,
    updated_at
  )
  values (
    v_user_id,
    v_minute_start,
    0,
    v_day_start,
    0,
    v_now
  )
  on conflict (user_id) do nothing;

  select *
  into v_row
  from chat_rate_limits
  where user_id = v_user_id
  for update;

  if v_row.minute_window_start < v_minute_start then
    v_row.minute_window_start := v_minute_start;
    v_row.minute_count := 0;
  end if;

  if v_row.day_window_start < v_day_start then
    v_row.day_window_start := v_day_start;
    v_row.day_count := 0;
  end if;

  v_minute_reset := v_row.minute_window_start + interval '1 minute';
  v_day_reset := date_trunc('day', v_now) + interval '1 day';

  if v_row.day_count >= 5 then
    allowed := false;
    limit_scope := 'day';
    remaining_minute := greatest(1 - v_row.minute_count, 0);
    remaining_daily := 0;
    retry_after_seconds := greatest(extract(epoch from (v_day_reset - v_now))::int, 0);
    next_reset_at := v_day_reset;
    message := format(
      'Batas 5 request ke bot AI per hari tercapai. FAQ tetap bisa dipakai.',
      to_char(v_day_reset at time zone 'Asia/Jakarta', 'HH24:MI')
    );
    return next;
  end if;

  if v_row.minute_count >= 1 then
    allowed := false;
    limit_scope := 'minute';
    remaining_minute := 0;
    remaining_daily := greatest(5 - v_row.day_count, 0);
    retry_after_seconds := greatest(extract(epoch from (v_minute_reset - v_now))::int, 0);
    next_reset_at := v_minute_reset;
    message := format(
      'Batas 1 request ke bot AI per menit tercapai. FAQ tetap bisa dipakai.',
      to_char(v_minute_reset at time zone 'Asia/Jakarta', 'HH24:MI')
    );
    return next;
  end if;

  update chat_rate_limits
  set minute_window_start = v_minute_start,
      minute_count = v_row.minute_count + 1,
      day_window_start = v_day_start,
      day_count = v_row.day_count + 1,
      updated_at = v_now
  where user_id = v_user_id;

  allowed := true;
  limit_scope := null;
  remaining_minute := 0;
  remaining_daily := greatest(5 - (v_row.day_count + 1), 0);
  retry_after_seconds := greatest(extract(epoch from (v_minute_reset - v_now))::int, 0);
  next_reset_at := v_minute_reset;
  message := format(
    'Limit bot AI aktif: 1 request per menit, 5 request per hari. FAQ tetap bebas. Sisa bot request hari ini: %s.',
    remaining_daily
  );
  return next;
end;
$$;

grant execute on function public.consume_chat_quota() to authenticated;
