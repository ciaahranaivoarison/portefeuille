import 'package:flutter/material.dart' hide Text;

import '../core/app_theme.dart';
import 'texte.dart';

/// Puce de filtre : brune en dégradé quand elle est choisie, beige sinon.
class PuceVola extends StatelessWidget {
  const PuceVola({
    super.key,
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        gradient: actif
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.principal, Color.lerp(p.principal, p.accent, 0.5)!],
              )
            : null,
        color: actif ? null : p.surfaceDouce,
        borderRadius: BorderRadius.circular(22),
        boxShadow: actif
            ? [
                BoxShadow(
                  color: p.principal.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: actif ? p.surPrincipal : p.texteDoux,
              ),
            ),
          ),
        ),
      ),
    );
  }
}