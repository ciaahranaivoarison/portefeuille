import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

String _n(double v) => v.toStringAsFixed(1);

/// Une feuille : sa base, sa pointe et sa demi-largeur.
class _Feuille {
  const _Feuille(this.x0, this.y0, this.x1, this.y1, this.largeur);

  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double largeur;

  double get _longueur {
    final dx = x1 - x0;
    final dy = y1 - y0;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Vecteur unitaire de la base vers la pointe.
  (double, double) get _axe => ((x1 - x0) / _longueur, (y1 - y0) / _longueur);

  /// Vecteur unitaire perpendiculaire à l'axe.
  (double, double) get _normale {
    final (ax, ay) = _axe;
    return (-ay, ax);
  }

  /// Contour : deux courbes qui se rejoignent en pointe.
  String contour() {
    final mx = (x0 + x1) / 2;
    final my = (y0 + y1) / 2;
    final (nx, ny) = _normale;
    final c1x = mx + nx * largeur * 2.0;
    final c1y = my + ny * largeur * 2.0;
    final c2x = mx - nx * largeur * 1.7;
    final c2y = my - ny * largeur * 1.7;
    return 'M${_n(x0)} ${_n(y0)}Q${_n(c1x)} ${_n(c1y)} ${_n(x1)} ${_n(y1)}'
        'Q${_n(c2x)} ${_n(c2y)} ${_n(x0)} ${_n(y0)}Z';
  }

  /// Nervure centrale, très légèrement courbée.
  String nervure() {
    final mx = (x0 + x1) / 2;
    final my = (y0 + y1) / 2;
    final (nx, ny) = _normale;
    return 'M${_n(x0)} ${_n(y0)}Q${_n(mx + nx * largeur * 0.18)} '
        '${_n(my + ny * largeur * 0.18)} ${_n(x1)} ${_n(y1)}';
  }

  /// Petites nervures en arête de poisson, tournées vers la pointe.
  String nervures(int n) {
    final (ax, ay) = _axe;
    final (nx, ny) = _normale;
    final b = StringBuffer();
    for (var k = 1; k <= n; k++) {
      final t = k / (n + 1);
      final px = x0 + (x1 - x0) * t;
      final py = y0 + (y1 - y0) * t;
      final w = largeur * 4 * t * (1 - t) * 0.9;
      final e1x = px + nx * w + ax * w * 0.7;
      final e1y = py + ny * w + ay * w * 0.7;
      final e2x = px - nx * w + ax * w * 0.7;
      final e2y = py - ny * w + ay * w * 0.7;
      b.write(
        'M${_n(px)} ${_n(py)}L${_n(e1x)} ${_n(e1y)}'
        'M${_n(px)} ${_n(py)}L${_n(e2x)} ${_n(e2y)}',
      );
    }
    return b.toString();
  }
}

/// Un groupe de feuilles vertes, de la base sombre à la pointe claire.
String _groupeFeuilles(
  List<_Feuille> feuilles,
  double largeur,
  double hauteur, {
  required String clair,
  required String fonce,
}) {
  final b = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" '
    'viewBox="0 0 ${_n(largeur)} ${_n(hauteur)}"><defs>',
  );
  for (var i = 0; i < feuilles.length; i++) {
    final f = feuilles[i];
    b.write(
      '<linearGradient id="g$i" gradientUnits="userSpaceOnUse" '
      'x1="${_n(f.x0)}" y1="${_n(f.y0)}" x2="${_n(f.x1)}" y2="${_n(f.y1)}">'
      '<stop offset="0" stop-color="$fonce"/>'
      '<stop offset="1" stop-color="$clair"/></linearGradient>',
    );
  }
  b.write('</defs>');
  for (var i = 0; i < feuilles.length; i++) {
    final f = feuilles[i];
    b.write('<path d="${f.contour()}" fill="url(#g$i)"/>');
    b.write(
      '<path d="${f.nervure()}" stroke="#34401C" stroke-opacity=".5" '
      'stroke-width="1.6" stroke-linecap="round" fill="none"/>',
    );
    b.write(
      '<path d="${f.nervures(5)}" stroke="#34401C" stroke-opacity=".3" '
      'stroke-width="1.1" stroke-linecap="round" fill="none"/>',
    );
  }
  b.write('</svg>');
  return b.toString();
}

