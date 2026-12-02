import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../data/repository.dart';
import '../../data/stats.dart';
import '../../widgets/anneau_depenses.dart';
import '../../widgets/badge_compte.dart';
import '../../widgets/bouton_vola.dart';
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
    required this.comptes,
  });

  final int total;
  final int revenus;
  final int depenses;
  final int restant;
  final List<CategoryTotal> categories;
  final List<AccountBalance> comptes;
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
      comptes: comptes,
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
                    _CarteRestant(
                      restant: d.restant,
                      revenus: d.revenus,
                      depenses: d.depenses,
                      onTap: () => widget.surOnglet(4),
                    ),
                    const SizedBox(height: 22),
                    _Titre('Aperçu des dépenses', p),
                    const SizedBox(height: 10),
                    CarteVola(
                      padding: const EdgeInsets.all(18),
                      child: AnneauDepenses(
                        categories: d.categories,
                        total: d.depenses,
                        taille: 150,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _Titre('Mes comptes', p),
                    const SizedBox(height: 10),
                    for (final c in d.comptes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CarteVola(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          onTap: () => widget.surOnglet(1),
                          child: Row(
                            children: [
                              BadgeCompte(nom: c.name, type: c.type, taille: 42),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                formatAr(c.balance),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontTitre,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: c.balance < 0 ? p.depense : p.texte,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    BoutonVola(
                      libelle: 'Ajouter une opération',
                      icone: 'plus',
                      onTap: _ajouter,
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        "Gestion d'argent · Votre carnet de comptes",
                        style: TextStyle(fontSize: 12, color: p.texteDoux),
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

/// Argent restant du mois, avec la part des revenus déjà dépensée.
class _CarteRestant extends StatelessWidget {
  const _CarteRestant({
    required this.restant,
    required this.revenus,
    required this.depenses,
    required this.onTap,
  });

  final int restant;
  final int revenus;
  final int depenses;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final part = revenus <= 0 ? 0.0 : depenses / revenus;
    final couleurBarre = part >= 1 ? p.depense : p.accent;

    return CarteVola(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                      formatAr(restant),
                      style: TextStyle(
                        fontFamily: AppTheme.fontTitre,
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: restant < 0 ? p.depense : p.texte,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Revenus moins dépenses du mois',
                      style: TextStyle(fontSize: 11.5, color: p.texteDoux),
                    ),
                  ],
                ),
              ),
              Pictogramme('chevron-right', taille: 22, couleur: p.texteDoux),
            ],
          ),
          if (revenus > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Stack(
                children: [
                  Container(height: 8, color: p.surfaceDouce),
                  FractionallySizedBox(
                    widthFactor: part.clamp(0.0, 1.0),
                    child: Container(height: 8, color: couleurBarre),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${(part * 100).round()} % de vos revenus du mois sont dépensés',
              style: TextStyle(fontSize: 12, color: p.texteDoux),
            ),
          ],
        ],
      ),
    );
  }
}