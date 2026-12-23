import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/domain/models/model_info.dart';

import 'helpers/fixtures.dart';

String _rep(String unit, int count) => List.filled(count, unit).join();

Map<String, dynamic> _validJson({String? sha256}) => {
  'id': 'smollm2-135m-instruct-q4-k-m',
  'name': 'SmolLM2 135M Instruct',
  'family': 'SmolLM2',
  'developer': 'Hugging Face',
  'parameters': 135000000,
  'parameterLabel': '135M',
  'quantization': 'Q4_K_M',
  'category': 'ultraLightweight',
  'repoId': 'bartowski/SmolLM2-135M-Instruct-GGUF',
  'fileName': 'SmolLM2-135M-Instruct-Q4_K_M.gguf',
  'downloadSizeBytes': 105478784,
  'sha256': sha256 ?? _rep('A', 64),
  'contextLength': 8192,
  'architecture': 'llama',
  'kvBytesPerToken': 23040,
  'languages': ['English'],
  'capabilities': ['Chat'],
  'license': 'apache-2.0',
  'licenseName': 'Apache 2.0',
  'licenseUrl': 'https://huggingface.co/bartowski/SmolLM2-135M-Instruct-GGUF',
  'repoUrl': 'https://huggingface.co/bartowski/SmolLM2-135M-Instruct-GGUF',
  'description': 'Tiny instruct model.',
  'verifiedAt': '2026-12-23',
};

