import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/AccountPageSelectionException.dart';
import '../../core/Fondazione/SocialAccount/MetaOAuthException.dart';
import '../../core/Fondazione/SocialAccount/MetaOAuthSession.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/Fondazione/SocialAccount/SocialRefreshException.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import 'SocialPresentation.dart';

/// Mostra il dialog per creare o modificare un [Social].
///
/// Restituisce il [Social] confermato, oppure `null` se l'utente annulla.
Future<Social?> showSocialFormDialog(
  BuildContext context, {
  required ListAccountPagesInputPort accountPageSelection,
  required MetaOAuthInputPort metaOAuth,
  required RefreshSocialPostsInputPort refreshSocialPosts,
  Social? initial,
}) {
  return showDialog<Social>(
    context: context,
    builder: (BuildContext dialogContext) => SocialFormDialog(
      initial: initial,
      accountPageSelection: accountPageSelection,
      metaOAuth: metaOAuth,
      refreshSocialPosts: refreshSocialPosts,
    ),
  );
}

/// Dialog di creazione/modifica di un [Social].
class SocialFormDialog extends StatefulWidget {
  const SocialFormDialog({
    super.key,
    this.initial,
    required this.accountPageSelection,
    required this.metaOAuth,
    required this.refreshSocialPosts,
  });

  /// Social da modificare; se `null` il dialog ne crea uno nuovo.
  final Social? initial;

  /// Porta usata per recuperare account/pagine dal token inserito.
  final ListAccountPagesInputPort accountPageSelection;

  /// Porta usata per il login OAuth con Meta.
  final MetaOAuthInputPort metaOAuth;

  /// Porta usata per sincronizzare i post quando l'account cambia.
  final RefreshSocialPostsInputPort refreshSocialPosts;

  @override
  State<SocialFormDialog> createState() => _SocialFormDialogState();
}

