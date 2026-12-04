import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/empreinte_native.dart';
import '../../core/security_service.dart';
import 'decor_vola.dart';
import 'recuperation_page.dart';

// ───────────────────────────── Couleurs ─────────────────────────────

class _C {
  static const fondBas = Color(0xFF4A2916);
  static const creme = Color(0xFFFFF8EE);
  static const cremeTexte = Color(0xFFF6E7D3);
  static const brun = Color(0xFF6B3A1E);
  static const encre = Color(0xFF2A1A10);
  static const erreur = Color(0xFFB5523B);
  static const champ = Color(0xFFFBF1E4);
  static const indice = Color(0xFF9B8573);
}

// ───────────────────────────── Icônes SVG ─────────────────────────────

const _entete = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
    'fill="none" stroke="#000" stroke-width="1.9" stroke-linecap="round" '
    'stroke-linejoin="round">';

const _svgCadenas = '$_entete<rect x="3.5" y="11" width="17" height="10.5" '
    'rx="2.5"/><path d="M7.5 11V7.5a4.5 4.5 0 0 1 9 0V11"/>'
    '<path d="M12 15v2.5"/></svg>';

const _svgOeil = '$_entete<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7-10-7-10-7z"/>'
    '<circle cx="12" cy="12" r="3"/></svg>';

const _svgOeilBarre = '$_entete<path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 '
    '0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 '
    '0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/>'
    '<path d="M1 1l22 22"/></svg>';

const _svgEmpreinte = '$_entete<path d="M12 10a2 2 0 0 0-2 2c0 1.02-.1 2.51-.26 4"/>'
    '<path d="M14 13.12c0 2.38 0 6.38-1 8.88"/>'
    '<path d="M17.29 21.02c.12-.6.43-2.3.5-3.02"/>'
    '<path d="M2 12a10 10 0 0 1 18-6"/><path d="M2 16h.01"/>'
    '<path d="M21.8 16c.2-2 .131-5.354 0-6"/>'
    '<path d="M5 19.5C5.5 18 6 15 6 12a6 6 0 0 1 .34-2"/>'
    '<path d="M8.65 22c.21-.66.45-1.32.57-2"/>'
    '<path d="M9 6.8a6 6 0 0 1 9 5.2v2"/></svg>';

const _svgRetour = '$_entete<path d="M19 12H5M11 6l-6 6 6 6"/></svg>';

const _svgEffacer = '$_entete<path d="M21 5H9l-6 7 6 7h12a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1z"/>'
    '<path d="M17 9.5l-5 5M12 9.5l5 5"/></svg>';

class _Icone extends StatelessWidget {
  const _Icone(this.svg, {required this.taille, required this.couleur});

  final String svg;
  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      svg,
      width: taille,
      height: taille,
      colorFilter: ColorFilter.mode(couleur, BlendMode.srcIn),
    );
  }
}

// ───────────────────────────── Écran ─────────────────────────────