void main() {
  group('URL allowlist', () {
    test('accepts only HTTPS URLs on huggingface.co', () {
      expect(
        isAllowedHuggingFaceUrl('https://huggingface.co/repo/resolve/main/a.gguf'),
        isTrue,
      );
      expect(isAllowedHuggingFaceUrl('http://huggingface.co/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('https://evil.example/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('https://huggingface.co.evil.example/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('https://sub.huggingface.co/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('https://huggingface.co:8443/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('https://user@huggingface.co/repo'), isFalse);
      expect(isAllowedHuggingFaceUrl('not a url'), isFalse);
      expect(isAllowedHuggingFaceUrl(''), isFalse);
    });

    test('catalog download URLs need the canonical path prefix', () {
      expect(isAllowedCatalogDownloadUrl('https://huggingface.co/a/b'), isTrue);
      expect(isAllowedCatalogDownloadUrl('https://huggingface.co/a/b?x=1'), isTrue);
      expect(isAllowedCatalogDownloadUrl('https://huggingface.co'), isFalse);
      expect(isAllowedCatalogDownloadUrl('https://huggingface.co/'), isTrue);
      expect(isAllowedCatalogDownloadUrl('http://huggingface.co/a/b'), isFalse);
      expect(isAllowedCatalogDownloadUrl('https://huggingface.co@evil.com/a'), isFalse);
    });

    test('safeRepoUrlFor keeps allowlisted links and falls back otherwise', () {
      expect(
        safeRepoUrlFor('https://huggingface.co/org/repo', 'org/repo'),
        'https://huggingface.co/org/repo',
      );
      expect(
        safeRepoUrlFor('javascript:alert(1)', 'org/repo'),
        'https://huggingface.co/org/repo',
      );
      expect(
        safeRepoUrlFor('http://huggingface.co/org/repo', 'org/repo'),
        'https://huggingface.co/org/repo',
      );
      expect(
        safeRepoUrlFor(null, 'org/repo'),
        'https://huggingface.co/org/repo',
      );
    });
  });

  group('ModelInfo', () {
    test('parses a complete catalog entry and normalizes the checksum', () {
      final model = ModelInfo.fromJson(_validJson());
      expect(model.id, 'smollm2-135m-instruct-q4-k-m');
      expect(model.category, ModelCategory.ultraLightweight);
      expect(model.sha256, _rep('a', 64));
      expect(model.displayName, 'SmolLM2 135M Instruct · Q4_K_M');
      expect(model.licenseSummary, 'Apache 2.0 (apache-2.0)');
      expect(
        model.downloadUrl,
        'https://huggingface.co/bartowski/SmolLM2-135M-Instruct-GGUF/'
        'resolve/main/SmolLM2-135M-Instruct-Q4_K_M.gguf',
      );
      expect(model.isSafeCatalogUrl, isTrue);
    });

    test('percent-encodes download path segments', () {
      final model = testModel(
        repoId: 'org/repo',
        fileName: 'folder/My Model #1.gguf',
      );
      expect(
        model.downloadUrl,
        'https://huggingface.co/org/repo/resolve/main/folder/My%20Model%20%231.gguf',
      );
      expect(model.isSafeCatalogUrl, isTrue);
    });

    test('uses safe defaults for missing optional fields', () {
      final json = _validJson()
        ..remove('developer')
        ..remove('parameters')
        ..remove('parameterLabel')
        ..remove('architecture')
        ..remove('languages')
        ..remove('capabilities')
        ..remove('license')
        ..remove('licenseName')
        ..remove('licenseUrl')
        ..remove('description')
        ..remove('verifiedAt')
        ..['repoUrl'] = 'http://unsafe.example/repo'
        ..['category'] = 'unknown-category';

      final model = ModelInfo.fromJson(json);
      expect(model.developer, 'Unknown');
      expect(model.parameters, 0);
      expect(model.parameterLabel, '');
      expect(model.architecture, 'unknown');
      expect(model.languages, isEmpty);
      expect(model.capabilities, isEmpty);
      expect(model.license, 'unknown');
      expect(model.licenseName, 'Unknown license');
      expect(model.licenseUrl, '');
      expect(model.description, '');
      expect(model.verifiedAt, '');
      expect(model.category, ModelCategory.lightweight);
      expect(model.repoUrl, 'https://huggingface.co/bartowski/SmolLM2-135M-Instruct-GGUF');
    });

    test('round-trips through JSON', () {
      final model = testModel(
        id: 'qwen3-test',
        category: ModelCategory.balanced,
        languages: const ['English', 'Hindi'],
        capabilities: const ['Chat', 'Reasoning'],
      );
      final copy = ModelInfo.fromJson(model.toJson());
      expect(copy.id, model.id);
      expect(copy.category, model.category);
      expect(copy.languages, model.languages);
      expect(copy.capabilities, model.capabilities);
      expect(copy.downloadUrl, model.downloadUrl);
      expect(copy.sha256, model.sha256);
    });

    test('every category has a distinct label and parameter range', () {
      expect(
        ModelCategory.values.map((c) => c.label).toSet(),
        {'Ultra Lightweight', 'Lightweight', 'Balanced', 'Advanced'},
      );
      expect(ModelCategory.fromJson('advanced'), ModelCategory.advanced);
      expect(ModelCategory.fromJson(null), ModelCategory.lightweight);
    });
  });

  group('ModelCatalog', () {
    test('filters entries with invalid checksums and non-object items', () {
      final good = _validJson(sha256: _rep('b', 64));
      final bad = _validJson(sha256: 'too-short')..['id'] = 'bad';
      final catalog = ModelCatalog.fromJson({
        'schemaVersion': 2,
        'generatedAt': 'now',
        'source': 'unit-test',
        'models': [good, bad, 'not-an-object', 42],
      });
      expect(catalog.schemaVersion, 2);
      expect(catalog.generatedAt, 'now');
      expect(catalog.source, 'unit-test');
      expect(catalog.models.map((m) => m.id).toList(), [
        'smollm2-135m-instruct-q4-k-m',
      ]);
    });

    test('handles missing metadata gracefully', () {
      final catalog = ModelCatalog.fromJson(const {});
      expect(catalog.schemaVersion, 1);
      expect(catalog.generatedAt, '');
      expect(catalog.source, '');
      expect(catalog.models, isEmpty);
    });
  });

  group('bundled catalog asset', () {
    late ModelCatalog catalog;

    setUpAll(() {
      final raw = File('assets/catalog/models_catalog.json').readAsStringSync();
      catalog = ModelCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    });

    test('contains the verified model set', () {
      // The shipped catalog was built from Hugging Face metadata at build time.
      expect(catalog.models.length, 39);
      expect(catalog.schemaVersion, 1);
      expect(catalog.generatedAt, isNotEmpty);
      expect(catalog.source, isNotEmpty);
    });

    test('every entry has a full SHA-256, safe URL and plausible metadata', () {
      final ids = <String>{};
      final files = <String>{};
      for (final m in catalog.models) {
        expect(ids.add(m.id), isTrue, reason: 'duplicate id ${m.id}');
        expect(
          RegExp(r'^[0-9a-f]{64}$').hasMatch(m.sha256),
          isTrue,
          reason: 'bad sha for ${m.id}',
        );
        expect(m.isSafeCatalogUrl, isTrue, reason: 'unsafe URL for ${m.id}');
        expect(m.downloadUrl, startsWith('https://huggingface.co/'));
        expect(m.repoUrl, startsWith('https://huggingface.co/'));
        expect(m.fileName, endsWith('.gguf'));
        expect(m.downloadSizeBytes, greaterThan(10 * 1024 * 1024));
        expect(m.parameters, greaterThan(0));
        expect(m.contextLength, greaterThanOrEqualTo(512));
        expect(m.kvBytesPerToken, greaterThan(0));
        expect(m.licenseUrl, isNotEmpty);
        expect(m.description, isNotEmpty);
        expect(m.verifiedAt, isNotEmpty);
        expect(files.add('${m.repoId}/${m.fileName}'), isTrue);
      }
    });

    test('covers all categories, families and quantizations', () {
      final categories = catalog.models.map((m) => m.category).toSet();
      expect(categories, ModelCategory.values.toSet());

      final families = catalog.models.map((m) => m.family).toSet();
      for (final expected in [
        'Qwen2.5',
        'Qwen3',
        'Llama 3.2',
        'Gemma 2',
        'Gemma 3',
        'SmolLM2',
        'SmolLM3',
        'TinyLlama',
      ]) {
        expect(families, contains(expected));
      }

      const allowedQuantizations = {
        'Q2_K',
        'Q3_K_S',
        'Q3_K_M',
        'Q4_0',
        'Q4_K_M',
        'Q5_K_M',
        'Q6_K',
        'Q8_0',
      };
      for (final m in catalog.models) {
        expect(
          allowedQuantizations,
          contains(m.quantization),
          reason: '${m.id} has an unexpected quantization',
        );
      }

      // A dedicated tiny model exists for entry-level devices.
      final tiny = catalog.models.where(
        (m) => m.category == ModelCategory.ultraLightweight,
      );
      expect(tiny, isNotEmpty);
      expect(
        tiny.every((m) => m.downloadSizeBytes < 1024 * 1024 * 1024),
        isTrue,
      );
    });

    test('parameter labels agree with the category buckets', () {
      for (final m in catalog.models) {
        final params = m.parameters;
        switch (m.category) {
          case ModelCategory.ultraLightweight:
            expect(params, inInclusiveRange(100000000, 500000000), reason: m.id);
          case ModelCategory.lightweight:
            expect(params, inInclusiveRange(300000000, 1600000000), reason: m.id);
          case ModelCategory.balanced:
            expect(params, inInclusiveRange(1000000000, 3100000000), reason: m.id);
          case ModelCategory.advanced:
            expect(params, greaterThanOrEqualTo(2500000000), reason: m.id);
        }
      }
    });
  });
}
