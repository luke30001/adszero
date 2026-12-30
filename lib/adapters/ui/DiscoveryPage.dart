import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import 'LiquidGlass.dart';

/// Ricerca nuovi utenti (processo BPMN «Ricerca nuovi utenti»).
///
/// Mostra selezione account e obiettivo, fasi della ricerca e l'esito.
/// Se le fonti autorizzate non espongono follower o candidati sufficienti
/// termina sul ramo «Dati o candidati insufficienti».
class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({super.key, required this.brand});

  final Brand brand;

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  static const List<String> _goals = <String>[
    'Lookalike',
    'Collaborazioni',
    'Community',
    'Lead',
  ];
  final Set<String> _selectedAccounts = <String>{};
  String _goal = _goals.first;
  bool _running = false;
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    if (widget.brand.social.isNotEmpty) {
      _selectedAccounts.add(widget.brand.social.first.name);
    }
  }

  Future<void> _start() async {
    if (_running || _selectedAccounts.isEmpty) {
      return;
    }
    setState(() {
      _running = true;
      _searched = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) {
      return;
    }
    setState(() {
      _running = false;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: LiquidHeader(
                        leading: const GlassBackButton(),
                        title: 'Scopri nuovi utenti',
                        subtitle: widget.brand.name,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                        children: <Widget>[
                          GlassCard(
                            radius: 28,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Text(
                                  'Nuova ricerca',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: LiquidColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Account da analizzare',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: LiquidColors.ink.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (widget.brand.social.isEmpty)
                                  Text(
                                    'Nessun account collegato. Collega un social al brand per iniziare.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: LiquidColors.ink.withValues(
                                        alpha: 0.62,
                                      ),
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: <Widget>[
                                      for (final Social social
                                          in widget.brand.social)
                                        _ChoiceChip(
                                          label:
                                              social.platform?.label ??
                                              social.name,
                                          selected: _selectedAccounts.contains(
                                            social.name,
                                          ),
                                          onTap: () {
                                            setState(() {
                                              if (!_selectedAccounts.add(
                                                social.name,
                                              )) {
                                                _selectedAccounts.remove(
                                                  social.name,
                                                );
                                              }
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 14),
                                Text(
                                  'Obiettivo',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: LiquidColors.ink.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: <Widget>[
                                    for (final String goal in _goals)
                                      _ChoiceChip(
                                        label: goal,
                                        selected: _goal == goal,
                                        onTap: () => setState(() => _goal = goal),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                GradientPillButton(
                                  onPressed:
                                      _running || _selectedAccounts.isEmpty
                                      ? null
                                      : _start,
                                  icon: _running
                                      ? null
                                      : Icons.search_rounded,
                                  label: _running
                                      ? 'Ricerca in corso...'
                                      : 'Avvia ricerca',
                                  height: 44,
                                  fontSize: 14,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Usiamo solo follower e fonti autorizzate degli account selezionati.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: LiquidColors.ink.withValues(
                                      alpha: 0.56,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          GlassCard(
                            radius: 24,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Fasi della ricerca',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: LiquidColors.ink.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: <Widget>[
                                    for (final (int, String) phase
                                        in <(int, String)>[
                                          (1, 'Lettura follower'),
                                          (2, 'Estrazione pattern'),
                                          (3, 'Ricerca candidati'),
                                          (4, 'Filtra e ordina'),
                                          (5, 'Revisione'),
                                        ])
                                      StatusPill(
                                        label: '${phase.$1}. ${phase.$2}',
                                        color: _searched
                                            ? LiquidColors.mint
                                            : LiquidColors.primary,
                                        compact: true,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (_searched) ...<Widget>[
                            const SizedBox(height: 12),
                            GlassCard(
                              radius: 28,
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        color: LiquidColors.amber,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Dati o candidati insufficienti',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: LiquidColors.ink,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Gli account selezionati non espongono '
                                    'follower o elenchi di candidati '
                                    'utilizzabili tramite le API autorizzate. '
                                    'Collega una fonte autorizzata o inserisci '
                                    'manualmente i dati dei follower per '
                                    'proseguire con estrazione pattern, '
                                    'ricerca e ordinamento.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: LiquidColors.ink.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected ? LiquidColors.accentGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.55),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: selected ? Colors.white : LiquidColors.ink,
          ),
        ),
      ),
    );
  }
}
