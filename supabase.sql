-- =====================================================================
-- HALO — Studio OS · schéma Supabase
-- À coller dans Supabase > SQL Editor > New query, puis "Run".
-- Ensuite, remplacez l'e-mail en bas du fichier par le vôtre.
-- =====================================================================

-- ---------- Tables ----------
create table if not exists public.settings (
  id    int primary key default 1 check (id = 1),
  data  jsonb not null default '{}'::jsonb
);

create table if not exists public.clients (
  id            text primary key default gen_random_uuid()::text,
  name          text not null check (char_length(name) between 1 and 120),
  email         text check (email is null or char_length(email) <= 200),
  phone         text check (phone is null or char_length(phone) <= 40),
  project       text check (project is null or char_length(project) <= 200),
  status        text not null default 'En attente' check (status in ('Actif','En attente','Inactif')),
  "lastContact" date default current_date,
  notes         text check (notes is null or char_length(notes) <= 2000),
  "createdAt"   date not null default current_date,
  source        text not null default 'studio'
);

create table if not exists public.services (
  id              text primary key default gen_random_uuid()::text,
  name            text not null,
  category        text,
  "durationLabel" text,
  minutes         int  not null default 0,
  price           numeric(10,2) not null default 0,
  active          boolean not null default true
);

create table if not exists public.bookings (
  id          text primary key default gen_random_uuid()::text,
  date        date not null,
  time        text not null,
  duration    int  not null default 60,
  "clientId"  text references public.clients(id) on delete set null,
  "serviceId" text references public.services(id) on delete set null,
  title       text,
  place       text,
  notes       text
);

create table if not exists public.invoices (
  id          text primary key default gen_random_uuid()::text,
  ref         text not null unique,
  "clientId"  text references public.clients(id) on delete set null,
  date        date not null,
  "dueDate"   date,
  amount      numeric(10,2) not null default 0,
  status      text not null default 'En attente' check (status in ('Brouillon','En attente','Payée')),
  "paidDate"  date,
  label       text
);

-- Qui est administrateur du studio (accès complet au tableau de bord)
create table if not exists public.admins (
  email text primary key
);

insert into public.settings (id, data) values (1, '{}'::jsonb) on conflict (id) do nothing;

-- ---------- Fonction admin ----------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins a where lower(a.email) = lower(auth.jwt() ->> 'email'));
$$;

-- ---------- Sécurité (RLS) ----------
alter table public.settings enable row level security;
alter table public.clients  enable row level security;
alter table public.services enable row level security;
alter table public.bookings enable row level security;
alter table public.invoices enable row level security;
alter table public.admins   enable row level security;

-- Admin : tout lire / tout écrire
do $$ declare t text; begin
  foreach t in array array['settings','clients','services','bookings','invoices'] loop
    execute format('drop policy if exists "admin all" on public.%I', t);
    execute format('create policy "admin all" on public.%I for all to authenticated using (public.is_admin()) with check (public.is_admin())', t);
  end loop;
end $$;

drop policy if exists "admin read admins" on public.admins;
create policy "admin read admins" on public.admins for select to authenticated using (public.is_admin());

-- Public : lire le nom du studio et les prestations actives (pour le formulaire)
drop policy if exists "public read settings" on public.settings;
create policy "public read settings" on public.settings for select to anon using (true);

drop policy if exists "public read services" on public.services;
create policy "public read services" on public.services for select to anon using (active);

-- Public : s'inscrire comme client (statut "En attente" uniquement, aucune lecture)
drop policy if exists "public signup" on public.clients;
create policy "public signup" on public.clients for insert to anon
  with check (status = 'En attente' and source = 'inscription');

-- ---------- Droits d'accès (nécessaires sur les nouveaux projets Supabase) ----------
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.settings, public.clients, public.services, public.bookings, public.invoices to authenticated;
grant select on public.admins to authenticated;
grant select on public.settings, public.services to anon;
grant insert on public.clients to anon;
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- ---------- Temps réel (nouvelles inscriptions visibles instantanément) ----------
do $$ declare t text; begin
  foreach t in array array['clients','bookings','invoices','services','settings'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ---------- VOTRE COMPTE ADMIN ----------
-- 1) Supabase > Authentication > Users > "Add user" : créez votre compte (e-mail + mot de passe).
-- 2) Remplacez l'adresse ci-dessous par la même adresse, puis exécutez cette ligne :
insert into public.admins (email) values ('votre-email@exemple.fr') on conflict do nothing;
