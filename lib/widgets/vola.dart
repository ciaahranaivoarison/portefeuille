import 'package:flutter/material.dart' hide Text;

import '../core/app_theme.dart';
import 'pictogramme.dart';
import 'texte.dart';

/// Dégradé brun des cartes « héros » (mode clair et mode sombre).
List<Color> degradeHero(BuildContext context) {
  final p = context.pal;
  final sombre = Theme.of(context).brightness == Brightness.dark;
  return sombre
      ? [p.heroDebut, p.heroFin]
      : const [Color(0xFF5C3822), Color(0xFF8E5D3C)];
}

/// Carte douce du design Vola : fond crème, fine bordure et ombre légère.
class CarteVola extends StatelessWidget {
  const CarteVola({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.couleur,
    this.rayon = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? couleur;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final forme = BorderRadius.circular(rayon);
    return Container(
      decoration: BoxDecoration(
        color: couleur ?? p.surface,
        borderRadius: forme,
        border: Border.all(color: p.bordure),
        boxShadow: [
          BoxShadow(
            color: p.principal.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: forme,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Grande carte brune en dégradé, avec des cercles décoratifs.
class CarteHero extends StatelessWidget {
  const CarteHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final couleurs = degradeHero(context);
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: couleurs,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: couleurs.first.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -44,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surHero.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              left: -26,
              bottom: -56,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surHero.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Bouton réduit à une icône SVG, sans cadre.
class BoutonIcone extends StatelessWidget {
  const BoutonIcone({
    super.key,
    required this.icone,
    required this.onTap,
    this.couleur,
    this.taille = 24,
    this.infobulle,
  });

  final String icone;
  final VoidCallback onTap;
  final Color? couleur;
  final double taille;
  final String? infobulle;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bouton = InkResponse(
      onTap: onTap,
      radius: 26,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Pictogramme(icone, taille: taille, couleur: couleur ?? p.texte),
        ),
      ),
    );
    return infobulle == null ? bouton : Tooltip(message: infobulle!, child: bouton);
  }
}

/// Cercle de couleur douce contenant une icône SVG.
class PastilleSvg extends StatelessWidget {
  const PastilleSvg(
    this.icone, {
    super.key,
    this.taille = 46,
    this.fond,
    this.couleur,
  });

  final String icone;
  final double taille;
  final Color? fond;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fond ?? p.surfaceDouce,
      ),
      child: Pictogramme(icone, taille: taille * 0.48, couleur: couleur ?? p.principal),
    );
  }
}

/// Logo « Vola » : la feuille et le nom.
class LogoVola extends StatelessWidget {
  const LogoVola({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pictogramme('leaf-logo', taille: 28, couleur: p.principal),
        const SizedBox(width: 6),
        Text(
          'Vola',
          style: TextStyle(
            fontFamily: AppTheme.fontTitre,
            fontSize: 27,
            fontWeight: FontWeight.w600,
            color: p.texte,
          ),
        ),
      ],
    );
  }
}

/// En-tête d'un écran : icône à gauche, titre (ou logo) au centre, icône
/// à droite.
class EnteteVola extends StatelessWidget {
  const EnteteVola({super.key, this.gauche, this.titre, this.centre, this.droite});

  final Widget? gauche;
  final String? titre;
  final Widget? centre;
  final Widget? droite;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              SizedBox(width: 48, child: gauche),
              Expanded(
                child: Center(
                  child: centre ??
                      Text(
                        titre ?? '',
                        style: TextStyle(
                          fontFamily: AppTheme.fontTitre,
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                          color: p.texte,
                        ),
                      ),
                ),
              ),
              SizedBox(width: 48, child: droite),
            ],
          ),
        ),
      ),
    );
  }
}