/// Feuilles du haut du bord gauche : vert olive doux.
final String _svgFeuillesHaut = _groupeFeuilles(
  const [
    _Feuille(-8, 72, 122, 14, 17),
    _Feuille(-10, 178, 168, 150, 24),
    _Feuille(-8, 300, 120, 262, 18),
  ],
  170,
  330,
  clair: '#9CA566',
  fonce: '#4F5B2E',
);

/// Feuilles du coin inférieur gauche.
final String _svgFeuillesBas = _groupeFeuilles(
  const [
    _Feuille(-6, 128, 74, 10, 16),
    _Feuille(14, 138, 140, 98, 17),
  ],
  150,
  140,
  clair: '#9CA566',
  fonce: '#4F5B2E',
);

/// Plis de satin : bandes claires et sombres très douces.
const String _svgPlis =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 800" '
    'preserveAspectRatio="none"><defs>'
    '<linearGradient id="p1" x1="0" y1="0" x2="1" y2="0">'
    '<stop offset="0" stop-color="#FFE9CC" stop-opacity=".30"/>'
    '<stop offset="1" stop-color="#FFE9CC" stop-opacity="0"/></linearGradient>'
    '<linearGradient id="p2" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#2B130A" stop-opacity="0"/>'
    '<stop offset="1" stop-color="#2B130A" stop-opacity=".38"/></linearGradient>'
    '</defs>'
    '<path d="M0 90C110 60 250 150 400 110V330C260 360 120 270 0 300Z" '
    'fill="url(#p1)"/>'
    '<path d="M0 430C130 380 270 470 400 410V800H0Z" fill="url(#p2)"/>'
    '<path d="M120 0C200 120 160 260 330 420" stroke="#FFE6C4" '
    'stroke-opacity=".10" stroke-width="46" fill="none" stroke-linecap="round"/>'
    '</svg>';

String _construireLogo() {
  const a = _Feuille(18, 142, 138, 10, 31);
  const b = _Feuille(40, 146, 144, 80, 21);
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 150 150"><defs>'
      '<linearGradient id="la" gradientUnits="userSpaceOnUse" '
      'x1="18" y1="142" x2="138" y2="10">'
      '<stop offset="0" stop-color="#E4C294"/>'
      '<stop offset=".55" stop-color="#F8E9D2"/>'
      '<stop offset="1" stop-color="#FFFFFF"/></linearGradient>'
      '<linearGradient id="lb" gradientUnits="userSpaceOnUse" '
      'x1="40" y1="146" x2="144" y2="80">'
      '<stop offset="0" stop-color="#EBCFA6"/>'
      '<stop offset="1" stop-color="#FFF8EC"/></linearGradient></defs>'
      '<path d="${a.contour()}" fill="url(#la)" stroke="#B98652" '
      'stroke-opacity=".55" stroke-width="1.3"/>'
      '<path d="${a.nervure()}" stroke="#7A4A28" stroke-width="2.6" '
      'stroke-linecap="round" fill="none"/>'
      '<path d="${a.nervures(5)}" stroke="#7A4A28" stroke-width="1.9" '
      'stroke-linecap="round" fill="none"/>'
      '<path d="${b.contour()}" fill="url(#lb)" stroke="#B98652" '
      'stroke-opacity=".55" stroke-width="1.3"/>'
      '<path d="${b.nervure()}" stroke="#7A4A28" stroke-width="2.2" '
      'stroke-linecap="round" fill="none"/>'
      '<path d="${b.nervures(3)}" stroke="#7A4A28" stroke-width="1.6" '
      'stroke-linecap="round" fill="none"/>'
      '</svg>';
}

