import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../core/ProduzioneInvio/Creation/CreationDraft.dart';
import '../../core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import '../../core/ProduzioneInvio/Creation/CreativeChatDecision.dart';
import '../../core/ProduzioneInvio/Creation/CreativeContent.dart';
import '../../core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import '../../core/ProduzioneInvio/Creation/CreativeFormat.dart';
import '../../core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import '../../core/ProduzioneInvio/Creation/PromptIdeasResult.dart';
import '../../core/shared_domain/ImageData.dart';
import '../../core/shared_domain/LLMMessage.dart';
import '../../ports/inbound/CreationDraftsInputPort.dart';
import '../../ports/inbound/GenerateCreativeImageInputPort.dart';
import '../../ports/inbound/PublishSocialPostInputPort.dart';
import 'LiquidGlass.dart';

/// Chatbot di creazione, revisione bozza, idee prompt e pubblicazione.
///
/// Implementa i processi BPMN «Creazione via chatbot e pubblicazione» e
/// «Suggerimenti per il prompt nel chatbot».
class CreationPage extends StatefulWidget {
  const CreationPage({
    super.key,
    required this.brand,
    required this.chatAgent,
    required this.contentGenerator,
    required this.ideasGenerator,
    required this.generateImage,
    required this.publishPost,
    required this.drafts,
    this.onBrandChanged,
  });

  final Brand brand;
  final CreativeChatAgent chatAgent;
  final CreativeContentGenerator contentGenerator;
  final PromptIdeasGenerator ideasGenerator;
  final GenerateCreativeImageInputPort generateImage;
  final PublishSocialPostInputPort publishPost;
  final CreationDraftsInputPort drafts;
  final ValueChanged<Brand>? onBrandChanged;

  @override
  State<CreationPage> createState() => _CreationPageState();
}

