import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Text;

import '../core/app_theme.dart';
import '../core/formats.dart';
import '../data/stats.dart';
import 'texte.dart';

const couleursAnneau = <Color>[
  Color(0xFFB5523B),
  Color(0xFFE0A030),
  Color(0xFF8B9A4A),
  Color(0xFFC8B494),
];

/// Anneau des dépenses par catégorie, avec sa légende en pourcentages.
class AnneauDepenses extends StatelessWidget {
  const AnneauDepenses({
    super.key,
    required this.categories,
    required this.total,
    this.taille = 160,
  });

  final List<CategoryTotal> categories;
  final int total;
  final double taille;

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
            'Aucune dépense sur cette période.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.texteDoux),
          ),
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: taille,
          height: taille,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: taille * 0.31,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < parts.length; i++)
                      PieChartSectionData(
                        value: parts[i].$2.toDouble(),
                        color: couleursAnneau[i % couleursAnneau.length],
                        radius: taille * 0.15,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: taille * 0.56,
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
                          fontSize: 14,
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
                          color: couleursAnneau[i % couleursAnneau.length],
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