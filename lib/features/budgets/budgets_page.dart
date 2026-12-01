import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../data/budgets.dart';
import '../../widgets/etat_vide.dart';
import '../../widgets/pastille_categorie.dart';
import '../../widgets/pictogramme.dart';
import '../../widgets/vola.dart';
import 'budget_form_page.dart';

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({super.key});

  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  static const _noms = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  DateTime _mois = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<List<BudgetItem>> _futur = Budgets.instance.pourMois(_mois);

  void _recharger() {
    setState(() {
      _futur = Budgets.instance.pourMois(_mois);
    });
  }

  void _changerMois(int delta) {
    _mois = DateTime(_mois.year, _mois.month + delta);
    _recharger();
  }

  Future<void> _ouvrir({BudgetItem? budget}) async {
    final change = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BudgetFormPage(mois: _mois, budget: budget),
      ),
    );
    if (change == true) _recharger();
  }

  /// Vert sous 80 %, orange jusqu'à 100 %, rouge au-delà.
  Color _couleurEtat(Palette p, double ratio) {
    if (ratio >= 1) return p.depense;
    if (ratio >= 0.8) return const Color(0xFFE08A3A);
    return p.revenu;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            titre: 'Budgets',
            droite: BoutonIcone(
              icone: 'plus',
              infobulle: tr('Nouveau budget'),
              onTap: () => _ouvrir(),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<BudgetItem>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur : ${snapshot.error}'));
                }
                final budgets = snapshot.data;
                if (budgets == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                final total = budgets.fold<int>(0, (s, b) => s + b.amount);
                final depense = budgets.fold<int>(0, (s, b) => s + b.spent);
                final ratio = total == 0 ? 0.0 : depense / total;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 12),
                      child: Text(
                        'Une limite mensuelle par catégorie',
                        style: TextStyle(fontSize: 13, color: p.texteDoux),
                      ),
                    ),
                    _CarteBudget(
                      mois: '${_noms[_mois.month - 1]} ${_mois.year}',
                      total: total,
                      depense: depense,
                      ratio: ratio,
                      onPrecedent: () => _changerMois(-1),
                      onSuivant: () => _changerMois(1),
                    ),
                    const SizedBox(height: 16),
                    if (budgets.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 30),
                        child: EtatVide(
                          titre: 'Aucun budget défini',
                          message:
                              'Appuyez sur le bouton + en haut à droite pour fixer une limite mensuelle par catégorie.',
                        ),
                      )
                    else
                      for (final b in budgets)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _LigneBudget(
                            budget: b,
                            couleur: _couleurEtat(p, b.ratio),
                            onTap: () => _ouvrir(budget: b),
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

/// Grande carte brune : ensemble des budgets du mois.
class _CarteBudget extends StatelessWidget {
  const _CarteBudget({
    required this.mois,
    required this.total,
    required this.depense,
    required this.ratio,
    required this.onPrecedent,
    required this.onSuivant,
  });

  final String mois;
  final int total;
  final int depense;
  final double ratio;
  final VoidCallback onPrecedent;
  final VoidCallback onSuivant;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final pourcentage = (ratio * 100).round();

    return CarteHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget mensuel total',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.surHero.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Tooltip(
                          message: tr('Mois précédent'),
                          child: InkResponse(
                            onTap: onPrecedent,
                            radius: 20,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Pictogramme(
                                'chevron-left',
                                taille: 20,
                                couleur: p.surHero,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          mois,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.surHero,
                          ),
                        ),
                        Tooltip(
                          message: tr('Mois suivant'),
                          child: InkResponse(
                            onTap: onSuivant,
                            radius: 20,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Pictogramme(
                                'chevron-right',
                                taille: 20,
                                couleur: p.surHero,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Pictogramme(
                'leaf',
                taille: 46,
                couleur: p.surHero.withValues(alpha: 0.55),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 10, color: p.surHero.withValues(alpha: 0.2)),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFF0B35A), Color(0xFFE0922F)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$pourcentage % ${tr('utilisé')}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.surHero,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  '${formatAr(depense)} dépensés sur ${formatAr(total)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.surHero.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un budget par catégorie : état, barre, prévu, dépensé et restant.
class _LigneBudget extends StatelessWidget {
  const _LigneBudget({
    required this.budget,
    required this.couleur,
    required this.onTap,
  });

  final BudgetItem budget;
  final Color couleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final pourcentage = (budget.ratio * 100).round();
    final depasse = budget.remaining < 0;
    final (etat, icone) = budget.ratio >= 1
        ? ('Dépassé', 'alert-octagon')
        : (budget.ratio >= 0.8
            ? ('Presque atteint', 'alert-triangle')
            : ('Dans le budget', 'check-circle'));

    return CarteVola(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              PastilleCategorie(budget.categoryName, taille: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.fromLTRB(7, 3, 10, 3),
                      decoration: BoxDecoration(
                        color: couleur.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Pictogramme(icone, taille: 14, couleur: couleur),
                          const SizedBox(width: 5),
                          Text(
                            etat,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: couleur,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Prévu',
                    style: TextStyle(fontSize: 11, color: p.texteDoux),
                  ),
                  Text(
                    formatAr(budget.amount),
                    style: TextStyle(
                      fontFamily: AppTheme.fontTitre,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: p.texte,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Stack(
              children: [
                Container(height: 8, color: p.surfaceDouce),
                FractionallySizedBox(
                  widthFactor: budget.ratio.clamp(0.0, 1.0),
                  child: Container(height: 8, color: couleur),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Colonne(
                  libelle: 'Dépensé',
                  valeur: formatAr(budget.spent),
                  couleur: p.texte,
                ),
              ),
              Expanded(
                child: _Colonne(
                  libelle: depasse ? 'Dépassement' : 'Restant',
                  valeur: formatAr(depasse ? -budget.remaining : budget.remaining),
                  couleur: depasse ? p.depense : p.revenu,
                ),
              ),
              Text(
                '$pourcentage %',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: couleur,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Colonne extends StatelessWidget {
  const _Colonne({
    required this.libelle,
    required this.valeur,
    required this.couleur,
  });

  final String libelle;
  final String valeur;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(libelle, style: TextStyle(fontSize: 11.5, color: p.texteDoux)),
        const SizedBox(height: 1),
        Text(
          valeur,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTheme.fontTitre,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: couleur,
          ),
        ),
      ],
    );
  }
}