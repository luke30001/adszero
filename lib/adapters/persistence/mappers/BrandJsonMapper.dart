import 'dart:convert';

import '../../../core/Fondazione/BrandProfile/Brand.dart';
import '../../../core/Fondazione/BrandProfile/Logo.dart';
import '../../../core/Fondazione/SocialAccount/Social.dart';
import '../../../core/shared_domain/ImageData.dart';
import 'SocialJsonMapper.dart';

/// Mappa i brand tra dominio e JSON, incluso il formato legacy base64.
class BrandJsonMapper {
  const BrandJsonMapper._();

  static Brand fromWritable(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Brand JSON non valido.');
    }
    final Map<String, dynamic> json = Map<String, dynamic>.from(decoded);
    final Object? name = json['name'];
    final Object? description = json['Desc'];
    final Object? logoHashRaw = json['LogoHash'] ?? json['logoHash'];
    final Object? logoB64 = json['LogoB64'];
    final Object? socialRaw = json['Social'] ?? json['social'];
    final Object? colorsRaw = json['colors'] ?? json['Colors'];
    if (name is! String ||
        description is! String ||
        (logoHashRaw != null && logoHashRaw is! String) ||
        (logoB64 != null && logoB64 is! String) ||
        (colorsRaw != null &&
            (colorsRaw is! List ||
                colorsRaw.any((Object? item) => item is! String))) ||
        (socialRaw != null &&
            (socialRaw is! List ||
                socialRaw.any((Object? item) => item is! String)))) {
      throw const FormatException('Campi del brand mancanti o non validi.');
    }

    Logo? logo;
    if (logoHashRaw is String) {
      try {
        logo = Logo.fromImage(ImageData.reference(logoHashRaw));
      } on FormatException {
        throw const FormatException('Logo del brand non valido.');
      }
    } else if (logoB64 is String) {
      try {
        logo = Logo.fromImage(ImageData.fromBase64(logoB64));
      } on FormatException {
        throw const FormatException('Logo del brand non valido.');
      }
    }
    final List<Social> social = <Social>[];
    if (socialRaw is List) {
      for (final Object? item in socialRaw) {
        try {
          social.add(SocialJsonMapper.fromWritable(item as String));
        } on FormatException {
          throw const FormatException('Social del brand non valido.');
        } on UnsupportedError {
          throw const FormatException('Social del brand non valido.');
        }
      }
    }
    return Brand(
      name,
      description,
      logo,
      social,
      colorsRaw is List
          ? List<String>.unmodifiable(colorsRaw.cast<String>())
          : const <String>[],
    );
  }

  static String toWritable(Brand brand) {
    final Logo? logo = brand.logo;
    return jsonEncode(<String, Object?>{
      'name': brand.name,
      'Desc': brand.description,
      'LogoHash': logo?.hash,
      if (brand.colors.isNotEmpty) 'colors': brand.colors,
      'Social': <String>[
        for (final Social social in brand.social)
          SocialJsonMapper.toWritable(social),
      ],
    });
  }
}
