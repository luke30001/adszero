import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';

/// Etichetta leggibile della piattaforma di [social].
String socialPlatformLabel(Social social) {
  return social.platform?.label ?? social.name;
}

/// Identificativo pubblico del profilo social, se disponibile.
///
/// Non espone token o segreti.
String? socialAccountIdentifier(Social social) {
  return social.accountIdentifier;
}

/// Etichetta leggibile per una voce di selezione account/pagina.
String accountPageLabel(AccountPage page) {
  final List<String> parts = <String>[page.pageName];
  final String? username = page.accountUsername;
  if (username != null && username.isNotEmpty) {
    parts.add('@$username');
  } else {
    final String? name = page.accountName;
    if (name != null && name.isNotEmpty && name != page.pageName) {
      parts.add(name);
    }
  }
  final String identifier = page.accountId ?? page.pageId;
  if (identifier.isNotEmpty) {
    parts.add('($identifier)');
  }
  return parts.join(' · ');
}
