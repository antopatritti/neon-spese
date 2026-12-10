-- Registro lezioni: tabelle per materie e lezioni, con account personale.
-- Esegui tutto in Supabase > SQL Editor > New query. Si puo rieseguire senza danni.

create table if not exists public.lezioni_materie (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  name text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, id)
);

create table if not exists public.lezioni_lezioni (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  subject_id text not null,
  name text not null,
  -- 0 = mancante (rosso), 1 = incompleta (gialla), 2 = completa (verde)
  status smallint not null default 0 check (status between 0 and 2),
  position integer not null default 0,
  primary key (user_id, id),
  foreign key (user_id, subject_id) references public.lezioni_materie(user_id, id) on delete cascade
);

create index if not exists lezioni_lezioni_subject_idx on public.lezioni_lezioni (user_id, subject_id, position);

alter table public.lezioni_materie enable row level security;
alter table public.lezioni_lezioni enable row level security;

-- Ogni account legge e modifica esclusivamente le proprie righe.
drop policy if exists "Users manage own subjects" on public.lezioni_materie;
create policy "Users manage own subjects" on public.lezioni_materie
  for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Users manage own lessons" on public.lezioni_lezioni;
create policy "Users manage own lessons" on public.lezioni_lezioni
  for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Aggiornamenti in tempo reale tra i dispositivi.
do $$ begin
  alter publication supabase_realtime add table public.lezioni_materie;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
do $$ begin
  alter publication supabase_realtime add table public.lezioni_lezioni;
exception when duplicate_object then null;
when undefined_object then null;
end $$;

-- Date degli esami (aggiunta successiva, vedi anche supabase-lezioni-esami.sql).
alter table public.lezioni_materie
  add column if not exists exams jsonb not null default '[]'::jsonb;
