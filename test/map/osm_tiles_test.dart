import 'dart:io';

import 'package:Airtree/map/osm_tiles.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads the `version:` field of the package manifest and returns its
/// `major.minor.patch` component.
///
/// The manifest is read from the package root, which is the working directory
/// of the test runner. Returns the version without the build metadata suffix
/// (for example `1.0.8` for a manifest line `version: 1.0.8+14`).
String readPubspecVersion() {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
      .firstMatch(pubspec);
  if (match == null) {
    throw StateError('pubspec.yaml carries no parseable version field');
  }
  return match.group(1)!;
}

/// The OpenStreetMap User-Agent must identify the application with its
/// application identifier, carry the application version and a contact URL,
/// and must not carry any identifier that is on the OpenStreetMap block
/// denylist.
void main() {
  /// The User-Agent identifies the application, its version and its contact
  /// URL, and no longer names the legacy identifier.
  group('osmUserAgent', () {
    test('identifies the application and its contact URL', () {
      expect(osmUserAgent, startsWith('Airtree/'));
      expect(osmUserAgent, contains('it.gov.crea.airtree'));
      expect(osmUserAgent, contains('https://github.com/aalivernini/airtree_app'));
      expect(osmUserAgent, isNot(contains('it.alivernini.airtree')));
    });

    test('carries the application version of the package manifest', () {
      final version = readPubspecVersion();
      expect(osmUserAgent, startsWith('Airtree/$version'));
    });

    test('carries no blocked identifier', () {
      expect(osmUserAgent, isNot(contains('flutter_map')));
      expect(osmUserAgent, isNot(contains('dev.fleaflet')));
      expect(osmUserAgent, isNot(contains('com.example')));
      expect(osmUserAgent, isNot(contains('Mozilla')));
      expect(osmUserAgent, isNot(contains('Dart/')));
    });
  });

  /// The tile template points at the OpenStreetMap standard tiles over https.
  group('osmTileTemplate', () {
    test('points at the OpenStreetMap standard tiles over https', () {
      expect(osmTileTemplate, startsWith('https://tile.openstreetmap.org/'));
      expect(osmTileTemplate, contains('{z}/{x}/{y}'));
      expect(osmTileTemplate, isNot(startsWith('http://')));
    });
  });

  /// The native zoom limit equals the last zoom level the service serves.
  test('the OpenStreetMap native zoom limit is the last served zoom', () {
    expect(kOsmMaxNativeZoom, 19);
  });
}