class _CreationPageState extends State<CreationPage> {
  final TextEditingController _composerController = TextEditingController();
  final TextEditingController _captionController = TextEditingController();
  final List<_ChatEntry> _entries = <_ChatEntry>[];
  final List<LLMMessage> _conversation = <LLMMessage>[];
  final Set<String> _selectedPlatforms = <String>{};
  final List<CreationDraft> _savedDrafts = <CreationDraft>[];
  bool _sending = false;
  bool _generating = false;
  bool _saving = false;
  bool _publishing = false;
  bool _loadingDrafts = true;
  String? _error;
  CreationDraft? _draft;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  @override
  void dispose() {
    _composerController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _loadDrafts() async {
    try {
      final List<CreationDraft> drafts = await widget.drafts.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _savedDrafts
          ..clear()
          ..addAll(drafts);
        _loadingDrafts = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingDrafts = false;
        _error = 'Impossibile leggere le bozze salvate.';
      });
    }
  }

  bool get _busy => _sending || _generating || _saving || _publishing;

  void _addAssistant(String text) {
    _entries.add(_ChatEntry(false, text));
    _conversation.add(LLMMessage.assistant(text));
  }

  Future<void> _send() async {
    if (_busy) {
      return;
    }
    final String text = _composerController.text.trim();
    if (text.isEmpty) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _composerController.clear();
    setState(() {
      _error = null;
      _entries.add(_ChatEntry(true, text));
      _conversation.add(LLMMessage.user(text));
      _sending = true;
    });
    try {
      final CreativeChatDecision decision = await widget.chatAgent.evaluate(
        widget.brand,
        List<LLMMessage>.of(_conversation),
      );
      if (!mounted) {
        return;
      }
      if (decision.needsClarification && decision.questions.isNotEmpty) {
        final String questions = decision.questions
            .map((String question) => '• $question')
            .join('\n');
        setState(() {
          _addAssistant(questions);
          _sending = false;
        });
        return;
      }
      setState(() {
        _entries.add(
          const _ChatEntry(
            false,
            'Ho capito il brief. Sto generando il contenuto...',
          ),
        );
        _sending = false;
        _generating = true;
      });
      final String brief = decision.briefSummary.trim().isEmpty
          ? text
          : decision.briefSummary.trim();
      final CreativeContent content = await widget.contentGenerator.generate(
        widget.brand,
        brief,
        decision.format,
      );
      if (!mounted) {
        return;
      }
      ImageData? image;
      try {
        image = await widget.generateImage.generate(content.imagePrompt);
      } catch (error) {
        if (mounted) {
          setState(() {
            _error = 'Contenuto pronto, ma immagine non generata: $error';
          });
        }
      }
      if (!mounted) {
        return;
      }
      final String id = DateTime.now().microsecondsSinceEpoch.toString();
      final CreationDraft draft = CreationDraft(
        id: id,
        brandName: widget.brand.name,
        prompt: brief,
        format: decision.format,
        caption: content.caption,
        tags: content.tags,
        image: image,
        scenes: content.scenes,
        platforms: widget.brand.social
            .map((Social social) => social.name)
            .toList(growable: false),
        createdAt: DateTime.now(),
      );
      _captionController.text = draft.caption;
      setState(() {
        _draft = draft;
        _selectedPlatforms
          ..clear()
          ..addAll(draft.platforms);
        _generating = false;
        _addAssistant(
          decision.format == CreativeFormat.video
              ? 'Bozza video pronta: storyboard e copertina generati. Rivedi e pubblica.'
              : 'Bozza immagine pronta. Rivedi caption, tag e canali.',
        );
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _generating = false;
        _error = 'Creazione non riuscita: $error';
      });
    }
  }

  Future<void> _openIdeas() async {
    if (_busy) {
      return;
    }
    setState(() {
      _error = null;
    });
    try {
      final List<Post> posts = <Post>[
        for (final Social social in widget.brand.social) ...social.posts,
      ];
      final PromptIdeasResult result = await widget.ideasGenerator.generate(
        widget.brand,
        posts,
      );
      if (!mounted) {
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (BuildContext sheetContext) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GlassCard(
                radius: 30,
                fillAlpha: 0.88,
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.casino_outlined,
                            color: LiquidColors.secondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Mi sento fortunato',
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Chiudi',
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!result.hasReactionData)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Dati sulle reazioni mancanti. Inserisci manualmente '
                            'il numero di reazioni dei post oppure sincronizza '
                            'i canali per ricevere suggerimenti.',
                            style: Theme.of(sheetContext).textTheme.bodyMedium
                                ?.copyWith(
                                  color: LiquidColors.ink.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        )
                      else if (result.ideas.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Nessuna idea disponibile. Riprova più tardi.',
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: result.ideas.length,
                            separatorBuilder:
                                (
                                  BuildContext context,
                                  int index,
                                ) => const SizedBox(height: 10),
                            itemBuilder: (
                              BuildContext context,
                              int index,
                            ) {
                              final idea = result.ideas[index];
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      idea.prompt,
                                      style: Theme.of(sheetContext)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: LiquidColors.ink,
                                          ),
                                    ),
                                    if (idea.features.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: <Widget>[
                                          for (final String feature
                                              in idea.features)
                                            StatusPill(
                                              label: feature,
                                              color: LiquidColors.primary,
                                              compact: true,
                                            ),
                                        ],
                                      ),
                                    ],
                                    if (idea.inspiredPosts.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Ispirata da: '
                                        '${idea.inspiredPosts.take(2).join(' · ')}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(sheetContext)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontSize: 11.5,
                                              color: LiquidColors.ink
                                                  .withValues(alpha: 0.62),
                                            ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: GlassButton(
                                        label: 'Usa questo prompt',
                                        icon: Icons.north_west_rounded,
                                        height: 36,
                                        fontSize: 12.5,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        foregroundColor: LiquidColors.secondary,
                                        onPressed: () {
                                          _composerController.text = idea.prompt;
                                          Navigator.of(sheetContext).pop();
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Impossibile generare idee: $error';
      });
    }
  }

  CreationDraft? _currentDraft() {
    final CreationDraft? draft = _draft;
    if (draft == null) {
      return null;
    }
    final String caption = _captionController.text.trim();
    return draft.copyWith(
      caption: caption,
      platforms: _selectedPlatforms.toList(growable: false),
    );
  }

  Future<void> _saveDraft() async {
    final CreationDraft? draft = _currentDraft();
    if (draft == null || _busy) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.drafts.save(draft);
      final List<CreationDraft> drafts = await widget.drafts.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _draft = draft;
        _savedDrafts
          ..clear()
          ..addAll(drafts);
        _saving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Bozza salvata.')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = 'Impossibile salvare la bozza: $error';
      });
    }
  }

  Future<void> _publishDraft() async {
    final CreationDraft? draft = _currentDraft();
    if (draft == null || _busy) {
      return;
    }
    final image = draft.image;
    if (image == null || image.bytes.isEmpty) {
      setState(() {
        _error = 'La bozza non ha un\'immagine da pubblicare.';
      });
      return;
    }
    final List<Social> selected = <Social>[
      for (final Social social in widget.brand.social)
        if (_selectedPlatforms.contains(social.name)) social,
    ];
    if (selected.isEmpty) {
      setState(() {
        _error = 'Seleziona almeno un canale social.';
      });
      return;
    }
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      await widget.drafts.save(draft);
      final List<String> outcomes = <String>[];
      bool anySuccess = false;
      for (final Social social in selected) {
        try {
          final bool ok = await widget.publishPost.publish(
            social,
            image.base64,
            draft.fullCaption,
          );
          anySuccess = anySuccess || ok;
          outcomes.add(
            '${social.platform?.label ?? social.name}: '
            '${ok ? 'pubblicato' : 'non pubblicato'}',
          );
        } catch (error) {
          outcomes.add(
            '${social.platform?.label ?? social.name}: errore ($error)',
          );
        }
      }
      final CreationDraft updated = draft.copyWith(
        published: anySuccess ? true : draft.published,
      );
      await widget.drafts.save(updated);
      final List<CreationDraft> drafts = await widget.drafts.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _draft = updated;
        _savedDrafts
          ..clear()
          ..addAll(drafts);
        _publishing = false;
      });
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('Esito pubblicazione'),
          content: Text(outcomes.join('\n')),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Chiudi'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _publishing = false;
        _error = 'Pubblicazione non riuscita: $error';
      });
    }
  }

  void _loadSavedDraft(CreationDraft draft) {
    if (_busy) {
      return;
    }
    _captionController.text = draft.caption;
    setState(() {
      _draft = draft;
      _selectedPlatforms
        ..clear()
        ..addAll(draft.platforms);
      _error = null;
    });
  }

  Future<void> _deleteDraft(CreationDraft draft) async {
    if (_busy) {
      return;
    }
    try {
      await widget.drafts.delete(draft.id);
      final List<CreationDraft> drafts = await widget.drafts.list();
      if (!mounted) {
        return;
      }
      setState(() {
        _savedDrafts
          ..clear()
          ..addAll(drafts);
        if (_draft?.id == draft.id) {
          _draft = null;
          _captionController.clear();
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = 'Impossibile eliminare la bozza: $error');
    }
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
                        title: 'Crea con AI',
                        subtitle: widget.brand.name,
                        actions: <Widget>[
                          GlassPill(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            onTap: _busy ? null : _openIdeas,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.casino_outlined,
                                  size: 15,
                                  color: LiquidColors.secondary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Fortuna',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: LiquidColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _buildBody(theme)),
                    _buildComposer(theme),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      children: <Widget>[
        if (_entries.isEmpty)
          _buildWelcome(theme),
        for (final _ChatEntry entry in _entries) _buildChatBubble(theme, entry),
        if (_sending || _generating)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: <Widget>[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  _sending ? 'L\'assistente sta pensando...' : 'Generazione in corso...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
        if (_error != null)
          GlassPill(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_draft != null) ...<Widget>[
          const SizedBox(height: 12),
          _buildReviewCard(theme, _draft!),
        ],
        if (_savedDrafts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Text(
            'Bozze salvate',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: LiquidColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (_loadingDrafts)
            const Center(child: CircularProgressIndicator())
          else
            for (final CreationDraft draft in _savedDrafts)
              _buildDraftRow(theme, draft),
        ],
      ],
    );
  }

  Widget _buildWelcome(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        radius: 28,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LiquidColors.accentGradient,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ciao! Descrivimi il post che vuoi creare. Posso generare '
                'un\'immagine o lo storyboard di un video, poi rivedi caption, '
                'tag e canali prima di pubblicare.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  height: 1.4,
                  color: LiquidColors.ink.withValues(alpha: 0.78),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(ThemeData theme, _ChatEntry entry) {
    final bool user = entry.isUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: user ? LiquidColors.accentGradient : null,
          color: user ? null : Colors.white.withValues(alpha: 0.62),
          border: user
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.8)),
        ),
        child: Text(
          entry.text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13.5,
            height: 1.38,
            color: user ? Colors.white : LiquidColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildReviewCard(ThemeData theme, CreationDraft draft) {
    final image = draft.image;
    return GlassCard(
      radius: 28,
      fillAlpha: 0.68,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Revisione bozza',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LiquidColors.ink,
                ),
              ),
              const Spacer(),
              StatusPill(
                label: draft.format.label,
                color: LiquidColors.secondary,
                compact: true,
              ),
              const SizedBox(width: 6),
              StatusPill(
                label: draft.published ? 'Pubblicata' : 'Bozza',
                color: draft.published
                    ? LiquidColors.mint
                    : LiquidColors.amber,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (image != null && image.bytes.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: draft.format == CreativeFormat.video ? 9 / 12 : 4 / 3,
                child: Image.memory(
                  image.bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder:
                      (
                        BuildContext context,
                        Object error,
                        StackTrace? stackTrace,
                      ) => const ColoredBox(
                        color: Color(0x140E1220),
                        child: Icon(Icons.image_outlined, size: 42),
                      ),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: <Widget>[
                  const Icon(
                    Icons.image_not_supported_outlined,
                    color: LiquidColors.inkMuted,
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Immagine non disponibile',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          if (draft.scenes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Storyboard (${draft.scenes.length} scene)',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: LiquidColors.ink.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 4),
            for (int i = 0; i < draft.scenes.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${i + 1}. ${draft.scenes[i]}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    color: LiquidColors.ink.withValues(alpha: 0.78),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          Text(
            'Caption',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: LiquidColors.ink.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _captionController,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'Scrivi la caption del post...',
            ),
          ),
          if (draft.tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final String tag in draft.tags)
                  StatusPill(
                    label: '#${tag.replaceAll(RegExp(r'^#+'), '')}',
                    color: LiquidColors.primary,
                    compact: true,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Canali',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: LiquidColors.ink.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          if (widget.brand.social.isEmpty)
            Text(
              'Nessun canale collegato: salva la bozza e pubblicala dopo aver collegato un social.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: LiquidColors.ink.withValues(alpha: 0.62),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final Social social in widget.brand.social)
                  _ChannelChip(
                    label: social.platform?.label ?? social.name,
                    selected: _selectedPlatforms.contains(social.name),
                    onTap: () {
                      setState(() {
                        if (!_selectedPlatforms.add(social.name)) {
                          _selectedPlatforms.remove(social.name);
                        }
                      });
                    },
                  ),
              ],
            ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: GlassButton(
                  label: _saving ? 'Salvataggio...' : 'Salva bozza',
                  icon: Icons.bookmark_add_outlined,
                  height: 44,
                  fontSize: 13.5,
                  onPressed: _busy ? null : _saveDraft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GradientPillButton(
                  label: _publishing ? 'Pubblicazione...' : 'Pubblica',
                  icon: Icons.send_rounded,
                  height: 44,
                  fontSize: 13.5,
                  onPressed: _busy ? null : _publishDraft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDraftRow(ThemeData theme, CreationDraft draft) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        radius: 22,
        fillAlpha: 0.54,
        padding: const EdgeInsets.all(12),
        onTap: () => _loadSavedDraft(draft),
        child: Row(
          children: <Widget>[
            const Icon(Icons.drafts_outlined, color: LiquidColors.secondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    draft.caption.isEmpty ? 'Senza caption' : draft.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: LiquidColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${draft.format.label} · '
                    '${draft.published ? 'Pubblicata' : 'Bozza'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: LiquidColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Elimina bozza',
              onPressed: _busy ? null : () => _deleteDraft(draft),
              icon: const Icon(
                Icons.delete_outline,
                size: 19,
                color: LiquidColors.coral,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: GlassPill(
        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
        fillAlpha: 0.78,
        child: Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _composerController,
                enabled: !_busy,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'Scrivi un messaggio...',
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Mi sento fortunato',
              onPressed: _busy ? null : _openIdeas,
              icon: const Icon(
                Icons.casino_outlined,
                size: 20,
                color: LiquidColors.secondary,
              ),
            ),
            GradientPillButton(
              label: 'Invia',
              icon: Icons.arrow_upward_rounded,
              height: 40,
              fontSize: 12.5,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: _busy ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatEntry {
  const _ChatEntry(this.isUser, this.text);

  final bool isUser;
  final String text;
}

class _ChannelChip extends StatelessWidget {
  const _ChannelChip({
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (selected) ...<Widget>[
              const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: selected ? Colors.white : LiquidColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
