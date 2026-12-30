/// Formato del contenuto creato dal chatbot.
enum CreativeFormat {
  image('image', 'Immagine'),
  video('video', 'Video');

  const CreativeFormat(this.wireName, this.label);

  final String wireName;
  final String label;

  static CreativeFormat tryParse(Object? value) {
    if (value == null) {
      return CreativeFormat.image;
    }
    final String normalized = value.toString().trim().toLowerCase();
    for (final CreativeFormat format in values) {
      if (format.wireName == normalized ||
          format.label.toLowerCase() == normalized) {
        return format;
      }
    }
    return CreativeFormat.image;
  }
}
