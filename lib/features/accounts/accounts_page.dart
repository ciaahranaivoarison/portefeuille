import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../data/repository.dart';
import '../../widgets/badge_compte.dart';
import '../../widgets/etat_vide.dart';
import '../../widgets/pictogramme.dart';
import '../../widgets/vola.dart';
import 'account_form_page.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  late Future<List<AccountBalance>> _futur = Repository.instance.comptes();

  void _recharger() {
    setState(() {
      _futur = Repository.instance.comptes();
    });
  }

  Future<void> _ouvrir({int? compteId}) async {
    final change = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AccountFormPage(compteId: compteId)),
    );
    if (change == true) _recharger();
  }

  String _libelleType(String type) => switch (type) {
        'cash' => 'Espèces',
        'bank' => 'Banque',
        _ => 'Mobile money',
      };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            titre: 'Comptes',
            droite: BoutonIcone(
              icone: 'plus',
              infobulle: tr('Nouveau compte'),
              onTap: () => _ouvrir(),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<AccountBalance>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur : ${snapshot.error}'));
                }
                final comptes = snapshot.data;
                if (comptes == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (comptes.isEmpty) {
                  return const EtatVide(
                    titre: 'Aucun compte',
                    message:
                        'Appuyez sur le bouton + en haut à droite pour créer votre premier compte.',
                  );
                }
                final total =
                    comptes.fold<int>(0, (somme, c) => somme + c.balance);
                final n = comptes.length;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  children: [
                    CarteHero(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total de tous les comptes',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.surHero.withValues(alpha: 0.85),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    formatAr(total),
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontTitre,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w600,
                                      color: p.surHero,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surHero.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    n > 1 ? '$n comptes' : '$n compte',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: p.surHero,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          PastilleSvg(
                            'wallet',
                            taille: 50,
                            fond: p.surHero.withValues(alpha: 0.16),
                            couleur: p.surHero,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final c in comptes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CarteCompte(
                          compte: c,
                          part: total > 0 && c.balance > 0
                              ? c.balance / total
                              : 0,
                          type: _libelleType(c.type),
                          onTap: () => _ouvrir(compteId: c.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Un compte : badge, nom, type, solde et part du total.
class _CarteCompte extends StatelessWidget {
  const _CarteCompte({
    required this.compte,
    required this.part,
    required this.type,
    required this.onTap,
  });

  final AccountBalance compte;
  final double part;
  final String type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CarteVola(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              BadgeCompte(nom: compte.name, type: compte.type),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      compte.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      type,
                      style: TextStyle(fontSize: 12.5, color: p.texteDoux),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatAr(compte.balance),
                style: TextStyle(
                  fontFamily: AppTheme.fontTitre,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: compte.balance < 0 ? p.depense : p.texte,
                ),
              ),
            ],
          ),
          if (compte.balance > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(height: 6, color: p.surfaceDouce),
                  FractionallySizedBox(
                    widthFactor: part.clamp(0.0, 1.0),
                    child: Container(height: 6, color: p.accent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${(part * 100).round()} % du total',
                style: TextStyle(fontSize: 12, color: p.texteDoux),
              ),
            ),
          ],
        ],
      ),
    );
  }
}