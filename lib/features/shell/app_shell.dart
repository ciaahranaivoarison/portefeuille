import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../widgets/pictogramme.dart';
import '../accounts/accounts_page.dart';
import '../budgets/budgets_page.dart';
import '../history/history_page.dart';
import '../home/home_page.dart';
import '../stats/stats_page.dart';

/// Structure principale : le contenu et le menu du bas.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  /// Nom de l'icône SVG et libellé de chaque onglet.
  static const _entrees = <(String, String)>[
    ('home', 'Accueil'),
    ('wallet', 'Comptes'),
    ('receipt', 'Historique'),
    ('target', 'Budgets'),
    ('bar-chart', 'Stats'),
  ];

  void _aller(int i) {
    if (i != _index) setState(() => _index = i);
  }

  Widget _page(int i) => switch (i) {
        0 => HomePage(surOnglet: _aller),
        1 => const AccountsPage(),
        2 => const HistoryPage(),
        3 => const BudgetsPage(),
        _ => const StatsPage(),
      };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final sombre = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (sombre ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.fond,
        systemNavigationBarIconBrightness:
            sombre ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey<int>(_index),
            child: _page(_index),
          ),
        ),
        bottomNavigationBar: _BarreMenu(
          index: _index,
          entrees: _entrees,
          onTap: _aller,
        ),
      ),
    );
  }
}

/// Menu flottant en pilule : l'onglet actif est un bloc brun avec son
/// icône et son nom en blanc.
class _BarreMenu extends StatelessWidget {
  const _BarreMenu({
    required this.index,
    required this.entrees,
    required this.onTap,
  });

  final int index;
  final List<(String, String)> entrees;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: p.bordure),
            boxShadow: [
              BoxShadow(
                color: p.principal.withValues(alpha: 0.16),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < entrees.length; i++)
                Expanded(
                  child: _Onglet(
                    icone: entrees[i].$1,
                    libelle: entrees[i].$2,
                    actif: i == index,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  const _Onglet({
    required this.icone,
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  final String icone;
  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const duree = Duration(milliseconds: 260);
    final couleur = actif ? p.surPrincipal : p.texteDoux;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: duree,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: actif
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.principal, Color.lerp(p.principal, p.accent, 0.5)!],
                )
              : null,
          borderRadius: BorderRadius.circular(22),
          boxShadow: actif
              ? [
                  BoxShadow(
                    color: p.principal.withValues(alpha: 0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pictogramme(icone, taille: 22, couleur: couleur),
            const SizedBox(height: 3),
            Text(
              libelle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: actif ? FontWeight.w700 : FontWeight.w600,
                color: couleur,
              ),
            ),
          ],
        ),
      ),
    );
  }
}