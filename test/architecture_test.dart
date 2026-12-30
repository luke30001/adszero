import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const Set<String> _pureDartLibraries = <String>{
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:math',
  'dart:typed_data',
};

final String _root = Directory.current.absolute.path;
final String _sep = Platform.pathSeparator;
final RegExp _importPattern = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

List<File> _dartFiles(String relativeDirectory) {
  final Directory directory = Directory('$_root$_sep$relativeDirectory');
  if (!directory.existsSync()) {
    return <File>[];
  }
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((File file) => file.path.endsWith('.dart'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));
}

String _relative(File file) {
  final String absolute = file.absolute.path;
  if (absolute.startsWith('$_root$_sep')) {
    return absolute.substring(_root.length + 1).replaceAll(_sep, '/');
  }
  return absolute.replaceAll(_sep, '/');
}

List<String> _importsOf(File file) {
  final String content = file.readAsStringSync();
  return _importPattern
      .allMatches(content)
      .map((RegExpMatch match) => match.group(1)!)
      .toList();
}

String _resolveImport(File file, String uri) {
  if (uri.startsWith('dart:')) {
    return uri;
  }
  if (uri.startsWith('package:adszero/')) {
    return 'lib/${uri.substring('package:adszero/'.length)}';
  }
  if (uri.startsWith('package:')) {
    return uri;
  }
  final String resolved = file.absolute.uri.resolve(uri).toFilePath();
  if (resolved.startsWith('$_root$_sep')) {
    return resolved.substring(_root.length + 1).replaceAll(_sep, '/');
  }
  return resolved.replaceAll(_sep, '/');
}

