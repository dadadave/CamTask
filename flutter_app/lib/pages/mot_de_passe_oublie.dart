import 'package:flutter/material.dart';

import '../api/api.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/communs.dart';
import '../widgets/coquille.dart';

/// Mot de passe oublié, en deux temps : l'email, puis le code reçu et le
/// nouveau mot de passe.
///
/// Un code et non un lien : un lien devrait rouvrir l'application depuis la
/// messagerie, ce qui suppose des liens profonds sur Android et iOS. Le
/// code se recopie, même lu sur un autre appareil.
///
/// Côté Supabase, le modèle d'email « Reset Password » doit contenir
/// `{{ .Token }}` : voir le README, « Mot de passe oublié ».
class PageMotDePasseOublie extends StatefulWidget {
  const PageMotDePasseOublie({super.key});

  @override
  State<PageMotDePasseOublie> createState() => _PageMotDePasseOublieState();
}

class _PageMotDePasseOublieState extends State<PageMotDePasseOublie> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();

  /// Le code a été demandé : on passe à la seconde étape.
  bool _codeEnvoye = false;
  bool _envoi = false;
  String _erreur = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // L'écran de connexion transmet l'email déjà saisi : inutile de le
    // retaper.
    final email = ModalRoute.of(context)?.settings.arguments;
    if (email is String && _email.text.isEmpty) _email.text = email;
  }

  @override
  void dispose() {
    for (final c in [_email, _code, _motDePasse, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _executer(Future<void> Function() action) async {
    setState(() {
      _envoi = true;
      _erreur = '';
    });
    try {
      await action();
    } on ErreurBackend catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Future<void> _demanderCode() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _erreur = 'Renseignez l\'email de votre compte.');
      return;
    }
    final etat = PorteeApp.of(context);
    await _executer(() async {
      await etat.envoyerCodeReinitialisation(email);
      if (mounted) setState(() => _codeEnvoye = true);
    });
  }

  Future<void> _valider() async {
    final code = _code.text.replaceAll(RegExp(r'\s'), '');
    final mdp = _motDePasse.text;
    String? probleme;
    if (!RegExp(r'^\d{6,10}$').hasMatch(code)) {
      probleme = 'Recopiez le code à chiffres reçu par email.';
    } else if (mdp.length < 6) {
      probleme = 'Le mot de passe doit contenir au moins 6 caractères.';
    } else if (mdp != _confirmation.text) {
      probleme = 'Les deux mots de passe ne sont pas identiques.';
    }
    if (probleme != null) {
      final message = probleme;
      setState(() => _erreur = message);
      return;
    }

    final etat = PorteeApp.of(context);
    final navigateur = Navigator.of(context);
    final messager = ScaffoldMessenger.of(context);
    await _executer(() async {
      await etat.reinitialiserMotDePasse(
        email: _email.text.trim(),
        code: code,
        nouveauMotDePasse: mdp,
      );
      messager.showSnackBar(const SnackBar(
        content: Text('Mot de passe modifié. Vous êtes connecté.'),
      ));
      navigateur.pushNamedAndRemoveUntil(etat.routeAccueil, (r) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Coquille(
      titre: 'Mot de passe oublié',
      navigation: false,
      enfants: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Espaces.bord, Espaces.xl, Espaces.bord, Espaces.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _codeEnvoye
                    ? 'Si un compte existe pour ${_email.text.trim()}, un '
                        'code vient de lui être envoyé. Pensez à regarder '
                        'dans les courriers indésirables.'
                    : 'Indiquez l\'email de votre compte : nous vous '
                        'envoyons un code pour choisir un nouveau mot de '
                        'passe.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: context.cl.encreDouce,
                ),
              ),
              const SizedBox(height: Espaces.xl),
              if (!_codeEnvoye)
                Champ(
                  libelle: 'Email',
                  controleur: _email,
                  clavier: TextInputType.emailAddress,
                  majuscules: false,
                )
              else ...[
                Champ(
                  libelle: 'Code reçu par email',
                  controleur: _code,
                  clavier: TextInputType.number,
                  majuscules: false,
                ),
                const SizedBox(height: 18),
                Champ(
                  libelle: 'Nouveau mot de passe',
                  controleur: _motDePasse,
                  masque: true,
                  majuscules: false,
                ),
                const SizedBox(height: 18),
                Champ(
                  libelle: 'Confirmer le mot de passe',
                  controleur: _confirmation,
                  masque: true,
                  majuscules: false,
                ),
              ],
              if (_erreur.isNotEmpty) ...[
                const SizedBox(height: 12),
                TexteErreur(texte: _erreur),
              ],
              const SizedBox(height: 26),
              if (_envoi)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Palette.orange,
                      ),
                    ),
                  ),
                )
              else
                BoutonEnvoyer(
                  bloc: true,
                  libelle: _codeEnvoye
                      ? 'Changer le mot de passe'
                      : 'Recevoir un code',
                  icone: Icons.arrow_forward_rounded,
                  onTap: _codeEnvoye ? _valider : _demanderCode,
                ),
              if (_codeEnvoye && !_envoi) ...[
                const SizedBox(height: Espaces.md),
                TextButton(
                  onPressed: _demanderCode,
                  child: const Text('Renvoyer un code'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
