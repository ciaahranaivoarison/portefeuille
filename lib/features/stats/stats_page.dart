import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../core/reglages.dart';
import '../../data/stats.dart';
import '../../widgets/anneau_depenses.dart';
import '../../widgets/puce_vola.dart';
import '../../widgets/vola.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  String _code = 'mois'; // 'semaine', 'mois', 'precedent' ou 'perso'
  DateTimeRange? _perso;
  late Future<PeriodStats> _futur = _charger();

  /// Premier et dernier jour de la période choisie.
  (DateTime, DateTime) _plage() {
    final n = DateTime.now();
    final jour = DateTime(n.year, n.month, n.day);
    switch (_code) {
      case 'semaine':
        {
          final lundi = jour.subtract(Duration(days: jour.weekday - 1));
          return (lundi, lundi.add(const Duration(days: 6)));
        }
      case 'precedent':
        return (DateTime(n.year, n.month - 1, 1), DateTime(n.year, n.month, 0));
      case 'perso':
        {
          final r = _perso;
          if (r != null) return (r.start, r.end);
          return (DateTime(n.year, n.month, 1), DateTime(n.year, n.month + 1, 0));
        }
      default:
        return (DateTime(n.year, n.month, 1), DateTime(n.year, n.month + 1, 0));
    }
  }

  Future<PeriodStats> _charger() {
    final (debut, fin) = _plage();
    return Stats.instance.pour(debut, fin);
  }

  void _choisir(String code) {
    setState(() {
      _code = code;
      _futur = _charger();
    });
  }

  Future<void> _personnaliser() async {
    final choisie = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _perso,
    );
    if (choisie == null) return;
    setState(() {
      _perso = choisie;
      _code = 'perso';
      _futur = _charger();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (debut, fin) = _plage();

    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            titre: 'Statistiques',
            droite: BoutonIcone(
              icone: 'sliders',
              infobulle: tr('Période personnalisée'),
              onTap: _personnaliser,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final (code, libelle) in const [
                  ('semaine', 'Cette semaine'),
                  ('mois', 'Ce mois'),
                  ('precedent', 'Mois dernier'),
                ])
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
                if (_perso != null)
                  Center(
                    child: PuceVola(
                      libelle: 'Personnalisée',
                      actif: _code == 'perso',
                      onTap: () => _choisir('perso'),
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
                '${formatDate(debut)} – ${formatDate(fin)}',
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
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    _Titre('Dépenses par catégorie', p),
                    const SizedBox(height: 10),
                    CarteVola(
                      padding: const EdgeInsets.all(18),
                      child: AnneauDepenses(
                        categories: s.categories,
                        total: s.expense,
                        taille: 150,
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
                      padding: const EdgeInsets.fromLTRB(10, 18, 18, 12),
                      child: _Evolution(points: s.points, mensuel: s.monthly),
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
              spots: n == 1 ? [FlSpot(0, 0), spots.first.copyWith(x: 1)] : spots,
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