void main() {
  group('Architettura esagonale', () {
    test('R1/R2 — Core e Ports dipendono solo da tipi interni e Dart puro', () {
      final List<File> files = <File>[
        ..._dartFiles('lib/core'),
        ..._dartFiles('lib/ports'),
      ];
      expect(files, isNotEmpty);
      final List<String> violations = <String>[];
      for (final File file in files) {
        final String path = _relative(file);
        final bool isCore = path.startsWith('lib/core/');
        final bool isPorts = path.startsWith('lib/ports/');
        for (final String uri in _importsOf(file)) {
          if (uri.startsWith('dart:')) {
            if (!_pureDartLibraries.contains(uri)) {
              violations.add('$path: import vietato $uri');
            }
            continue;
          }
          if (uri.startsWith('package:')) {
            violations.add('$path: package esterno vietato $uri');
            continue;
          }
          final String resolved = _resolveImport(file, uri);
          final bool allowed =
              (isCore &&
                  (resolved.startsWith('lib/core/') ||
                      resolved.startsWith('lib/ports/'))) ||
              (isPorts &&
                  (resolved.startsWith('lib/core/') ||
                      resolved.startsWith('lib/ports/')));
          if (!allowed) {
            violations.add('$path: dipendenza inversa verso $resolved');
          }
          if (resolved.contains('/adapters/')) {
            violations.add('$path: import di adapter $resolved');
          }
          if (isPorts && resolved.endsWith('UseCase.dart')) {
            violations.add(
              '$path: porta che importa logica applicativa $resolved',
            );
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R3 — Ogni *Adapter implementa una porta dichiarata', () {
      final Set<String> portNames = <String>{};
      final RegExp interfacePattern = RegExp(
        r'abstract\s+interface\s+class\s+(\w+)',
      );
      for (final File file in _dartFiles('lib/ports')) {
        for (final RegExpMatch match in interfacePattern.allMatches(
          file.readAsStringSync(),
        )) {
          portNames.add(match.group(1)!);
        }
      }
      final List<String> violations = <String>[];
      final List<File> adapterFiles = _dartFiles('lib/adapters')
          .where((File file) => file.path.endsWith('Adapter.dart'))
          .toList();
      expect(adapterFiles, isNotEmpty);
      for (final File file in adapterFiles) {
        final String path = _relative(file);
        final String content = file.readAsStringSync();
        final RegExp classPattern = RegExp(
          r'class\s+(\w+Adapter)\b[^{]*implements\s+([^{]+)\{',
          multiLine: true,
        );
        final RegExpMatch? match = classPattern.firstMatch(content);
        if (match == null) {
          violations.add(
            '$path: classe *Adapter senza implements di una porta',
          );
          continue;
        }
        final List<String> implemented = match
            .group(2)!
            .split(',')
            .map((String value) => value.trim().split(RegExp(r'\s+')).first)
            .where((String value) => value.isNotEmpty)
            .toList();
        for (final String name in implemented) {
          if (!portNames.contains(name)) {
            violations.add('$path: implementa $name che non è una porta');
          }
        }
        if (!implemented.any(portNames.contains)) {
          violations.add('$path: non implementa alcuna porta');
        }
        final bool importsPort = _importsOf(file).any((String uri) {
          final String resolved = _resolveImport(file, uri);
          return resolved.startsWith('lib/ports/');
        });
        if (!importsPort) {
          violations.add('$path: adapter senza import di una porta');
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R4 — Ogni UseCase implementa la propria InputPort dedicata', () {
      final List<String> violations = <String>[];
      final List<File> useCaseFiles = _dartFiles('lib/core')
          .where((File file) => file.path.endsWith('UseCase.dart'))
          .toList();
      expect(useCaseFiles, isNotEmpty);
      for (final File file in useCaseFiles) {
        final String basename = file.uri.pathSegments.last;
        final String base = basename.substring(
          0,
          basename.length - 'UseCase.dart'.length,
        );
        final File portFile = File(
          '$_root${_sep}lib${_sep}ports${_sep}inbound$_sep${base}InputPort.dart',
        );
        final RegExpMatch? match = RegExp(
          'class\\s+${base}UseCase\\s+implements\\s+${base}InputPort\\b',
        ).firstMatch(file.readAsStringSync());
        if (match == null) {
          violations.add('${_relative(file)}: non implementa ${base}InputPort');
        }
        if (!portFile.existsSync()) {
          violations.add('${_relative(file)}: manca ${base}InputPort.dart');
        } else {
          final String portContent = portFile.readAsStringSync();
          if (!portContent.contains(
            'abstract interface class ${base}InputPort',
          )) {
            violations.add('${_relative(portFile)}: manca ${base}InputPort');
          }
        }
      }
      final List<File> inboundPorts = _dartFiles('lib/ports/inbound');
      for (final File file in inboundPorts) {
        final String basename = file.uri.pathSegments.last;
        if (!basename.endsWith('InputPort.dart')) {
          violations.add('${_relative(file)}: nome non *InputPort.dart');
        }
        final String content = file.readAsStringSync();
        if (!content.contains('abstract interface class ')) {
          violations.add('${_relative(file)}: non dichiara una interfaccia');
        }
        if (content.contains('=>')) {
          violations.add('${_relative(file)}: contiene logica (=>)');
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R5/R6 — Le porte sono contratti senza dettagli infrastrutturali', () {
      final List<String> violations = <String>[];
      final List<File> portFiles = _dartFiles('lib/ports');
      expect(portFiles, isNotEmpty);
      for (final File file in portFiles) {
        final String path = _relative(file);
        final String content = file.readAsStringSync();
        if (!content.contains('abstract interface class ')) {
          violations.add('$path: non dichiara una interfaccia astratta');
        }
        if (content.contains('Map<')) {
          violations.add('$path: usa Map come contratto di dominio');
        }
        final String withoutInterfaces = content.replaceAll(
          'abstract interface class',
          '',
        );
        if (RegExp(r'\bclass\s+\w+\s*\{').hasMatch(withoutInterfaces)) {
          violations.add('$path: contiene una classe concreta');
        }
        for (final String uri in _importsOf(file)) {
          final String resolved = _resolveImport(file, uri);
          if (resolved.contains('/adapters/')) {
            violations.add('$path: importa un adapter $resolved');
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R7 — La UI dipende solo da porte in ingresso e dominio', () {
      final List<String> violations = <String>[];
      final List<File> uiFiles = _dartFiles('lib/adapters/ui');
      expect(uiFiles, isNotEmpty);
      for (final File file in uiFiles) {
        final String path = _relative(file);
        final String content = file.readAsStringSync();
        for (final String uri in _importsOf(file)) {
          if (uri.startsWith('dart:')) {
            continue;
          }
          if (uri.startsWith('package:')) {
            if (uri.startsWith('package:adszero/')) {
              final String resolved = _resolveImport(file, uri);
              if (resolved.startsWith('lib/adapters/') &&
                  !resolved.startsWith('lib/adapters/ui/')) {
                violations.add('$path: importa adapter concreto $resolved');
              }
              if (resolved.startsWith('lib/ports/') &&
                  !resolved.startsWith('lib/ports/inbound/')) {
                violations.add('$path: importa porta in uscita $resolved');
              }
              if (resolved.endsWith('UseCase.dart')) {
                violations.add('$path: importa use case concreto $resolved');
              }
            } else if (!uri.startsWith('package:material_ui/') &&
                !uri.startsWith('package:image_picker/') &&
                !uri.startsWith('package:flutter/')) {
              violations.add('$path: package UI non previsto $uri');
            }
            continue;
          }
          final String resolved = _resolveImport(file, uri);
          if (resolved.startsWith('lib/adapters/') &&
              !resolved.startsWith('lib/adapters/ui/')) {
            violations.add('$path: importa adapter concreto $resolved');
          }
          if (resolved.startsWith('lib/ports/') &&
              !resolved.startsWith('lib/ports/inbound/')) {
            violations.add('$path: importa porta in uscita $resolved');
          }
          if (resolved.endsWith('UseCase.dart')) {
            violations.add('$path: importa use case concreto $resolved');
          }
          if (!resolved.startsWith('lib/core/') &&
              !resolved.startsWith('lib/ports/inbound/') &&
              !resolved.startsWith('lib/adapters/ui/')) {
            violations.add('$path: dipendenza UI non ammessa $resolved');
          }
        }
        final RegExp concreteInstantiation = RegExp(r'\b\w+Adapter\s*\(');
        if (concreteInstantiation.hasMatch(content)) {
          violations.add('$path: istanzia un adapter concreto');
        }
        if (RegExp(r'\b\w+UseCase\s*\(').hasMatch(content)) {
          violations.add('$path: istanzia uno use case');
        }
        if (content.contains('ImageStore(')) {
          violations.add('$path: costruisce ImageStore con adapter');
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test(
      'R8 — Composition root unico e nessun adapter dentro altri adapter',
      () {
        final File mainFile = File('$_root${_sep}lib${_sep}main.dart');
        expect(mainFile.existsSync(), isTrue);
        final String mainContent = mainFile.readAsStringSync();
        expect(mainContent, contains('runApp('));
        final List<String> violations = <String>[];
        for (final File file in _dartFiles('lib/adapters')) {
          final String path = _relative(file);
          if (path.startsWith('lib/adapters/ui/')) {
            continue;
          }
          for (final String uri in _importsOf(file)) {
            final String resolved = _resolveImport(file, uri);
            if (resolved.startsWith('lib/adapters/') &&
                resolved.endsWith('Adapter.dart') &&
                resolved != path) {
              violations.add('$path: crea/importa un altro adapter $resolved');
            }
          }
        }
        expect(violations, isEmpty, reason: violations.join('\n'));
      },
    );

    test('R9 — File e classi principali corrispondono per Core, Ports e Adapter', () {
      final List<String> violations = <String>[];
      final Set<String> utilityFiles = <String>{
        'Sha256',
        'PostDeduplication',
        'OAuth1',
      };
      final List<File> files = <File>[
        ..._dartFiles('lib/core'),
        ..._dartFiles('lib/ports'),
        ..._dartFiles('lib/adapters')
            .where((File file) => !file.path.contains('${_sep}ui$_sep')),
      ];
      for (final File file in files) {
        final String basename = file.uri.pathSegments.last.replaceAll(
          '.dart',
          '',
        );
        if (utilityFiles.contains(basename)) {
          continue;
        }
        final String content = file.readAsStringSync();
        final bool declaresPrimary = RegExp(
          '(class|enum|mixin|typedef|abstract interface class)\\s+$basename\\b',
        ).hasMatch(content);
        if (!declaresPrimary) {
          violations.add('${_relative(file)}: manca il tipo $basename');
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R10 — Nessun segreto hardcoded e nessun fallback silenzioso', () {
      final List<String> violations = <String>[];
      for (final File file in _dartFiles('lib')) {
        final String path = _relative(file);
        final String content = file.readAsStringSync();
        final bool isLocalCred = path == 'lib/cred.dart';
        if (!isLocalCred && RegExp(r'sk-[A-Za-z0-9_-]{8,}').hasMatch(content)) {
          violations.add('$path: possibile segreto hardcoded');
        }
        if (content.contains('opnrtrkey') ||
            content.contains('Portcredential') ||
            content.contains('PortCredential')) {
          violations.add('$path: accesso legacy alle credenziali');
        }
        if (RegExp(r'catch\s*\(_\s*\)\s*\{\s*return\b').hasMatch(content)) {
          violations.add('$path: fallback silenzioso in un catch');
        }
        if (path.startsWith('lib/core/') &&
            RegExp(r'\bCredential\s*\(').hasMatch(content) &&
            !path.endsWith('Credential.dart')) {
          violations.add('$path: costruisce credenziali nel core');
        }
      }
      final File envVault = File(
        '$_root${_sep}lib${_sep}adapters${_sep}persistence$_sep'
        'EnvironmentSecretVaultAdapter.dart',
      );
      expect(envVault.existsSync(), isTrue);
      expect(envVault.readAsStringSync(), contains('SecretVaultPort'));
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('R11 — Test architetturali presenti', () {
      expect(
        File('$_root${_sep}test${_sep}architecture_test.dart').existsSync(),
        isTrue,
      );
    });
  });
}
