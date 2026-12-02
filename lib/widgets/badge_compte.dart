import 'package:flutter/material.dart' hide Text;

import '../core/app_theme.dart';
import 'pictogramme.dart';
import 'texte.dart';

/// Badge d'un compte : carré stylisé pour MVola, Orange Money et Airtel
/// Money, icône SVG selon le type (espèces, banque, mobile money) sinon.
class BadgeCompte extends StatelessWidget {
  const BadgeCompte({
    super.key,
    required this.nom,
    required this.type,
    this.taille = 46,
  });

  final String nom;
  final String type;
  final double taille;

  Widget _carre(Color fond, Widget enfant) {
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(taille * 0.3),
      ),
      child: enfant,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final n = nom.toLowerCase();

    if (n.contains('mvola')) {
      return _carre(
        const Color(0xFF2FA24F),
        Text(
          'MVola',
          style: TextStyle(
            fontSize: taille * 0.24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      );
    }
    if (n.contains('orange')) {
      return _carre(
        const Color(0xFFFF7900),
        Pictogramme('transfer', taille: taille * 0.5, couleur: Colors.white),
      );
    }
    if (n.contains('airtel')) {
      return _carre(
        const Color(0xFFE4002B),
        Text(
          'a',
          style: TextStyle(
            fontFamily: AppTheme.fontTitre,
            fontStyle: FontStyle.italic,
            fontSize: taille * 0.6,
            fontWeight: FontWeight.w800,
            height: 1,
            color: Colors.white,
          ),
        ),
      );
    }

    switch (type) {
      case 'cash':
        return _carre(
          p.revenu.withValues(alpha: 0.16),
          Pictogramme('banknote', taille: taille * 0.52, couleur: p.revenu),
        );
      case 'bank':
        return _carre(
          p.surfaceDouce,
          Pictogramme('landmark', taille: taille * 0.52, couleur: p.principal),
        );
      default:
        return _carre(
          p.surfaceDouce,
          Pictogramme('mobile-money', taille: taille * 0.52, couleur: p.principal),
        );
    }
  }
}