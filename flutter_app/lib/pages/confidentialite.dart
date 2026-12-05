import 'package:flutter/material.dart';

import '../data/confidentialite.dart';
import '../theme.dart';
import '../widgets/communs.dart';
import '../widgets/coquille.dart';

/// La politique de confidentialité, lisible sans compte : on doit pouvoir
/// la consulter avant de s'inscrire.
class PageConfidentialite extends StatelessWidget {
  const PageConfidentialite({super.key});

  @override
  Widget build(BuildContext context) {
    return Coquille(
      titre: 'Confidentialité',
      sousTitre: 'Mise à jour le $confidentialiteMiseAJour',
      navigation: false,
      enfants: [
        for (final s in sectionsConfidentialite) ...[
          LibelleSection(texte: s.titre),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Espaces.bord, Espaces.sm, Espaces.bord, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in s.paragraphes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Espaces.sm),
                    child: Text(
                      p,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: context.cl.encreDouce,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Espaces.xxl),
      ],
    );
  }
}
