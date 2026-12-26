import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../core/shared_domain/ImageData.dart';
import 'SocialPresentation.dart';

/// Mostra il dialog per creare o modificare un [Post] di [social].
///
/// Restituisce il [Post] confermato, oppure `null` se l'utente annulla.
Future<Post?> showPostFormDialog(
  BuildContext context, {
  required Social social,
  Post? initial,
}) {
  return showDialog<Post>(
    context: context,
    builder: (BuildContext dialogContext) =>
        PostFormDialog(social: social, initial: initial),
  );
}

/// Dialog di creazione/modifica di un [Post].
class PostFormDialog extends StatefulWidget {
  const PostFormDialog({super.key, required this.social, this.initial});

  /// Social a cui appartiene il post.
  final Social social;

  /// Post da modificare; se `null` il dialog ne crea uno nuovo.
  final Post? initial;

  @override
  State<PostFormDialog> createState() => _PostFormDialogState();
}

class _PostFormDialogState extends State<PostFormDialog> {
  static const int _maxImageSizeInBytes = 8 * 1024 * 1024;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();
  late final TextEditingController _captionController;
  late final TextEditingController _imageUrlController;

  Uint8List? _imageBytes;
  String? _imageFileName;
  bool _isPickingImage = false;
  String? _error;

  SocialPlatform get _platform => widget.social.platform!;

  @override
  void initState() {
    super.initState();
    final Post? initial = widget.initial;
    _captionController = TextEditingController(text: initial?.caption ?? '');
    _imageUrlController = TextEditingController(text: initial?.imageUrl ?? '');
    _imageBytes = initial?.imageBytes;
  }

  @override
  void dispose() {
    _captionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) {
      return;
    }
    setState(() {
      _isPickingImage = true;
      _error = null;
    });
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (picked == null) {
        return;
      }
      final Uint8List bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > _maxImageSizeInBytes) {
        if (mounted) {
          setState(() {
            _error = 'L\'immagine non può superare 8 MB.';
          });
        }
        return;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _imageBytes = bytes;
        _imageFileName = picked.name;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Impossibile caricare l\'immagine. Riprova.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  Future<void> _submit() async {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final Uint8List? bytes = _imageBytes;
    if (bytes == null || bytes.isEmpty) {
      setState(() {
        _error = 'Seleziona un\'immagine per il post.';
      });
      return;
    }
    final Social shell = Social(widget.social.name, widget.social.credentials);
    final Post? initial = widget.initial;
    final String caption = _captionController.text.trim();
    final String imageUrl = _imageUrlController.text.trim();
    final bool sameContent =
        initial != null &&
        initial.caption == caption &&
        initial.imageUrl == (imageUrl.isEmpty ? null : imageUrl) &&
        _sameBytes(initial.imageBytes, bytes);
    try {
      final ImageData image = initial != null && sameContent
          ? initial.image
          : ImageData.fromBytes(bytes);
      final Post post = Post(
        social: shell,
        caption: caption,
        image: image,
        imageUrl: imageUrl,
        hide: widget.initial?.hide ?? false,
        cyberRiskAnalysis: initial != null && sameContent
            ? initial.cyberRiskAnalysis
            : null,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop<Post>(post);
    } on FormatException catch (error) {
      if (!mounted) {
        return;
      }
      final String message = error.message.toString().trim();
      setState(() {
        _error = message.isEmpty ? 'Dati del post non validi.' : message;
      });
    } on ArgumentError catch (error) {
      if (!mounted) {
        return;
      }
      final String message = error.message?.toString().trim() ?? '';
      setState(() {
        _error = message.isEmpty ? 'Dati del post non validi.' : message;
      });
    } on UnsupportedError catch (error) {
      if (!mounted) {
        return;
      }
      final String message = error.message?.toString().trim() ?? '';
      setState(() {
        _error = message.isEmpty ? 'Piattaforma non supportata.' : message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Impossibile salvare l\'immagine del post.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isEditing = widget.initial != null;
    final SocialPlatform platform = _platform;
    final String? identifier = socialAccountIdentifier(widget.social);

    return AlertDialog(
      title: Text(isEditing ? 'Modifica post' : 'Nuovo post'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.public,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        identifier == null
                            ? platform.label
                            : '${platform.label} · $identifier',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildImagePicker(theme),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _captionController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: platform.maxCaptionLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Caption',
                    hintText: 'Scrivi il testo del post...',
                    alignLabelWithHint: true,
                    helperText:
                        'Massimo ${platform.maxCaptionLength} caratteri '
                        'per ${platform.label}',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'URL immagine',
                    hintText: 'https://...',
                    helperText: platform.requiresPublicImageUrl
                        ? 'Richiesto da ${platform.label} per pubblicare.'
                        : 'Facoltativo: URL pubblico dell\'immagine.',
                    helperMaxLines: 2,
                  ),
                  validator: (String? value) {
                    final String url = value?.trim() ?? '';
                    if (url.isEmpty) {
                      return null;
                    }
                    final Uri? uri = Uri.tryParse(url);
                    if (uri == null ||
                        !(uri.scheme == 'http' || uri.scheme == 'https') ||
                        uri.host.isEmpty) {
                      return 'Inserisci un URL valido (http/https).';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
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
          onPressed: _isPickingImage ? null : _submit,
          child: Text(isEditing ? 'Salva' : 'Aggiungi'),
        ),
      ],
    );
  }

  Widget _buildImagePicker(ThemeData theme) {
    final Uint8List? bytes = _imageBytes;
    if (bytes == null || bytes.isEmpty) {
      return OutlinedButton.icon(
        onPressed: _isPickingImage ? null : _pickImage,
        icon: _isPickingImage
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_photo_alternate_outlined),
        label: Text(_isPickingImage ? 'Caricamento...' : 'Seleziona immagine'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 120),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            height: 160,
            fit: BoxFit.cover,
            cacheHeight: (160 * MediaQuery.devicePixelRatioOf(context)).round(),
            gaplessPlayback: true,
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stackTrace) {
                  return SizedBox(
                    height: 120,
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 40,
                      color: theme.colorScheme.error,
                    ),
                  );
                },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _imageFileName ?? 'Immagine selezionata',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _isPickingImage ? null : _pickImage,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Cambia'),
            ),
          ],
        ),
      ],
    );
  }

  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int index = 0; index < a.length; index++) {
      if (a[index] != b[index]) {
        return false;
      }
    }
    return true;
  }
}
