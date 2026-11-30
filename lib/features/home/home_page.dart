import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../data/repository.dart';
import '../../data/stats.dart';
import '../../widgets/pictogramme.dart';
import '../../widgets/vola.dart';
import '../add_operation/add_operation_page.dart';
import '../settings/settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.surOnglet});

  /// Demande au menu du bas d'ouvrir un onglet (0 à 4).
  final ValueChanged<int> surOnglet;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _Donnees {
  const _Donnees({
    required this.total,
    required this.revenus,
    required this.depenses,
    required this.restant,
    required this.categories,
  });

  final int total;
  final int revenus;
  final int depenses;
  final int restant;
  final List<CategoryTotal> categories;
}

class _HomePageState extends State<HomePage> {
  late Future<_Donnees> _futur = _charger();
  bool _masque = false;

  Future<_Donnees> _charger() async {
    final maintenant = DateTime.now();
    final debut = DateTime(maintenant.year, maintenant.month, 1);
    final fin = DateTime(maintenant.year, maintenant.month + 1, 0);
    final comptes = await Repository.instance.comptes();
    final totaux = await Repository.instance.totauxDuMois(maintenant);
    final stats = await Stats.instance.pour(debut, fin);
    return _Donnees(
      total: comptes.fold<int>(0, (somme, c) => somme + c.balance),
      revenus: totaux.income,
      depenses: totaux.expense,
      restant: totaux.remaining,
      categories: stats.categories,
    );
  }

  void _recharger() {
    setState(() {
      _futur = _charger();
    });
  }

  Future<void> _ajouter() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddOperationPage()),
    );
    if (ok == true) _recharger();
  }

  Future<void> _parametres() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
    if (mounted) _recharger();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            gauche: BoutonIcone(
              icone: 'menu',
              infobulle: tr('Paramètres'),
              onTap: _parametres,
            ),
            centre: const LogoVola(),
            droite: BoutonIcone(
              icone: 'plus',
              infobulle: tr('Ajouter une opération'),
              onTap: _ajouter,
            ),
          ),
          Expanded(
            child: FutureBuilder<_Donnees>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur : ${snapshot.error}'));
                }
                final d = snapshot.data;
                if (d == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  children: [
                    _CarteTotale(
                      montant: d.total,
                      masque: _masque,
                      onBasculer: () => setState(() => _masque = !_masque),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _CarteFlux(
                            icone: 'arrow-up',
                            libelle: 'Revenus du mois',
                            montant: d.revenus,
                            couleur: p.revenu,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CarteFlux(
                            icone: 'arrow-down',
                            libelle: 'Dépenses du mois',
                            montant: d.depenses,
                            couleur: p.depense,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CarteVola(
                      onTap: () => widget.surOnglet(4),
                      child: Row(
                        children: [
                          const PastilleSvg('wallet'),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Argent restant',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.texteDoux,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatAr(d.restant),
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontTitre,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w600,
                                    color: d.restant < 0 ? p.depense : p.texte,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Pictogramme(
                            'chevron-right',
                            taille: 22,
                            couleur: p.texteDoux,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Aperçu des dépenses',
                      style: TextStyle(
                        fontFamily: AppTheme.fontTitre,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: p.texte,
                      ),
                    ),
                    const SizedBox(height: 10),
                    CarteVola(
                      padding: const EdgeInsets.all(18),
                      child: _Apercu(
                        categories: d.categories,
                        total: d.depenses,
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

/// Grande carte brune : argent total disponible.
class _CarteTotale extends StatelessWidget {
  const _CarteTotale({
    required this.montant,
    required this.masque,
    required this.onBasculer,
  });

  final int montant;
  final bool masque;
  final VoidCallback onBasculer;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CarteHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Argent total disponible',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.surHero.withValues(alpha: 0.85),
                  ),
                ),
              ),
              InkResponse(
                onTap: onBasculer,
                radius: 22,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Pictogramme(
                    masque ? 'eye-off' : 'eye',
                    taille: 22,
                    couleur: p.surHero.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    masque ? '••••••  Ar' : formatAr(montant),
                    style: TextStyle(
                      fontFamily: AppTheme.fontTitre,
                      fontSize: 36,
                      fontWeight: FontWeight.w600,
                      color: p.surHero,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Pictogramme(
                  'bar-chart',
                  taille: 34,
                  couleur: Color(0xFFE9B873),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Carte « revenus du mois » ou « dépenses du mois ».
class _CarteFlux extends StatelessWidget {
  const _CarteFlux({
    required this.icone,
    required this.libelle,
    required this.montant,
    required this.couleur,
  });

  final String icone;
  final String libelle;
  final int montant;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CarteVola(
      couleur: Color.alphaBlend(couleur.withValues(alpha: 0.09), p.surface),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: couleur),
              child: Pictogramme(icone, taille: 24, couleur: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              libelle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.texte,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatAr(montant),
                style: TextStyle(
                  fontFamily: AppTheme.fontTitre,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: couleur,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anneau des dépenses du mois par catégorie, avec sa légende.
class _Apercu extends StatelessWidget {
  const _Apercu({required this.categories, required this.total});

  final List<CategoryTotal> categories;
  final int total;

  static const _couleurs = <Color>[
    Color(0xFFB5523B),
    Color(0xFFE0A030),
    Color(0xFF8B9A4A),
    Color(0xFFC8B494),
  ];

  /// Les 3 plus grosses catégories, le reste regroupé dans « Autres ».
  List<(String, int)> _regrouper() {
    final tri = [...categories]..sort((a, b) => b.amount.compareTo(a.amount));
    final gardees = tri.take(3).toList();
    final reste = tri.skip(3).fold<int>(0, (somme, c) => somme + c.amount);
    return [
      for (final c in gardees) (c.name, c.amount),
      if (reste > 0) ('Autres', reste),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final parts = _regrouper();

    if (total <= 0 || parts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: Text(
            'Aucune dépense ce mois-ci.',
            style: TextStyle(color: p.texteDoux),
          ),
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 46,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < parts.length; i++)
                      PieChartSectionData(
                        value: parts[i].$2.toDouble(),
                        color: _couleurs[i % _couleurs.length],
                        radius: 22,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 84,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Dépenses',
                      style: TextStyle(fontSize: 11.5, color: p.texteDoux),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatAr(total),
                        style: TextStyle(
                          fontFamily: AppTheme.fontTitre,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: p.texte,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < parts.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _couleurs[i % _couleurs.length],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          parts[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.texte,
                          ),
                        ),
                      ),
                      Text(
                        '${(parts[i].$2 / total * 100).round()} %',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.texteDoux,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}