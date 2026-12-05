-- =============================================================================
--  Mon Comptable / CAM-TAXE — garde-fous sur les demandes
-- =============================================================================
--  À exécuter après `schema_type_client.sql`. Idempotent.
--
--  La facture naît d'un déclencheur qui cherche le tarif de `service_id`.
--  Or `service_id`, `statut` et `service_label` venaient tels quels de
--  l'application. D'où trois failles :
--
--    1. un identifiant inconnu (« audit_ ») ne trouve aucun tarif : pas de
--       facture, le service est obtenu gratuitement ;
--    2. un dossier d'audit déposé sous `conseil` est facturé au prix du
--       conseil, avec le libellé « Faire un audit » pour tromper l'œil ;
--    3. un client peut créer son dossier directement en « Traitée ».
--
--  S'y ajoute une erreur de données : l'application nomme le service
--  NIU/ACF `niu-acf`, les tarifs le nommaient `niu`. Aucun dossier NIU/ACF
--  n'était donc jamais facturé.
-- =============================================================================

-- -----------------------------------------------------------------------------
--  1. Aligner l'identifiant NIU/ACF sur celui des applications
-- -----------------------------------------------------------------------------
--  Les prix éventuellement saisis sous `niu` sont conservés. `factures` et
--  `paiements` copient `service_id` en texte, sans clé étrangère : rien ne
--  casse, et l'historique garde l'ancien nom.

do $$
begin
  if exists (select 1 from public.tarifs where service_id = 'niu') then
    if exists (select 1 from public.tarifs where service_id = 'niu-acf') then
      delete from public.tarifs where service_id = 'niu';
    else
      update public.tarifs set service_id = 'niu-acf' where service_id = 'niu';
    end if;
  end if;
end;
$$;

insert into public.tarifs (service_id, libelle)
values ('niu-acf', 'Acquérir son NIU / ACF')
on conflict (service_id) do nothing;

-- -----------------------------------------------------------------------------
--  2. Seuls les 7 services existent
-- -----------------------------------------------------------------------------
--  Avant d'appliquer, ceci doit ne rien rendre :
--
--      select distinct service_id from public.demandes
--       where service_id not in ('conseil','declarer','darp','dsf',
--                                'contentieux','niu-acf','audit');

do $$
begin
  alter table public.demandes
    add constraint demandes_service_check
    check (service_id in ('conseil', 'declarer', 'darp', 'dsf',
                          'contentieux', 'niu-acf', 'audit'));
exception
  when duplicate_object then null;
end;
$$;

-- -----------------------------------------------------------------------------
--  3. Le client ne choisit ni le statut, ni la date, ni le libellé
-- -----------------------------------------------------------------------------
--  Un déclencheur BEFORE s'exécute avant le déclencheur AFTER
--  `on_demande_creee` : la facture est émise sur les valeurs corrigées.
--
--  Le libellé est repris de `tarifs` : un conseiller lit alors le vrai nom
--  du service facturé, quoi que l'application ait annoncé. La sous-requête
--  (et non un SELECT INTO) garde le libellé d'origine si aucun tarif
--  n'existe — `service_label` est NOT NULL.

create or replace function public.normaliser_demande()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.statut  := 'Envoyée';
  new.cree_le := now();
  new.service_label := coalesce(
    (select nullif(t.libelle, '') from public.tarifs t
      where t.service_id = new.service_id),
    new.service_label
  );
  return new;
end;
$$;

drop trigger if exists avant_demande_creee on public.demandes;
create trigger avant_demande_creee
  before insert on public.demandes
  for each row execute function public.normaliser_demande();

-- -----------------------------------------------------------------------------
--  4. Un conseiller ne modifie que le statut
-- -----------------------------------------------------------------------------
--  La policy « statut modifiable par un agent » travaille par LIGNE : elle
--  laissait un conseiller changer aussi `user_id` ou `service_id`, donc
--  déplacer un dossier chez un autre client. Même remède que pour
--  `profiles` : retirer le droit de table, ne re-accorder que la colonne.

revoke update on public.demandes from anon, authenticated;
grant update (statut) on public.demandes to authenticated;
