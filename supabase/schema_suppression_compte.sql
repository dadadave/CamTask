-- =============================================================================
--  Mon Comptable / CAM-TAXE — suppression de compte par le client
-- =============================================================================
--  À exécuter après `schema_garde_demandes.sql`. Idempotent.
--
--  Google Play exige qu'une application qui crée des comptes permette de
--  les supprimer depuis l'application. Et le client a droit à l'effacement
--  de ses données (loi n° 2024/017 relative à la protection des données à
--  caractère personnel).
--
--  Ce qui part : profil, CNI et pièces, dossiers, conversation, fichiers.
--  Ce qui reste : les factures et les déclarations de paiement, au seul nom
--  du client. Ce sont des pièces comptables de l'agence, qu'elle doit
--  conserver ; elles ne gardent ni téléphone, ni NIU, ni documents.
--
--  Le déroulé, en trois temps, parce que le SQL n'a pas le droit d'effacer
--  un fichier du Storage (Supabase l'interdit, il faut passer par l'API) :
--
--    1. `commencer_suppression_compte()` marque le profil ;
--    2. l'application efface les fichiers du client — ce que la policy
--       ci-dessous n'autorise **que** sur un profil marqué ;
--    3. `supprimer_mon_compte()` efface le compte, et tout suit en cascade.
--
--  Sans la marque de l'étape 1, un client ne pourrait jamais effacer un
--  fichier : ni une pièce de son dossier, ni un document que l'agence lui a
--  renvoyé.
-- =============================================================================

-- -----------------------------------------------------------------------------
--  1. La marque
-- -----------------------------------------------------------------------------
--  Jamais accordée en écriture : les droits de mise à jour de `profiles`
--  sont une liste fermée de colonnes (voir schema_type_client.sql), et
--  celle-ci n'y figure pas. Seule la fonction la pose.

alter table public.profiles
  add column if not exists suppression_demandee_le timestamptz;

-- -----------------------------------------------------------------------------
--  2. Les pièces comptables survivent au compte
-- -----------------------------------------------------------------------------
--  Jusqu'ici, supprimer un profil effaçait en cascade ses factures et ses
--  paiements. On les détache au lieu de les effacer, et on y recopie le nom
--  du client au moment de la suppression.
--
--  Les contraintes gardent leur nom d'origine : l'application désigne
--  `paiements_user_id_fkey` pour dire à PostgREST quel profil incorporer.

alter table public.factures  add column if not exists client_nom text not null default '';
alter table public.paiements add column if not exists client_nom text not null default '';

alter table public.factures  alter column user_id    drop not null;
alter table public.factures  alter column demande_id drop not null;
alter table public.paiements alter column user_id    drop not null;

alter table public.factures drop constraint if exists factures_user_id_fkey;
alter table public.factures add constraint factures_user_id_fkey
  foreign key (user_id) references public.profiles on delete set null;

alter table public.factures drop constraint if exists factures_demande_id_fkey;
alter table public.factures add constraint factures_demande_id_fkey
  foreign key (demande_id) references public.demandes on delete set null;

alter table public.paiements drop constraint if exists paiements_user_id_fkey;
alter table public.paiements add constraint paiements_user_id_fkey
  foreign key (user_id) references public.profiles on delete set null;

alter table public.paiements drop constraint if exists paiements_demande_id_fkey;
alter table public.paiements add constraint paiements_demande_id_fkey
  foreign key (demande_id) references public.demandes on delete set null;

--  Celui qui a statué : sans `on delete`, la suppression du compte d'un
--  administrateur échouerait sur ses anciennes confirmations.
alter table public.paiements drop constraint if exists paiements_statue_par_fkey;
alter table public.paiements add constraint paiements_statue_par_fkey
  foreign key (statue_par) references public.profiles on delete set null;

-- -----------------------------------------------------------------------------
--  3. Effacer ses propres fichiers — seulement une fois la suppression lancée
-- -----------------------------------------------------------------------------

drop policy if exists "suppression de ses pièces à la fermeture du compte"
  on storage.objects;
create policy "suppression de ses pièces à la fermeture du compte"
  on storage.objects for delete
  using (
    bucket_id = 'pieces'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.profiles p
                 where p.id = auth.uid()
                   and p.suppression_demandee_le is not null)
  );

-- -----------------------------------------------------------------------------
--  4. Les deux fonctions
-- -----------------------------------------------------------------------------
--  Un compte de l'équipe ne se supprime pas depuis l'application : un
--  conseiller qui part, ou le dernier administrateur, se retire depuis le
--  tableau de bord, en connaissance de cause.

create or replace function public.commencer_suppression_compte()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Votre session a expiré. Reconnectez-vous.'
      using errcode = '42501';
  end if;

  if exists (select 1 from public.profiles
              where id = auth.uid() and (est_admin or est_agent)) then
    raise exception 'Un compte de l''équipe ne se supprime pas depuis '
                    'l''application : adressez-vous à un administrateur.'
      using errcode = '42501';
  end if;

  update public.profiles
     set suppression_demandee_le = now()
   where id = auth.uid();
end;
$$;

grant execute on function public.commencer_suppression_compte()
  to authenticated;

create or replace function public.supprimer_mon_compte()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  nom_client text;
begin
  select trim(p.prenom || ' ' || p.nom) into nom_client
    from public.profiles p
   where p.id = auth.uid()
     and p.suppression_demandee_le is not null
     and not (p.est_admin or p.est_agent);

  if nom_client is null then
    raise exception 'La suppression du compte n''a pas été lancée.'
      using errcode = '42501';
  end if;

  update public.factures  set client_nom = nom_client where user_id = auth.uid();
  update public.paiements set client_nom = nom_client where user_id = auth.uid();

  -- Le profil, les dossiers, les pièces et les messages suivent en cascade ;
  -- factures et paiements sont détachés (voir 2.).
  delete from auth.users where id = auth.uid();
end;
$$;

grant execute on function public.supprimer_mon_compte() to authenticated;
