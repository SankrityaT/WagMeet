-- WagMeet's whole server: a post room.
--
-- It keeps sealed envelopes for a few hours. There are no accounts, no names, no dogs, no
-- parks, no locations and no list of who knows whom, because none of that is ever sent here.
-- The phones seal every envelope before it leaves (Packages/WagKit/Sources/WagCore/Channel.swift).
--
-- Nothing below can be read or written as a table by the app. It can only call the three
-- functions at the bottom, and to use them you must already know a box's address, which is 32
-- bytes that only two phones in the world can work out.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table private.drops (
    box        bytea primary key check (octet_length(box) = 32),
    -- Every envelope is exactly this big, so its size gives nothing away.
    body       bytea not null check (octet_length(body) = 284),
    expires_at timestamptz not null
);
create index drops_expiry on private.drops (expires_at);
alter table private.drops enable row level security;
alter table private.drops force row level security;

-- Enough to stop one phone filling the room, and no more: a scrambled network address and a
-- count, thrown away within the hour. The scramble key changes daily.
create table private.callers (
    who    bytea not null,
    bucket timestamptz not null,
    calls  int not null default 1,
    primary key (who, bucket)
);
alter table private.callers enable row level security;
alter table private.callers force row level security;

create table private.salt (day date primary key, value bytea not null);
alter table private.salt enable row level security;
alter table private.salt force row level security;

revoke all on all tables in schema private from public, anon, authenticated;

create or replace function private.sweep() returns void
language sql security definer set search_path = '' as $$
    delete from private.drops where expires_at <= now();
    delete from private.callers where bucket < now() - interval '1 hour';
    delete from private.salt where day < current_date;
$$;

create or replace function private.count_call(weight int) returns void
language plpgsql security definer set search_path = '' as $$
declare
    address text := split_part(coalesce(nullif(current_setting('request.headers', true), '')::json ->> 'x-forwarded-for', 'unknown'), ',', 1);
    today bytea;
    total int;
begin
    insert into private.salt (day, value)
    values (current_date, decode(replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), 'hex'))
    on conflict (day) do nothing;
    select value into today from private.salt where day = current_date;

    insert into private.callers (who, bucket, calls)
    values (sha256(today || convert_to(address, 'UTF8')), date_bin('10 minutes', now(), timestamptz '2026-01-01'), weight)
    on conflict (who, bucket) do update set calls = private.callers.calls + excluded.calls
    returning calls into total;

    if total > 3000 then
        raise exception 'slow down' using errcode = 'PT429';
    end if;
end $$;

-- Leave an envelope. A new one replaces the old one: there is never a history.
create or replace function public.drop_put(p_box text, p_body text, p_seconds int) returns void
language plpgsql security definer set search_path = '' as $$
begin
    if p_box !~ '^[0-9a-f]{64}$' or length(p_body) > 400 then
        raise exception 'bad envelope' using errcode = '22023';
    end if;
    perform private.count_call(3);
    if random() < 0.05 then perform private.sweep(); end if;
    insert into private.drops (box, body, expires_at)
    values (decode(p_box, 'hex'), decode(p_body, 'base64'),
            now() + make_interval(secs => least(greatest(coalesce(p_seconds, 0), 60), 57600)))
    on conflict (box) do update set body = excluded.body, expires_at = excluded.expires_at;
end $$;

-- Look in boxes you know the address of.
create or replace function public.drop_get(p_boxes text[]) returns table (box text, body text)
language plpgsql security definer set search_path = '' as $$
begin
    if coalesce(cardinality(p_boxes), 0) > 200 then
        raise exception 'too many boxes' using errcode = '22023';
    end if;
    perform private.count_call(1);
    return query
        select encode(d.box, 'hex'), translate(encode(d.body, 'base64'), E'\n', '')
        from private.drops d
        where d.expires_at > now()
          and d.box in (select decode(b, 'hex') from unnest(p_boxes) b where b ~ '^[0-9a-f]{64}$');
end $$;

-- Take envelopes back.
create or replace function public.drop_empty(p_boxes text[]) returns void
language plpgsql security definer set search_path = '' as $$
begin
    if coalesce(cardinality(p_boxes), 0) > 400 then
        raise exception 'too many boxes' using errcode = '22023';
    end if;
    perform private.count_call(1);
    delete from private.drops d
    where d.box in (select decode(b, 'hex') from unnest(p_boxes) b where b ~ '^[0-9a-f]{64}$');
end $$;

revoke all on all functions in schema private from public, anon, authenticated;
revoke all on function public.drop_put(text, text, int), public.drop_get(text[]), public.drop_empty(text[]) from public;
grant execute on function public.drop_put(text, text, int), public.drop_get(text[]), public.drop_empty(text[]) to anon;

-- Clear out on a clock as well, where the project has pg_cron switched on.
do $$ begin
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
        perform cron.schedule('wagmeet-sweep', '*/5 * * * *', 'select private.sweep()');
    end if;
end $$;