class _SocialFormDialogState extends State<SocialFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  final Set<String> _revealedKeys = <String>{};

  late SocialPlatform _platform;
  String? _error;
  List<AccountPage> _accountPages = const <AccountPage>[];
  String? _selectedAccountKey;
  bool _loadingAccounts = false;
  bool _connectingMeta = false;
  String? _accountsError;
  bool _syncing = false;
  String? _syncError;
  List<Post>? _syncedPosts;
  String? _syncedAccountKey;

  @override
  void initState() {
    super.initState();
    final Social? initial = widget.initial;
    _platform = initial?.platform ?? SocialPlatform.instagram;
    final Set<String> keys = <String>{
      for (final SocialPlatform platform in SocialPlatform.values) ...<String>[
        ...platform.requiredCredentials,
        ...platform.optionalCredentials,
      ],
    };
    for (final String key in keys) {
      final Object? value = initial?.credentials[key];
      _controllers[key] = TextEditingController(
        text: value == null ? '' : value.toString(),
      );
    }
  }

  @override
  void dispose() {
    for (final TextEditingController controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> _keysFor(SocialPlatform platform) {
    return <String>[
      ...platform.requiredCredentials,
      ...platform.optionalCredentials,
    ];
  }

  bool _isSecretKey(String key) {
    final String lower = key.toLowerCase();
    return lower.contains('secret') || lower.contains('token');
  }

  void _toggleVisibility(String key) {
    setState(() {
      if (!_revealedKeys.add(key)) {
        _revealedKeys.remove(key);
      }
    });
  }

  bool get _isMetaPlatform {
    return _platform == SocialPlatform.instagram ||
        _platform == SocialPlatform.facebook;
  }

  /// Avvia il login OAuth Meta e, ottenuto il token, carica account/pagine.
  Future<void> _connectWithMeta() async {
    if (_connectingMeta || _loadingAccounts || _syncing) {
      return;
    }
    setState(() {
      _connectingMeta = true;
      _accountsError = null;
      _syncError = null;
    });
    final MetaOAuthSession session;
    try {
      session = await widget.metaOAuth.authorize();
    } on MetaOAuthException catch (error) {
      _stopMetaConnection(error.message);
      return;
    } catch (_) {
      _stopMetaConnection('Connessione con Meta non riuscita.');
      return;
    }
    if (!mounted) {
      return;
    }
    _controllers['accessToken']?.text = session.accessToken;
    setState(() {
      _connectingMeta = false;
      _accountPages = const <AccountPage>[];
      _selectedAccountKey = null;
      _accountsError = null;
      _syncError = null;
      _syncedPosts = null;
      _syncedAccountKey = null;
    });
    await _loadAccountPages();
  }

  /// Avvia il login Instagram (Unified Login) e compila le credenziali.
  Future<void> _connectWithInstagram() async {
    if (_connectingMeta || _loadingAccounts || _syncing) {
      return;
    }
    setState(() {
      _connectingMeta = true;
      _accountsError = null;
      _syncError = null;
    });
    final MetaOAuthSession session;
    try {
      session = await widget.metaOAuth.authorizeInstagram();
    } on MetaOAuthException catch (error) {
      _stopMetaConnection(error.message);
      return;
    } catch (_) {
      _stopMetaConnection('Connessione con Instagram non riuscita.');
      return;
    }
    if (!mounted) {
      return;
    }
    final List<AccountPage> accounts = session.instagramAccounts;
    _controllers['accessToken']?.text = session.accessToken;
    setState(() {
      _connectingMeta = false;
      _accountPages = accounts;
      _selectedAccountKey = null;
      _accountsError = accounts.isEmpty
          ? 'Nessun account Instagram trovato per questo accesso.'
          : null;
      _syncError = null;
      _syncedPosts = null;
      _syncedAccountKey = null;
    });
    if (accounts.length == 1) {
      _applyAccountPage(accounts.first);
    }
  }

  void _stopMetaConnection(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _connectingMeta = false;
      _accountsError = message;
    });
  }

  Future<void> _loadAccountPages() async {
    if (_loadingAccounts) {
      return;
    }
    final String token = _controllers['accessToken']?.text.trim() ?? '';
    if (token.isEmpty) {
      setState(() {
        _accountPages = const <AccountPage>[];
        _selectedAccountKey = null;
        _accountsError = 'Inserisci prima l\'access token.';
      });
      return;
    }
    setState(() {
      _loadingAccounts = true;
      _accountsError = null;
    });
    try {
      final String version = _controllers['graphApiVersion']?.text.trim() ?? '';
      final List<AccountPage> pages = await widget.accountPageSelection
          .listAccountPages(
            platform: _platform,
            accessToken: token,
            graphApiVersion: version.isEmpty ? null : version,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _accountPages = pages;
        _selectedAccountKey = null;
        _loadingAccounts = false;
        _accountsError = pages.isEmpty
            ? 'Nessun account/pagina trovato per questo token.'
            : null;
      });
      if (pages.length == 1) {
        _applyAccountPage(pages.first);
      }
    } on AccountPageSelectionException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingAccounts = false;
        _accountPages = const <AccountPage>[];
        _selectedAccountKey = null;
        _accountsError = error.message;
      });
    } on UnsupportedError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingAccounts = false;
        _accountPages = const <AccountPage>[];
        _selectedAccountKey = null;
        _accountsError =
            error.message?.toString() ?? 'Piattaforma non supportata.';
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingAccounts = false;
        _accountPages = const <AccountPage>[];
        _selectedAccountKey = null;
        _accountsError = 'Impossibile recuperare account/pagine.';
      });
    }
  }

  void _selectAccountPage(String? key) {
    if (key == null) {
      return;
    }
    for (final AccountPage page in _accountPages) {
      if (page.key == key) {
        _applyAccountPage(page);
        return;
      }
    }
  }

  void _applyAccountPage(AccountPage page) {
    final String? accountId = page.accountId;
    if (page.platform == SocialPlatform.instagram &&
        accountId != null &&
        accountId.isNotEmpty) {
      _controllers['instagramBusinessAccountId']?.text = accountId;
    } else if (page.platform == SocialPlatform.facebook) {
      _controllers['pageId']?.text = page.pageId;
    }
    final String? pageToken = page.accessToken;
    if (pageToken != null && pageToken.trim().isNotEmpty) {
      _controllers['accessToken']?.text = pageToken.trim();
    }
    final String? accountKey = _accountKeyFor(_platform, _currentCredentials());
    final bool alreadySynced =
        accountKey != null && _syncedAccountKey == accountKey;
    if (!alreadySynced) {
      _syncedPosts = null;
      _syncedAccountKey = null;
    }
    setState(() {
      _selectedAccountKey = page.key;
      _accountsError = null;
      _syncError = null;
      _error = null;
    });
    if (accountKey == null ||
        alreadySynced ||
        accountKey == _initialAccountKey) {
      return;
    }
    _syncPostsForCurrentAccount();
  }

  Map<String, dynamic> _currentCredentials() {
    final Map<String, dynamic> credentials = <String, dynamic>{};
    for (final String key in _keysFor(_platform)) {
      final String value = _controllers[key]?.text.trim() ?? '';
      if (value.isNotEmpty) {
        credentials[key] = value;
      }
    }
    return credentials;
  }

  static String? _accountKeyFor(
    SocialPlatform platform,
    Map<String, dynamic> credentials,
  ) {
    return Social.accountIdentifierFor(platform, credentials);
  }

  String? get _initialAccountKey {
    final Social? initial = widget.initial;
    if (initial == null) {
      return null;
    }
    return _accountKeyFor(initial.platform ?? _platform, initial.credentials);
  }

  /// Recupera i post dell'account correntemente selezionato.
  ///
  /// Restituisce `true` se lo sync è andato a buon fine o era già stato
  /// eseguito per questo account.
  Future<bool> _syncPostsForCurrentAccount() async {
    if (_syncing) {
      return false;
    }
    final Map<String, dynamic> credentials = _currentCredentials();
    final String? accountKey = _accountKeyFor(_platform, credentials);
    if (accountKey == null) {
      return false;
    }
    if (_syncedPosts != null && _syncedAccountKey == accountKey) {
      return true;
    }
    if (Social.missingCredentialsFor(_platform.name, credentials).isNotEmpty) {
      return false;
    }
    setState(() {
      _syncing = true;
      _syncError = null;
    });
    try {
      final Social updated = await widget.refreshSocialPosts.refresh(
        Social(_platform.name, credentials),
      );
      if (!mounted) {
        return false;
      }
      final String? currentKey = _accountKeyFor(
        _platform,
        _currentCredentials(),
      );
      if (currentKey != accountKey) {
        setState(() => _syncing = false);
        return false;
      }
      setState(() {
        _syncing = false;
        _syncedPosts = List<Post>.of(updated.posts);
        _syncedAccountKey = accountKey;
        _syncError = null;
      });
      return true;
    } on SocialRefreshException catch (error) {
      _setSyncError(error.message);
      return false;
    } on FormatException catch (error) {
      _setSyncError(error.message);
      return false;
    } on UnsupportedError catch (error) {
      _setSyncError(error.message?.toString() ?? 'Piattaforma non supportata.');
      return false;
    } catch (_) {
      _setSyncError('Impossibile sincronizzare i post.');
      return false;
    }
  }

  void _setSyncError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _syncing = false;
      _syncedPosts = null;
      _syncedAccountKey = null;
      _syncError = message;
    });
  }

  Widget _buildMetaOAuthSection(ThemeData theme) {
    final bool isInstagram = _platform == SocialPlatform.instagram;
    final bool busy = _connectingMeta || _loadingAccounts || _syncing;
    final String? selectorError = _accountsError ?? _syncError;
    final String buttonLabel = _connectingMeta
        ? (isInstagram
              ? 'Connessione con Instagram...'
              : 'Connessione con Meta...')
        : (_loadingAccounts
              ? 'Recupero account/pagine...'
              : (_syncing
                    ? 'Sincronizzazione post...'
                    : (isInstagram
                          ? 'Connetti con Instagram'
                          : 'Connetti con Meta')));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : (isInstagram ? _connectWithInstagram : _connectWithMeta),
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.link_rounded),
          label: Text(buttonLabel),
        ),
        const SizedBox(height: 6),
        Text(
          isInstagram
              ? 'Accedi con Instagram per collegare l\'account professionale e '
                    'compilare automaticamente le credenziali.'
              : 'Accedi con Meta per collegare la Pagina Facebook e compilare '
                    'automaticamente le credenziali.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_accountPages.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey<String>(
              '${_platform.name}|${_accountPages.length}|'
              '${_selectedAccountKey ?? ''}',
            ),
            initialValue: _selectedAccountKey,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: isInstagram ? 'Account Instagram' : 'Pagina Facebook',
            ),
            items: <DropdownMenuItem<String>>[
              for (final AccountPage page in _accountPages)
                DropdownMenuItem<String>(
                  value: page.key,
                  child: Text(
                    accountPageLabel(page),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _loadingAccounts ? null : _selectAccountPage,
          ),
          const SizedBox(height: 6),
          Text(
            'La selezione compila automaticamente ID account/pagina e, se '
            'disponibile, il token della Pagina.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (selectorError != null) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Icon(
                Icons.error_outline,
                size: 18,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectorError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _submit() async {
    if (_syncing) {
      return;
    }
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final Map<String, dynamic> credentials = _currentCredentials();
    final Social? initial = widget.initial;
    final String? accountKey = _accountKeyFor(_platform, credentials);
    final bool accountChanged =
        accountKey != null && accountKey != _initialAccountKey;

    List<Post>? syncedPosts = _syncedPosts;
    if (accountChanged && _syncedAccountKey != accountKey) {
      final bool synced = await _syncPostsForCurrentAccount();
      if (!mounted) {
        return;
      }
      syncedPosts = synced ? _syncedPosts : null;
    }
    final String? syncError = _syncError;
    try {
      final Social shell = Social(_platform.name, credentials);
      final List<Post> basePosts = accountChanged
          ? const <Post>[]
          : (initial?.posts ?? const <Post>[]);
      final List<Post> posts =
          syncedPosts ??
          <Post>[for (final Post post in basePosts) post.withSocial(shell)];
      final Social social = Social(_platform.name, credentials, posts);
      final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
        context,
      );
      Navigator.of(context).pop<Social>(social);
      if (accountChanged && syncError != null) {
        messenger?.showSnackBar(
          SnackBar(content: Text('Post non sincronizzati: $syncError')),
        );
      }
    } on FormatException catch (error) {
      final String message = error.message.toString().trim();
      setState(() {
        _error = message.isEmpty ? 'Credenziali non valide.' : message;
      });
    } on ArgumentError catch (error) {
      final String message = error.message?.toString().trim() ?? '';
      setState(() {
        _error = message.isEmpty ? 'Dati del social non validi.' : message;
      });
    } on UnsupportedError catch (error) {
      final String message = error.message?.toString().trim() ?? '';
      setState(() {
        _error = message.isEmpty ? 'Piattaforma non supportata.' : message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isEditing = widget.initial != null;

    return AlertDialog(
      title: Text(isEditing ? 'Modifica social' : 'Aggiungi social'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DropdownButtonFormField<SocialPlatform>(
                  key: ValueKey<SocialPlatform>(_platform),
                  initialValue: _platform,
                  decoration: const InputDecoration(
                    labelText: 'Piattaforma',
                  ),
                  items: <DropdownMenuItem<SocialPlatform>>[
                    for (final SocialPlatform platform in SocialPlatform.values)
                      DropdownMenuItem<SocialPlatform>(
                        value: platform,
                        child: Text(platform.label),
                      ),
                  ],
                  onChanged: (SocialPlatform? value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _platform = value;
                      _error = null;
                      _accountPages = const <AccountPage>[];
                      _selectedAccountKey = null;
                      _accountsError = null;
                      _syncError = null;
                      _syncedPosts = null;
                      _syncedAccountKey = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_isMetaPlatform) ...<Widget>[
                  _buildMetaOAuthSection(theme),
                  const SizedBox(height: 16),
                ],
                for (final String key in _keysFor(_platform)) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      key: ObjectKey(_controllers[key]),
                      controller: _controllers[key],
                      obscureText:
                          _isSecretKey(key) && !_revealedKeys.contains(key),
                      onChanged: key == 'accessToken'
                          ? (String value) {
                              if (_accountPages.isEmpty &&
                                  _accountsError == null &&
                                  _syncError == null &&
                                  _selectedAccountKey == null) {
                                return;
                              }
                              setState(() {
                                _accountPages = const <AccountPage>[];
                                _selectedAccountKey = null;
                                _accountsError = null;
                                _syncError = null;
                              });
                            }
                          : (key == 'instagramBusinessAccountId' ||
                                key == 'pageId' ||
                                key == 'authorUrn')
                          ? (String value) {
                              setState(() {
                                _selectedAccountKey = null;
                                _syncError = null;
                                _syncedPosts = null;
                                _syncedAccountKey = null;
                              });
                            }
                          : null,
                      decoration: InputDecoration(
                        labelText: key,
                        helperText: _platform.requiredCredentials.contains(key)
                            ? 'Richiesto per pubblicare'
                            : 'Facoltativo',
                        suffixIcon: _isSecretKey(key)
                            ? IconButton(
                                tooltip: _revealedKeys.contains(key)
                                    ? 'Nascondi'
                                    : 'Mostra',
                                onPressed: () => _toggleVisibility(key),
                                icon: Icon(
                                  _revealedKeys.contains(key)
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Row(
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
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: (_syncing || _connectingMeta) ? null : _submit,
          child: Text(isEditing ? 'Salva' : 'Aggiungi'),
        ),
      ],
    );
  }
}