/// Écran de verrouillage : demande le code PIN ou le mot de passe, et lit
/// l'empreinte digitale automatiquement si la biométrie est activée.
/// Sert au lancement de l'application et à confirmer son identité
/// avant de modifier ou de désactiver la protection.
///
/// L'écran ne défile jamais : si la place manque (petite fenêtre, clavier
/// ouvert), tout son contenu se réduit pour rester entier.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.onUnlocked,
    this.annulable = false,
    this.autoriserBiometrie = true,
    this.titre,
  });

  final VoidCallback onUnlocked;
  final bool annulable;
  final bool autoriserBiometrie;
  final String? titre;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with WidgetsBindingObserver {
  final _service = SecurityService.instance;
  final _motDePasseCtrl = TextEditingController();

  String _type = 'pin';
  int _longueur = 4;
  bool _biometrie = false;
  bool _natif = false;
  bool _scan = false;
  bool _pret = false;

  String _saisie = '';
  bool _masque = true;
  String? _erreur;
  String? _messageEmpreinte;
  int _echecs = 0;
  int _secousses = 0;
  int _attente = 0;
  Timer? _minuteur;
  StreamSubscription<ResultatEmpreinte>? _abonnement;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _abonnement = EmpreinteNative.instance.evenements.listen(_surEvenement);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _abonnement?.cancel();
    EmpreinteNative.instance.arreter();
    _minuteur?.cancel();
    _motDePasseCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (!mounted) return;
    if (etat == AppLifecycleState.resumed) {
      if (_pret && _biometrie && _natif && !_scan) _demarrerScan();
    } else if (_scan) {
      setState(() => _scan = false);
    }
  }

  Future<void> _init() async {
    final type = await _service.type();
    final longueur = await _service.longueurPin();
    final bio = widget.autoriserBiometrie && await _service.biometrieActive();
    final natif = bio && await EmpreinteNative.instance.disponible();
    if (!mounted) return;
    setState(() {
      _type = type;
      _longueur = longueur;
      _biometrie = bio;
      _natif = natif;
      _pret = true;
    });
    if (bio) {
      if (natif) {
        _demarrerScan();
      } else {
        _essayerBiometrie();
      }
    }
  }

  /// Lance la lecture d'empreinte intégrée (sans fenêtre système).
  Future<void> _demarrerScan() async {
    if (!mounted || !_natif || !_biometrie) return;
    setState(() {
      _scan = true;
      _messageEmpreinte = null;
    });
    await EmpreinteNative.instance.demarrer();
  }

  /// Solution de secours : la fenêtre d'empreinte ou de visage du système.
  Future<void> _essayerBiometrie() async {
    final ok = await _service.authentifierBiometrie(
      tr("Déverrouillez Gestion d'argent"),
    );
    if (ok && mounted) widget.onUnlocked();
  }

  void _toucherEmpreinte() {
    if (_natif) {
      _demarrerScan();
    } else {
      _essayerBiometrie();
    }
  }

  void _surEvenement(ResultatEmpreinte e) {
    if (!mounted || !_biometrie) return;
    if (e.type == 'succes') {
      widget.onUnlocked();
    } else if (e.type == 'echec') {
      setState(() {
        _messageEmpreinte = 'Empreinte non reconnue. Réessayez.';
        _secousses++;
      });
    } else if (e.type == 'erreur') {
      final code = e.detail;
      if (code == '2' || code == '3') {
        Future<void>.delayed(const Duration(milliseconds: 600), () {
          if (mounted && _scan) _demarrerScan();
        });
      } else if (code == '7' || code == '9') {
        setState(() {
          _scan = false;
          _messageEmpreinte = "Trop d'essais d'empreinte. Utilisez votre code.";
        });
      } else {
        setState(() {
          _scan = false;
          _natif = false;
          _messageEmpreinte =
              "Capteur d'empreinte indisponible. Utilisez votre code.";
        });
      }
    }
  }

  Future<void> _verifier(String code) async {
    final ok = await _service.verifier(code);
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
      return;
    }
    _echecs++;
    setState(() {
      _saisie = '';
      _motDePasseCtrl.clear();
      _erreur = _type == 'pin' ? 'Code incorrect.' : 'Mot de passe incorrect.';
      _secousses++;
    });
    if (_echecs >= 5) _bloquer();
  }

  void _bloquer() {
    _echecs = 0;
    setState(() => _attente = 30);
    _minuteur?.cancel();
    _minuteur = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_attente <= 1) {
        t.cancel();
        setState(() {
          _attente = 0;
          _erreur = null;
        });
      } else {
        setState(() => _attente--);
      }
    });
  }

  void _toucher(String chiffre) {
    if (_attente > 0 || _saisie.length >= _longueur) return;
    setState(() {
      _saisie += chiffre;
      _erreur = null;
      _messageEmpreinte = null;
    });
    if (_saisie.length == _longueur) _verifier(_saisie);
  }

  void _effacer() {
    if (_saisie.isEmpty) return;
    setState(() => _saisie = _saisie.substring(0, _saisie.length - 1));
  }

  void _ouvrirRecuperation() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RecuperationPage(onRecupere: widget.onUnlocked),
      ),
    );
  }

  // ───────────────────────────── Éléments ─────────────────────────────

  /// Fait trembler son contenu à chaque nouvelle erreur.
  Widget _secousse({required Widget child}) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(_secousses),
      tween: Tween<double>(begin: _secousses == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (context, t, enfant) => Transform.translate(
        offset: Offset(math.sin(t * math.pi * 7) * 12 * (1 - t), 0),
        child: enfant,
      ),
      child: child,
    );
  }

  /// Champ en pilule : le mot de passe et l'œil (le cadenas est déjà sur
  /// la carte, il n'est pas répété ici).
  Widget _champ(double s) {
    return Container(
      height: 58 * s,
      padding: EdgeInsets.fromLTRB(24 * s, 0, 14 * s, 0),
      decoration: BoxDecoration(
        color: _C.champ,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFF0DFC9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1AB07A4A),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _motDePasseCtrl,
              obscureText: _masque,
              enabled: _attente == 0,
              onSubmitted: _verifier,
              cursorColor: _C.brun,
              style: TextStyle(fontSize: 17 * s, color: _C.encre),
              decoration: InputDecoration(
                hintText: tr('Mot de passe'),
                hintStyle: TextStyle(fontSize: 17 * s, color: _C.indice),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          InkResponse(
            onTap: () => setState(() => _masque = !_masque),
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: _Icone(
                _masque ? _svgOeil : _svgOeilBarre,
                taille: 25 * s,
                couleur: _C.encre,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Points du code PIN.
  Widget _points(double s) {
    final enErreur = _erreur != null && _saisie.isEmpty;
    final couleur = enErreur ? _C.erreur : _C.brun;
    return SizedBox(
      height: 32 * s,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < _longueur; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.symmetric(horizontal: 9 * s),
              width: 20 * s,
              height: 20 * s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (i < _saisie.length || enErreur)
                    ? couleur
                    : Colors.transparent,
                border: Border.all(color: couleur, width: 2),
              ),
            ),
        ],
      ),
    );
  }

  /// Pavé de chiffres bruns.
  Widget _pave(double s) {
    Widget touche(Widget contenu, VoidCallback surTouche) => Expanded(
          child: InkResponse(
            onTap: _attente > 0
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    surTouche();
                  },
            radius: 34,
            child: SizedBox(height: 54 * s, child: Center(child: contenu)),
          ),
        );

    Widget chiffre(String n) => touche(
          Text(
            n,
            style: TextStyle(
              fontFamily: AppTheme.fontTitre,
              fontSize: 30 * s,
              fontWeight: FontWeight.w600,
              color: _C.brun,
            ),
          ),
          () => _toucher(n),
        );

    return Column(
      children: [
        Row(children: [chiffre('1'), chiffre('2'), chiffre('3')]),
        Row(children: [chiffre('4'), chiffre('5'), chiffre('6')]),
        Row(children: [chiffre('7'), chiffre('8'), chiffre('9')]),
        Row(
          children: [
            Expanded(child: SizedBox(height: 54 * s)),
            chiffre('0'),
            touche(
              _Icone(_svgEffacer, taille: 27 * s, couleur: _C.brun),
              _effacer,
            ),
          ],
        ),
      ],
    );
  }

  Widget _boutonDeverrouiller(double s) {
    final actif = _attente == 0;
    return Opacity(
      opacity: actif ? 1 : 0.6,
      child: Container(
        height: 58 * s,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9A5A2C), Color(0xFF6B3A1E), Color(0xFF55300F)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x556B3A1E),
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: actif ? () => _verifier(_motDePasseCtrl.text) : null,
            child: Center(
              child: Text(
                'Déverrouiller',
                style: TextStyle(
                  fontFamily: AppTheme.fontTitre,
                  fontSize: 22 * s,
                  fontWeight: FontWeight.w700,
                  color: _C.cremeTexte,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _zoneMessage(String message, double s) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: message.isEmpty
          ? SizedBox(height: 14 * s)
          : Padding(
              padding: EdgeInsets.symmetric(vertical: 10 * s),
              child: Text(
                message,
                key: ValueKey<String>(message),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _C.erreur,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
    );
  }

  /// Carte crème avec le cercle brun et son cadenas. La pile de pièces est
  /// posée au-dessus du coin gauche de la carte.
  Widget _carte(bool pin, String message, double s) {
    final diametre = 84 * s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: -14 * s,
            top: diametre / 2 - 94 * s,
            child: PileDePieces(largeur: 62 * s),
          ),
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(top: diametre / 2),
            padding: EdgeInsets.fromLTRB(22, diametre / 2 + 14 * s, 22, 22),
            decoration: BoxDecoration(
              color: _C.creme,
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [
                BoxShadow(color: Color(0x55FFE2BF), blurRadius: 30),
                BoxShadow(
                  color: Color(0x403B1E0E),
                  blurRadius: 26,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  pin ? 'Saisissez votre code PIN' : 'Saisissez votre mot de passe',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.fontTitre,
                    fontSize: 19 * s,
                    fontWeight: FontWeight.w700,
                    color: _C.encre,
                  ),
                ),
                SizedBox(height: 18 * s),
                _secousse(child: pin ? _points(s) : _champ(s)),
                _zoneMessage(message, s),
                if (pin) _pave(s) else _boutonDeverrouiller(s),
              ],
            ),
          ),
          Container(
            width: diametre,
            height: diametre,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF9A5A2C), Color(0xFF5B3016)],
              ),
              border: Border.all(color: const Color(0xFFF3DFC2), width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x553B1E0E),
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: _Icone(_svgCadenas, taille: 38 * s, couleur: _C.cremeTexte),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const double s = 1.0;
    final pin = _type == 'pin';
    final message = _attente > 0
        ? "Trop d'essais. Réessayez dans $_attente s."
        : (_erreur ?? _messageEmpreinte ?? '');
    final sousTitre = widget.titre ?? "Gestion d'argent";

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.fondBas,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _C.fondBas,
        body: Stack(
          children: [
            const Positioned.fill(child: FondVola()),
            SafeArea(
              child: !_pret
                  ? const Center(
                      child: CircularProgressIndicator(color: _C.cremeTexte),
                    )
                  : LayoutBuilder(
                      builder: (context, contraintes) {
                        // Pas de défilement : le contenu se réduit pour
                        // toujours tenir entièrement dans l'espace libre.
                        return Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: contraintes.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.annulable)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 10),
                                        child: IconButton(
                                          icon: const _Icone(
                                            _svgRetour,
                                            taille: 26,
                                            couleur: _C.cremeTexte,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).maybePop(),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 8 * s),
                                  const LogoFeuilles(taille: 118 * s),
                                  Text(
                                    'Vola',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontTitre,
                                      fontSize: 76 * s,
                                      fontWeight: FontWeight.w500,
                                      height: 1.05,
                                      color: _C.cremeTexte,
                                    ),
                                  ),
                                  Text(
                                    sousTitre,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontTitre,
                                      fontSize: 25 * s,
                                      fontWeight: FontWeight.w500,
                                      color: _C.cremeTexte,
                                    ),
                                  ),
                                  if (widget.titre == null) ...[
                                    const SizedBox(height: 16 * s),
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 250 * s),
                                      child: Text(
                                        'Prenez le contrôle de vos finances',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontTitre,
                                          fontStyle: FontStyle.italic,
                                          fontSize: 18 * s,
                                          height: 1.3,
                                          color: _C.cremeTexte
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 22 * s),
                                  _carte(pin, message, s),
                                  if (_biometrie) ...[
                                    const SizedBox(height: 14 * s),
                                    _BoutonEmpreinte(
                                      onTap: _toucherEmpreinte,
                                      actif: _scan,
                                      taille: 80 * s,
                                    ),
                                    const SizedBox(height: 8 * s),
                                    Text(
                                      'Ou utilisez votre empreinte',
                                      style: TextStyle(
                                        fontSize: 14 * s,
                                        color: _C.cremeTexte
                                            .withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ],
                                  if (!widget.annulable)
                                    TextButton(
                                      onPressed: _ouvrirRecuperation,
                                      child: Text(
                                        pin
                                            ? 'Code PIN oublié ?'
                                            : 'Mot de passe oublié ?',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.underline,
                                          decorationColor: _C.cremeTexte,
                                          color: _C.cremeTexte
                                              .withValues(alpha: 0.85),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 10 * s),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rond d'empreinte brun, avec un halo qui pulse pendant la lecture.
class _BoutonEmpreinte extends StatefulWidget {
  const _BoutonEmpreinte({
    required this.onTap,
    required this.actif,
    required this.taille,
  });

  final VoidCallback onTap;
  final bool actif;
  final double taille;

  @override
  State<_BoutonEmpreinte> createState() => _BoutonEmpreinteState();
}

class _BoutonEmpreinteState extends State<_BoutonEmpreinte>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.actif) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _BoutonEmpreinte ancien) {
    super.didUpdateWidget(ancien);
    if (widget.actif && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.actif && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.taille;
    return SizedBox(
      width: t * 1.5,
      height: t * 1.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final v = _ctrl.value;
              return Container(
                width: t * (1 + 0.45 * v),
                height: t * (1 + 0.45 * v),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _C.cremeTexte.withValues(
                      alpha: widget.actif ? 0.5 * (1 - v) : 0,
                    ),
                    width: 2,
                  ),
                ),
              );
            },
          ),
          Container(
            width: t,
            height: t,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF9A5A2C), Color(0xFF5B3016)],
              ),
              border: Border.all(color: const Color(0xFFF3DFC2), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x553B1E0E),
                  blurRadius: 14,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                child: Center(
                  child: _Icone(
                    _svgEmpreinte,
                    taille: t * 0.56,
                    couleur: _C.cremeTexte,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}