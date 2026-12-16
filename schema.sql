-- gighub.nyc — per-user preferences
-- Paste this whole file into Supabase → SQL Editor → New query → Run.

create table if not exists public.prefs (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  favs       jsonb not null default '[]'::jsonb,   -- normalised artist keys
  hidden     jsonb not null default '[]'::jsonb,   -- artists pushed down
  friends    jsonb not null default '[]'::jsonb,   -- [{n,h,s}] people list
  updated_at timestamptz not null default now()
);

alter table public.prefs enable row level security;

-- Each signed-in person sees and changes only their own row.
-- Anonymous visitors match none of these, so they get nothing at all.
drop policy if exists "read own prefs"   on public.prefs;
drop policy if exists "insert own prefs" on public.prefs;
drop policy if exists "update own prefs" on public.prefs;
drop policy if exists "delete own prefs" on public.prefs;

create policy "read own prefs"   on public.prefs for select using  (auth.uid() = user_id);
create policy "insert own prefs" on public.prefs for insert with check (auth.uid() = user_id);
create policy "update own prefs" on public.prefs for update using  (auth.uid() = user_id)
                                                        with check (auth.uid() = user_id);
create policy "delete own prefs" on public.prefs for delete using  (auth.uid() = user_id);

-- keep updated_at honest
create or replace function public.touch_prefs() returns trigger
language plpgsql as $$ begin new.updated_at = now(); return new; end $$;

drop trigger if exists prefs_touch on public.prefs;
create trigger prefs_touch before update on public.prefs
  for each row execute function public.touch_prefs();
