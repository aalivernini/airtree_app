/// Regression tests that pin the application identifier on every platform.
///
/// The application publishes under the institutional identifier
/// `it.gov.crea.airtree`; these tests fail when any platform configuration
/// still carries the legacy personal identifier `it.alivernini.airtree` or the
/// Flutter template placeholder `com.example.app3`. They read the platform
/// files as text, so they need no platform toolchain and run on any host.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Returns the package root, which is the working directory of `flutter test`.
///
/// Fails the test run with an explicit message when the expected `pubspec.yaml`
/// manifest is missing from the working directory, so a wrong working directory
/// can never silently pass the identity checks.
Directory _packageRoot() {
  final Directory root = Directory.current;
  final File manifest = File('${root.path}/pubspec.yaml');
  if (!manifest.existsSync()) {
    fail(
      'Expected the package root at ${root.path}, but pubspec.yaml is missing. '
      'Run the tests from the package root so the platform configuration can be '
      'read.',
    );
  }
  return root;
}

/// Reads a package-relative text file and returns its content.
///
/// Fails with an explicit message when the file does not exist, so a moved or
/// renamed configuration file surfaces as a clear identity regression instead
/// of a silent pass.
String _read(Directory root, String relativePath) {
  final File file = File('${root.path}/$relativePath');
  if (!file.existsSync()) {
    fail('Expected platform configuration file $relativePath to exist.');
  }
  return file.readAsStringSync();
}

/// Counts non-overlapping occurrences of [needle] inside [haystack].
///
/// Used where a value must appear an exact number of times, because
/// `String.contains` cannot distinguish one occurrence from several.
int _count(String haystack, String needle) {
  var total = 0;
  var index = haystack.indexOf(needle);
  while (index != -1) {
    total++;
    index = haystack.indexOf(needle, index + needle.length);
  }
  return total;
}

/// Collects every file reachable from the given package-relative roots.
///
/// Each root may be a file or a directory; directories are walked recursively.
/// The identity sweep must cover nested project files, so a recursive walk is
/// required rather than a flat listing.
List<File> _collectFiles(Directory root, List<String> relativePaths) {
  final List<File> files = <File>[];
  for (final String relative in relativePaths) {
    final String full = '${root.path}/$relative';
    final FileSystemEntityType type = FileSystemEntity.typeSync(full);
    if (type == FileSystemEntityType.directory) {
      files.addAll(Directory(full).listSync(recursive: true).whereType<File>());
    } else if (type == FileSystemEntityType.file) {
      files.add(File(full));
    }
  }
  return files;
}

void main() {
  /// Groups the Android Gradle checks: namespace and application identifier.
  group('Android Gradle configuration', () {
    /// The namespace must match the Kotlin package so the generated R class
    /// resolves, and it must be declared exactly once.
    test('declares the institutional namespace exactly once', () {
      final String gradle = _read(_packageRoot(), 'android/app/build.gradle');
      expect(_count(gradle, 'namespace = "it.gov.crea.airtree"'), 1);
      expect(gradle.contains('it.alivernini.airtree'), isFalse);
    });

    /// Both duplicated `defaultConfig` blocks must carry the new application
    /// id: in Groovy the second block wins, so a stale second block would keep
    /// shipping the old identifier while the build still succeeded.
    test('declares the new application id in both defaultConfig blocks', () {
      final String gradle = _read(_packageRoot(), 'android/app/build.gradle');
      expect(_count(gradle, 'applicationId "it.gov.crea.airtree"'), 2);
      expect(gradle.contains('applicationId "it.alivernini.airtree"'), isFalse);
    });
  });

  /// Groups the Android Kotlin source checks: file location and package.
  group('Android Kotlin activity', () {
    /// The activity must live under the directory that mirrors its package and
    /// must declare the new package, or the generated R class will not resolve.
    test('lives at the new path and declares the new package', () {
      final String kotlin = _read(
        _packageRoot(),
        'android/app/src/main/kotlin/it/gov/crea/airtree/MainActivity.kt',
      );
      expect(kotlin.contains('package it.gov.crea.airtree'), isTrue);
      expect(kotlin.contains('it.alivernini.airtree'), isFalse);
    });
  });

  /// Groups the iOS project bundle-identifier checks.
  group('iOS bundle identifiers', () {
    /// The three app configurations carry the bare identifier and the three
    /// test configurations carry the `.RunnerTests` suffix.
    test('app and test targets use the new identifier', () {
      final String pbx =
          _read(_packageRoot(), 'ios/Runner.xcodeproj/project.pbxproj');
      expect(
        _count(pbx, 'PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree;'),
        3,
      );
      expect(
        _count(
          pbx,
          'PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;',
        ),
        3,
      );
      expect(pbx.contains('it.alivernini.airtree'), isFalse);
    });
  });

  /// Groups the macOS application bundle-identifier checks.
  group('macOS application identifier', () {
    /// The shared xcconfig must carry the new identifier and must no longer
    /// carry the Flutter template placeholder.
    test('the app config uses the new identifier and not the placeholder', () {
      final String xcconfig =
          _read(_packageRoot(), 'macos/Runner/Configs/AppInfo.xcconfig');
      expect(
        xcconfig.contains('PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree'),
        isTrue,
      );
      expect(xcconfig.contains('com.example.app3'), isFalse);
    });
  });

  /// Groups the macOS test bundle-identifier checks.
  group('macOS test bundle identifiers', () {
    /// The three test configurations must carry the `.RunnerTests` suffix on the
    /// new identifier.
    test('the three test configurations use the new test identifier', () {
      final String pbx =
          _read(_packageRoot(), 'macos/Runner.xcodeproj/project.pbxproj');
      expect(
        _count(
          pbx,
          'PRODUCT_BUNDLE_IDENTIFIER = it.gov.crea.airtree.RunnerTests;',
        ),
        3,
      );
      expect(pbx.contains('com.example.app3'), isFalse);
    });
  });

  /// Groups the whole-tree sweep that guards against any stray occurrence.
  group('Legacy identifier sweep', () {
    /// No file under the platform configuration directories may still mention
    /// the legacy identifier, including nested files the per-file tests do not
    /// read directly.
    test('no platform configuration carries the legacy identifier', () {
      final Directory root = _packageRoot();
      final List<File> files = _collectFiles(root, <String>[
        'android/app/src',
        'android/app/build.gradle',
        'ios',
        'macos',
      ]);
      final List<String> offenders = <String>[];
      for (final File file in files) {
        final String text =
            utf8.decode(file.readAsBytesSync(), allowMalformed: true);
        if (text.contains('it.alivernini.airtree')) {
          offenders.add(file.path);
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Legacy identifier it.alivernini.airtree remains in: $offenders',
      );
    });
  });
}
