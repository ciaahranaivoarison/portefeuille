import 'package:flutter/material.dart' hide Text;
import 'package:gestion_argent/widgets/texte.dart';

import '../../core/app_theme.dart';
import '../../core/formats.dart';
import '../../data/operations.dart';
import '../../data/repository.dart';
import '../../widgets/etat_vide.dart';
import '../../widgets/pastille_categorie.dart';
import '../../widgets/pictogramme.dart';
import '../../widgets/puce_vola.dart';
import '../../widgets/vola.dart';
import '../add_operation/add_operation_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

/// Résultat de la feuille de filtres (compte et catégorie).
class _Filtres {
  const _Filtres({
    this.compteId,
    this.compteNom,
    this.categorieId,
    this.categorieNom,
  });

  final int? compteId;
  final String? compteNom;
  final int? categorieId;
  final String? categorieNom;
}

class _HistoryPageState extends State<HistoryPage> {
  final _rechercheCtrl = TextEditingController();
  String _type = 'all'; // 'all', 'income', 'expense' ou 'transfer'
  String _recherche = '';
  int? _compteId;
  String? _compteNom;
  int? _categorieId;
  String? _categorieNom;
  DateTimeRange? _periode;
  late Future<List<TransactionItem>> _futur = _charger();

  @override
  void dispose() {
    _rechercheCtrl.dispose();
    super.dispose();
  }

  Future<List<TransactionItem>> _charger() async {
    final liste = await Operations.instance.lister(
      recherche: _recherche,
      compteId: _compteId,
      categorieId: _categorieId,
      debut: _periode?.start,
      fin: _periode?.end,
    );
    final filtrees =
        _type == 'all' ? liste : liste.where((t) => t.type == _type).toList();
    filtrees.sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
    return filtrees;
  }

  void _recharger() {
    setState(() {
      _futur = _charger();
    });
  }

