-- Floor Count cloud save. Applied to the Supabase project as migration "floorcount_cloud_sync".
-- Each phone keeps a private 26-character sync code. The table stores a copy of the app's data
-- under the SHA-256 hash of that code. The anon key cannot touch the table directly; it can only
-- call the two functions below, which need the code itself.
create table if not exists public.floorcount_sync (
  key_hash text primary key,
  data jsonb not null,
  rev bigint not null default 1,
  updated_at timestamptz not null default now()
);
alter table public.floorcount_sync enable row level security;
revoke all on public.floorcount_sync from anon, authenticated;

create or replace function public.floorcount_pull(p_key text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare r public.floorcount_sync;
begin
  if p_key is null or length(p_key) < 20 or length(p_key) > 100 then raise exception 'bad key'; end if;
  select * into r from public.floorcount_sync where key_hash = encode(extensions.digest(p_key, 'sha256'), 'hex');
  if not found then return jsonb_build_object('rev', 0); end if;
  return jsonb_build_object('rev', r.rev, 'data', r.data, 'updated_at', r.updated_at);
end $$;

-- Saves only if p_base_rev matches the stored rev (or the row is new).
-- On a mismatch it returns the stored copy so the phone can merge and try again.
create or replace function public.floorcount_push(p_key text, p_data jsonb, p_base_rev bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare h text; r public.floorcount_sync;
begin
  if p_key is null or length(p_key) < 20 or length(p_key) > 100 then raise exception 'bad key'; end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' or octet_length(p_data::text) > 2000000 then raise exception 'bad data'; end if;
  h := encode(extensions.digest(p_key, 'sha256'), 'hex');
  select * into r from public.floorcount_sync where key_hash = h for update;
  if not found then
    if coalesce(p_base_rev, 0) <> 0 then return jsonb_build_object('ok', false, 'rev', 0); end if;
    insert into public.floorcount_sync(key_hash, data) values (h, p_data);
    return jsonb_build_object('ok', true, 'rev', 1);
  end if;
  if r.rev <> coalesce(p_base_rev, -1) then return jsonb_build_object('ok', false, 'rev', r.rev, 'data', r.data); end if;
  update public.floorcount_sync set data = p_data, rev = r.rev + 1, updated_at = now() where key_hash = h;
  return jsonb_build_object('ok', true, 'rev', r.rev + 1);
end $$;

revoke all on function public.floorcount_pull(text) from public;
revoke all on function public.floorcount_push(text, jsonb, bigint) from public;
grant execute on function public.floorcount_pull(text) to anon, authenticated;
grant execute on function public.floorcount_push(text, jsonb, bigint) to anon, authenticated;
