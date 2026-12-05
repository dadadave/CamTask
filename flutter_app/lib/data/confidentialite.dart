// Politique de confidentialité de CAM-TAXE.
//
// Le même texte est publié en page web dans `public/confidentialite.html`,
// dont l'adresse est demandée par Google Play. **Les deux se modifient
// ensemble.**
//
// Les mentions entre crochets sont à compléter par l'agence ; le texte est
// un point de départ, à faire relire par un juriste.

const confidentialiteMiseAJour = '5 décembre 2026';

class SectionConfidentialite {
  const SectionConfidentialite(this.titre, this.paragraphes);
  final String titre;
  final List<String> paragraphes;
}

const sectionsConfidentialite = [
  SectionConfidentialite('Qui sommes-nous', [
    "L'application CAM-TAXE est éditée par [NOM LÉGAL DE L'AGENCE], "
        '[ADRESSE], [VILLE], Cameroun. Pour toute question sur vos données : '
        '[EMAIL DE CONTACT] ou [TÉLÉPHONE].',
  ]),
  SectionConfidentialite('Les données que nous recueillons', [
    'Votre identité et vos coordonnées : nom, prénom, adresse email, '
        'numéro de téléphone, numéro d\'identifiant unique (NIU).',
    'Les documents que vous transmettez : carte nationale d\'identité, '
        'justificatifs, pièces fiscales et comptables, et les documents que '
        'nos conseillers vous renvoient.',
    'Vos demandes de service, vos échanges avec nos conseillers, et vos '
        'déclarations de paiement (opérateur, numéro d\'envoi, référence).',
    'Nous ne recueillons ni votre position, ni vos contacts, ni de données '
        'publicitaires.',
  ]),
  SectionConfidentialite('Pourquoi', [
    'Uniquement pour traiter vos demandes fiscales, vous facturer nos '
        'services, vérifier vos paiements et vous répondre. Vos données ne '
        'sont ni vendues, ni louées, ni utilisées à des fins publicitaires.',
  ]),
  SectionConfidentialite('Qui y a accès', [
    'Vous, et les seuls conseillers et administrateurs habilités de '
        "l'agence. Les autres utilisateurs n'y ont jamais accès.",
    'Nos données sont hébergées par notre prestataire technique Supabase '
        '([RÉGION DU SERVEUR À PRÉCISER]), dans un espace privé et chiffré '
        'pendant le transport. Les documents ne sont jamais publiés : ils ne '
        "s'ouvrent que par des liens temporaires réservés aux personnes "
        'autorisées.',
    "Nous ne communiquons vos données à l'administration fiscale que pour "
        'accomplir les démarches que vous nous confiez, ou sur obligation '
        'légale.',
  ]),
  SectionConfidentialite('Combien de temps', [
    'Vos données sont conservées tant que votre compte existe.',
    'Les factures et les paiements sont des pièces comptables : nous les '
        'conservons pendant la durée légale (10 ans), à votre seul nom, même '
        'après la suppression de votre compte.',
  ]),
  SectionConfidentialite('Vos droits', [
    'Conformément à la loi n° 2024/017 du 23 décembre 2024 relative à la '
        'protection des données à caractère personnel au Cameroun, vous '
        "pouvez consulter, corriger ou faire effacer vos données, et vous "
        'opposer à leur traitement. Écrivez-nous à [EMAIL DE CONTACT].',
  ]),
  SectionConfidentialite('Supprimer votre compte', [
    "Dans l'application : Profil → Supprimer mon compte. La suppression est "
        'immédiate et définitive : profil, documents, demandes et '
        'conversation sont effacés. Seules les factures et les paiements '
        'sont conservés, comme indiqué plus haut.',
    "Sans accès à l'application, écrivez à [EMAIL DE CONTACT] depuis "
        "l'adresse de votre compte : nous supprimons le compte sous 30 jours.",
  ]),
];