  Future<void> _ouvrir(TransactionItem t) async {
    final change = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddOperationPage(transaction: t)),
    );
    if (change == true) _recharger();
  }

  Future<void> _choisirPeriode() async {
    final choisie = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _periode,
    );
    if (choisie == null) return;
    _periode = choisie;
    _recharger();
  }

  Future<void> _filtrer() async {
    final r = await showModalBottomSheet<_Filtres>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FeuilleFiltres(
        compteId: _compteId,
        categorieId: _categorieId,
      ),
    );
    if (r == null) return;
    _compteId = r.compteId;
    _compteNom = r.compteNom;
    _categorieId = r.categorieId;
    _categorieNom = r.categorieNom;
    _recharger();
  }

  /// Regroupe les opérations par jour (déjà triées du plus récent au plus ancien).
  List<(DateTime, List<TransactionItem>)> _grouper(List<TransactionItem> items) {
    final groupes = <(DateTime, List<TransactionItem>)>[];
    for (final t in items) {
      final jour = DateTime(t.date.year, t.date.month, t.date.day);
      if (groupes.isNotEmpty && groupes.last.$1 == jour) {
        groupes.last.$2.add(t);
      } else {
        groupes.add((jour, [t]));
      }
    }
    return groupes;
  }

  String _titreJour(DateTime jour) {
    final n = DateTime.now();
    final aujourdhui = DateTime(n.year, n.month, n.day);
    final difference = aujourdhui.difference(jour).inDays;
    if (difference == 0) return "${tr("Aujourd'hui")} – ${formatDate(jour)}";
    if (difference == 1) return '${tr('Hier')} – ${formatDate(jour)}';
    return formatDate(jour);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final actifs = <Widget>[
      if (_periode != null)
        _PuceActive(
          libelle:
              '${formatDate(_periode!.start)} → ${formatDate(_periode!.end)}',
          onSupprimer: () {
            _periode = null;
            _recharger();
          },
        ),
      if (_compteNom != null)
        _PuceActive(
          libelle: _compteNom!,
          onSupprimer: () {
            _compteId = null;
            _compteNom = null;
            _recharger();
          },
        ),
      if (_categorieNom != null)
        _PuceActive(
          libelle: _categorieNom!,
          onSupprimer: () {
            _categorieId = null;
            _categorieNom = null;
            _recharger();
          },
        ),
    ];

    return Scaffold(
      body: Column(
        children: [
          EnteteVola(
            titre: 'Historique',
            droite: BoutonIcone(
              icone: 'sliders',
              infobulle: tr('Filtres'),
              onTap: _filtrer,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _ChampRecherche(
              controller: _rechercheCtrl,
              onChanged: (texte) {
                _recherche = texte;
                _recharger();
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final (code, libelle) in const [
                  ('all', 'Toutes'),
                  ('income', 'Revenus'),
                  ('expense', 'Dépenses'),
                  ('transfer', 'Transferts'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                      child: PuceVola(
                        libelle: libelle,
                        actif: _type == code,
                        onTap: () {
                          _type = code;
                          _recharger();
                        },
                      ),
                    ),
                  ),
                _BoutonCalendrier(
                  actif: _periode != null,
                  onTap: _choisirPeriode,
                ),
              ],
            ),
          ),
          if (actifs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(spacing: 8, runSpacing: 8, children: actifs),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<TransactionItem>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur : ${snapshot.error}'));
                }
                final items = snapshot.data;
                if (items == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (items.isEmpty) {
                  final filtre = _recherche.trim().isNotEmpty ||
                      _type != 'all' ||
                      actifs.isNotEmpty;
                  return filtre
                      ? const EtatVide(
                          titre: 'Aucun résultat',
                          message:
                              'Modifiez la recherche ou effacez les filtres.',
                        )
                      : const EtatVide(
                          titre: 'Aucune opération',
                          message:
                              "Appuyez sur le + de l'accueil pour saisir la première opération.",
                        );
                }
                final groupes = _grouper(items);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    for (final g in groupes) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 10),
                        child: Text(
                          _titreJour(g.$1),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.texte,
                          ),
                        ),
                      ),
                      for (final t in g.$2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _LigneOperation(
                            t: t,
                            onTap: () => _ouvrir(t),
                          ),
                        ),
                    ],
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

/// Barre de recherche en pilule, avec loupe SVG.
class _ChampRecherche extends StatelessWidget {
  const _ChampRecherche({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: p.bordure),
        boxShadow: [
          BoxShadow(
            color: p.principal.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Pictogramme('search', taille: 20, couleur: p.texteDoux),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: tr('Rechercher une opération…'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, valeur, _) {
              if (valeur.text.isEmpty) return const SizedBox.shrink();
              return InkResponse(
                onTap: () {
                  controller.clear();
                  onChanged('');
                },
                radius: 20,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Pictogramme('x', taille: 18, couleur: p.texteDoux),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Bouton calendrier (filtre par période) : brun quand une période est active.
class _BoutonCalendrier extends StatelessWidget {
  const _BoutonCalendrier({required this.actif, required this.onTap});

  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 44,
        height: 40,
        decoration: BoxDecoration(
          color: actif ? p.principal : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: actif ? p.principal : p.bordure),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Center(
              child: Pictogramme(
                'calendar',
                taille: 21,
                couleur: actif ? p.surPrincipal : p.principal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petite pastille d'un filtre actif, avec sa croix de suppression.
class _PuceActive extends StatelessWidget {
  const _PuceActive({required this.libelle, required this.onSupprimer});

  final String libelle;
  final VoidCallback onSupprimer;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 6, 5),
      decoration: BoxDecoration(
        color: p.principal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            libelle,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: p.principal,
            ),
          ),
          const SizedBox(width: 4),
          InkResponse(
            onTap: onSupprimer,
            radius: 16,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Pictogramme('x', taille: 14, couleur: p.principal),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une opération : rond d'icône, titre, sous-titre et montant coloré.
class _LigneOperation extends StatelessWidget {
  const _LigneOperation({required this.t, required this.onTap});

  final TransactionItem t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final note = (t.note ?? '').trim();
    final categorie = t.categoryName ?? 'Sans catégorie';

    final String titre;
    final String sousTitre;
    final Widget icone;
    final String montant;
    final Color couleur;

    switch (t.type) {
      case 'income':
        titre = note.isNotEmpty ? note : categorie;
        sousTitre =
            note.isNotEmpty ? '$categorie · ${t.accountName}' : t.accountName;
        icone = Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: p.revenu),
          child: const Pictogramme('arrow-up', taille: 23, couleur: Colors.white),
        );
        montant = '+ ${formatAr(t.amount)}';
        couleur = p.revenu;
      case 'expense':
        titre = note.isNotEmpty ? note : categorie;
        sousTitre =
            note.isNotEmpty ? '$categorie · ${t.accountName}' : t.accountName;
        icone = PastilleCategorie(categorie, taille: 46);
        montant = '- ${formatAr(t.amount)}';
        couleur = p.depense;
      default:
        titre = note.isNotEmpty ? note : 'Transfert';
        sousTitre = '${t.accountName} → ${t.toAccountName ?? ''}';
        icone = const PastilleSvg('transfer');
        montant = formatAr(t.amount);
        couleur = p.principal;
    }

    return CarteVola(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          icone,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sousTitre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: p.texteDoux),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            montant,
            style: TextStyle(
              fontFamily: AppTheme.fontTitre,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

/// Feuille de filtres : compte et catégorie.
class _FeuilleFiltres extends StatefulWidget {
  const _FeuilleFiltres({required this.compteId, required this.categorieId});

  final int? compteId;
  final int? categorieId;

  @override
  State<_FeuilleFiltres> createState() => _FeuilleFiltresState();
}

class _FeuilleFiltresState extends State<_FeuilleFiltres> {
  List<AccountBalance> _comptes = [];
  List<Category> _categories = [];
  int? _compteId;
  int? _categorieId;

  @override
  void initState() {
    super.initState();
    _compteId = widget.compteId;
    _categorieId = widget.categorieId;
    _charger();
  }

  Future<void> _charger() async {
    final comptes = await Repository.instance.comptes();
    final categories = await Operations.instance.toutesCategories();
    if (!mounted) return;
    setState(() {
      _comptes = comptes;
      _categories = categories;
    });
  }

  _Filtres _resultat() {
    String? nomCompte;
    for (final c in _comptes) {
      if (c.id == _compteId) nomCompte = c.name;
    }
    String? nomCategorie;
    for (final c in _categories) {
      if (c.id == _categorieId) nomCategorie = c.name;
    }
    return _Filtres(
      compteId: _compteId,
      compteNom: nomCompte,
      categorieId: _categorieId,
      categorieNom: nomCategorie,
    );
  }

  Widget _etiquette(Palette p, String texte) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        texte,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: p.texteDoux,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Filtres',
              style: TextStyle(
                fontFamily: AppTheme.fontTitre,
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: p.texte,
              ),
            ),
            _etiquette(p, 'Compte'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PuceVola(
                  libelle: 'Tous',
                  actif: _compteId == null,
                  onTap: () => setState(() => _compteId = null),
                ),
                for (final c in _comptes)
                  PuceVola(
                    libelle: c.name,
                    actif: _compteId == c.id,
                    onTap: () => setState(() => _compteId = c.id),
                  ),
              ],
            ),
            _etiquette(p, 'Catégorie'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PuceVola(
                  libelle: 'Toutes',
                  actif: _categorieId == null,
                  onTap: () => setState(() => _categorieId = null),
                ),
                for (final c in _categories)
                  PuceVola(
                    libelle: c.name,
                    actif: _categorieId == c.id,
                    onTap: () => setState(() => _categorieId = c.id),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context).pop(const _Filtres()),
                    child: const Text('Réinitialiser'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_resultat()),
                    child: const Text('Appliquer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}