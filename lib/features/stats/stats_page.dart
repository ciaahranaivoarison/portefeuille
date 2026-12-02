import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../core/reglages.dart';
import '../../data/stats.dart';
import '../../widgets/anneau_depenses.dart';
import '../../widgets/pastille_categorie.dart';
import '../../widgets/pictogramme.dart';
import '../../widgets/puce_vola.dart';
import '../../widgets/vola.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  static const _periodes = <(String, String)>[
    ('jour', "Aujourd'hui"),
    ('semaine', 'Cette semaine'),
    ('mois', 'Ce mois'),
    ('precedent', 'Mois dernier'),
    ('perso', 'Personnalisée'),
  ];

  String _code = 'mois';
  late DateTime _debut;
  late DateTime _fin;
  late Future<PeriodStats> _futur;

  @override
  void initState() {
    super.initState();
    final plage = _plage('mois');
    _debut = plage.$1;
    _fin = plage.$2;
    _futur = Stats.instance.pour(_debut, _fin);
  }

  (DateTime, DateTime) _plage(String code) {
    final n = DateTime.now();
    final jour = DateTime(n.year, n.month, n.day);
    switch (code) {
      case 'jour':
        return (jour, jour);
      case 'semaine':
        {
          final lundi = jour.subtract(Duration(days: jour.weekday - 1));
          return (lundi, lundi.add(const Duration(days: 6)));
        }
      case 'precedent':
        return (DateTime(n.year, n.month - 1, 1), DateTime(n.year, n.month, 0));
      default:
        return (DateTime(n.year, n.month, 1), DateTime(n.year, n.month + 1, 0));
    }
  }

  Future<void> _choisir(String code) async {
    var plage = _plage(code);
    if (code == 'perso') {
      final choisie = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        initialDateRange: DateTimeRange(start: _debut, end: _fin),
      );
      if (choisie == null) return;
      plage = (choisie.start, choisie.end);
    }
    setState(() {
      _code = code;
      _debut = plage.$1;
      _fin = plage.$2;
      _futur = Stats.instance.pour(_debut, _fin);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            titre: 'Statistiques',
            droite: BoutonIcone(
              icone: 'sliders',
              infobulle: tr('Période personnalisée'),
              onTap: () => _choisir('perso'),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final (code, libelle) in _periodes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                      child: PuceVola(
                        libelle: libelle,
                        actif: _code == code,
                        onTap: () => _choisir(code),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${formatDate(_debut)} → ${formatDate(_fin)}',
                style: TextStyle(fontSize: 12.5, color: p.texteDoux),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<PeriodStats>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur : ${snapshot.error}'));
                }
                final s = snapshot.data;
                if (s == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final categories = [...s.categories]
                  ..sort((a, b) => b.amount.compareTo(a.amount));

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    _CarteSolde(
                      solde: s.balance,
                      revenus: s.income,
                      depenses: s.expense,
                    ),
                    const SizedBox(height: 22),
                    _Titre('Dépenses par catégorie', p),
                    const SizedBox(height: 10),
                    CarteVola(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          AnneauDepenses(
                            categories: s.categories,
                            total: s.expense,
                            taille: 150,
                          ),
                          if (categories.isNotEmpty && s.expense > 0) ...[
                            const SizedBox(height: 14),
                            Divider(color: p.bordure),
                            for (final c in categories)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  children: [
                                    PastilleCategorie(c.name, taille: 34),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      formatAr(c.amount),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontTitre,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.texte,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 48,
                                      child: Text(
                                        '${(c.amount / s.expense * 100).round()} %',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.texteDoux,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _Titre('Évolution sur le temps', p),
                    const SizedBox(height: 4),
                    Text(
                      'Cumul des dépenses',
                      style: TextStyle(fontSize: 12.5, color: p.texteDoux),
                    ),
                    const SizedBox(height: 10),
                    CarteVola(
                      padding: const EdgeInsets.fromLTRB(10, 18, 18, 14),
                      child: Column(
                        children: [
                          _Evolution(points: s.points, mensuel: s.monthly),
                          _Pic(points: s.points, mensuel: s.monthly),
                        ],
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

class _Titre extends StatelessWidget {
  const _Titre(this.texte, this.p);

  final String texte;
  final Palette p;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: TextStyle(
        fontFamily: AppTheme.fontTitre,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: p.texte,
      ),
    );
  }
}

/// Carte brune : solde de la période, revenus et dépenses.
class _CarteSolde extends StatelessWidget {
  const _CarteSolde({
    required this.solde,
    required this.revenus,
    required this.depenses,
  });

  final int solde;
  final int revenus;
  final int depenses;

  Widget _boite(Palette p, String icone, Color couleur, String libelle, int v) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: p.surHero.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: couleur),
              child: Pictogramme(icone, taille: 16, couleur: Colors.white),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    libelle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.surHero.withValues(alpha: 0.85),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatAr(v),
                      style: TextStyle(
                        fontFamily: AppTheme.fontTitre,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: p.surHero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CarteHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Solde de la période',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: p.surHero.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatAr(solde),
              style: TextStyle(
                fontFamily: AppTheme.fontTitre,
                fontSize: 34,
                fontWeight: FontWeight.w600,
                color: p.surHero,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _boite(p, 'arrow-up', p.revenu, 'Revenus', revenus),
              const SizedBox(width: 10),
              _boite(p, 'arrow-down', p.depense, 'Dépenses', depenses),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mois le plus dépensier, ou plus forte dépense du jour.
class _Pic extends StatelessWidget {
  const _Pic({required this.points, required this.mensuel});

  final List<EvolutionPoint> points;
  final bool mensuel;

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

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final avecDepense = points.where((pt) => pt.amount > 0).toList();
    if (avecDepense.isEmpty) return const SizedBox.shrink();
    var pic = avecDepense.first;
    for (final pt in avecDepense) {
      if (pt.amount > pic.amount) pic = pt;
    }
    final texte = mensuel
        ? 'Mois le plus dépensier : ${_noms[pic.date.month - 1]} ${pic.date.year}'
        : 'Plus forte dépense du jour : ${formatDate(pic.date)}';

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: p.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Pictogramme('star', taille: 18, couleur: p.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texte,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.texte,
                ),
              ),
            ),
            Text(
              formatAr(pic.amount),
              style: TextStyle(
                fontFamily: AppTheme.fontTitre,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.depense,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Courbe du cumul des dépenses, avec points et zone teintée.
class _Evolution extends StatelessWidget {
  const _Evolution({required this.points, required this.mensuel});

  final List<EvolutionPoint> points;
  final bool mensuel;

  static const _moisCourts = [
    'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
    'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc',
  ];

  List<String> _jours() => switch (Reglages.instance.langue) {
        'en' => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'mg' => ['Alats', 'Tal', 'Alar', 'Alak', 'Zom', 'Asab', 'Alah'],
        _ => ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'],
      };

  String _etiquette(DateTime d, int n) {
    if (mensuel) return tr(_moisCourts[d.month - 1]);
    if (n <= 7) return _jours()[d.weekday - 1];
    return '${d.day}';
  }

  /// Arrondit vers le haut à 1, 2 ou 5 fois une puissance de 10.
  double _arrondiHaut(double v) {
    if (v <= 0) return 1;
    final exposant = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    final f = v / exposant;
    final joli = f <= 1 ? 1 : (f <= 2 ? 2 : (f <= 5 ? 5 : 10));
    return joli * exposant;
  }

  String _compact(double v) {
    if (v >= 1000000) {
      final m = v / 1000000;
      return m == m.roundToDouble() ? '${m.round()}M' : '${m.toStringAsFixed(1)}M';
    }
    if (v >= 1000) return '${(v / 1000).round()}k';
    return '${v.round()}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final tri = [...points]..sort((a, b) => a.date.compareTo(b.date));
    var cumul = 0;
    final spots = <FlSpot>[];
    for (var i = 0; i < tri.length; i++) {
      cumul += tri[i].amount;
      spots.add(FlSpot(i.toDouble(), cumul.toDouble()));
    }

    if (tri.isEmpty || cumul <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'Aucune dépense sur cette période.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.texteDoux),
          ),
        ),
      );
    }

    final n = tri.length;
    final haut = _arrondiHaut(cumul.toDouble());
    final pas = n <= 7 ? 1 : (n <= 16 ? 2 : 5);
    const styleEtiquette = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600);

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: n == 1 ? 1 : (n - 1).toDouble(),
          minY: 0,
          maxY: haut,
          lineTouchData: const LineTouchData(enabled: false),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: haut / 2,
            getDrawingHorizontalLine: (valeur) =>
                FlLine(color: p.bordure, strokeWidth: 1, dashArray: [4, 4]),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: haut / 2,
                getTitlesWidget: (valeur, meta) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    _compact(valeur),
                    textAlign: TextAlign.right,
                    style: styleEtiquette.copyWith(color: p.texteDoux),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 1,
                getTitlesWidget: (valeur, meta) {
                  final i = valeur.round();
                  if (valeur != i.toDouble() || i < 0 || i >= n || i % pas != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _etiquette(tri[i].date, n),
                      style: styleEtiquette.copyWith(color: p.texteDoux),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: n == 1 ? [const FlSpot(0, 0), FlSpot(1, spots.first.y)] : spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: p.principal,
              barWidth: 2.6,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: n <= 31,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(
                  radius: 3.2,
                  color: p.principal,
                  strokeWidth: 0,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: p.principal.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}