String _construirePieces() {
  final b = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 90 130"><defs>'
    '<linearGradient id="o" x1="0" y1="0" x2="1" y2="0">'
    '<stop offset="0" stop-color="#6F430F"/>'
    '<stop offset=".2" stop-color="#C9963F"/>'
    '<stop offset=".48" stop-color="#F6DB8E"/>'
    '<stop offset=".78" stop-color="#C58B2E"/>'
    '<stop offset="1" stop-color="#6A3F0E"/></linearGradient></defs>'
    '<ellipse cx="45" cy="119" rx="43" ry="8" fill="#2A1408" fill-opacity=".30"/>'
    '<ellipse cx="45" cy="115" rx="40" ry="7" fill="#F3DDBE" fill-opacity=".20"/>',
  );
  for (var i = 0; i < 9; i++) {
    final y = 106.0 - i * 10.5;
    final dx = ((i % 3) - 1) * 1.6;
    b.write(
      '<rect x="${_n(14 + dx)}" y="${_n(y)}" width="62" height="11.5" '
      'rx="5.75" fill="url(#o)" stroke="#5E3A0F" stroke-opacity=".5" '
      'stroke-width=".8"/>',
    );
    b.write(
      '<path d="M${_n(21 + dx)} ${_n(y + 4.5)}H${_n(69 + dx)}" '
      'stroke="#FFF1C2" stroke-opacity=".35" stroke-width=".9" '
      'stroke-linecap="round"/>',
    );
  }
  b.write(
    '<ellipse cx="45" cy="${_n(106 - 8 * 10.5 + 3)}" rx="31" ry="6.5" '
    'fill="#F9E6B3" stroke="#C99A45" stroke-width=".9"/></svg>',
  );
  return b.toString();
}

final String _svgLogo = _construireLogo();
final String _svgPieces = _construirePieces();

/// Logo : deux feuilles crème aux nervures brunes.
class LogoFeuilles extends StatelessWidget {
  const LogoFeuilles({super.key, this.taille = 120});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svgLogo, width: taille, height: taille);
  }
}

/// Pile de pièces dorées avec son ombre.
class PileDePieces extends StatelessWidget {
  const PileDePieces({super.key, this.largeur = 62});

  final double largeur;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svgPieces,
      width: largeur,
      height: largeur * 130 / 90,
    );
  }
}

/// Fond de l'écran de verrouillage : dégradé brun, plis de satin, halo doré
/// et feuilles olive floutées sur le bord gauche.
class FondVola extends StatelessWidget {
  const FondVola({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight;
        final flou = ui.ImageFilter.blur(sigmaX: 1.3, sigmaY: 1.3);
        return Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-0.7, -1),
                    end: Alignment(0.6, 1),
                    colors: [
                      Color(0xFFC98F63),
                      Color(0xFF9B5F38),
                      Color(0xFF6C3B21),
                      Color(0xFF4A2916),
                    ],
                    stops: [0.0, 0.36, 0.72, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: SvgPicture.string(_svgPlis, fit: BoxFit.fill),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.35, -0.5),
                    radius: 0.85,
                    colors: [Color(0x38FFE2BF), Color(0x00FFE2BF)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: h * 0.05,
              width: 124,
              child: Opacity(
                opacity: 0.82,
                child: ImageFiltered(
                  imageFilter: flou,
                  child: SvgPicture.string(_svgFeuillesHaut),
                ),
              ),
            ),
            Positioned(
              left: 0,
              bottom: -4,
              width: 128,
              child: Opacity(
                opacity: 0.85,
                child: ImageFiltered(
                  imageFilter: flou,
                  child: SvgPicture.string(_svgFeuillesBas),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}