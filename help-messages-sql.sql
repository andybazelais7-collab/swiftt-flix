-- SWIFTT FLIX — Centre d'aide : messages visiteurs <-> admin
-- A exécuter par Boss dans Supabase > SQL Editor > Run (une seule fois).
-- Effet : crée la table help_messages.
--   * Un visiteur peut envoyer un message et relire SA conversation
--     (l'identifiant secret de conversation est envoyé en en-tête
--     x-conversation-id ; sans lui, aucune lecture possible).
--   * Seuls les comptes propriétaires connectés (Google) peuvent tout
--     lire, répondre comme admin et marquer résolu.
--   * Aucune liste publique de tous les messages.

create table if not exists public.help_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null,
  sender text not null check (sender in ('user','admin')),
  name text not null default '' check (char_length(name) <= 60),
  email text not null default '' check (char_length(email) <= 120),
  message text not null check (char_length(message) between 1 and 1200),
  resolved boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists help_messages_conv_idx
  on public.help_messages (conversation_id, created_at);
create index if not exists help_messages_created_idx
  on public.help_messages (created_at desc);

alter table public.help_messages enable row level security;

grant select, insert, update on public.help_messages to anon, authenticated;

-- Visiteur : envoyer un message dans sa propre conversation seulement.
drop policy if exists "help_user_insert" on public.help_messages;
create policy "help_user_insert" on public.help_messages
  for insert to anon, authenticated
  with check (
    sender = 'user'
    and conversation_id::text = coalesce(
      current_setting('request.headers', true)::json ->> 'x-conversation-id', '')
  );

-- Visiteur : relire uniquement sa conversation (UUID secret en en-tête).
drop policy if exists "help_user_select" on public.help_messages;
create policy "help_user_select" on public.help_messages
  for select to anon, authenticated
  using (
    conversation_id::text = coalesce(
      current_setting('request.headers', true)::json ->> 'x-conversation-id', '')
  );

-- Admin propriétaire connecté : tout lire, répondre, marquer résolu.
drop policy if exists "help_owner_all" on public.help_messages;
create policy "help_owner_all" on public.help_messages
  for all to authenticated
  using (
    lower(auth.jwt() ->> 'email') in
      ('andybazelais380@gmail.com','4ndysuperman@gmail.com','andybazelais7@gmail.com')
  )
  with check (
    lower(auth.jwt() ->> 'email') in
      ('andybazelais380@gmail.com','4ndysuperman@gmail.com','andybazelais7@gmail.com')
  );
