import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('an external library cannot resolve the production factory', () async {
    final root = await Directory.systemTemp.createTemp('nuvora_resolver_api_');
    final fixture = File(p.join(root.path, 'consumer.dart'));
    final library = File(
      p.join('lib', 'core', 'database', 'sqlite_datasource_base.dart'),
    ).absolute.uri;
    Future<ProcessResult> analyze(String source) async {
      await fixture.writeAsString("import '$library';\n$source\n");
      return Process.run(
        'dart',
        ['analyze', '--no-fatal-warnings', fixture.path],
        runInShell: Platform.isWindows,
        environment: {'DART_SUPPRESS_ANALYTICS': 'true'},
      );
    }

    try {
      final valid = await analyze(
        'Future<String> directory() => DatabaseFactoryResolver.stagingPath();',
      );
      expect(valid.exitCode, 0, reason: '${valid.stdout}\n${valid.stderr}');

      final invalid = await analyze('''
Object publicFactory() => DatabaseFactoryResolver.resolve();
Object privateFactory() => DatabaseFactoryResolver._resolve();
Object cachedFactory() => DatabaseFactoryResolver._cached;
Object datasourceFactory(SqliteDatasourceBase source) => source._resolvedFactory;
''');
      final output = '${invalid.stdout}\n${invalid.stderr}';
      expect(invalid.exitCode, isNot(0), reason: output);
      expect(output, contains("'resolve'"), reason: output);
      expect(output, contains("'_resolve'"), reason: output);
      expect(output, contains("'_cached'"), reason: output);
      expect(output, contains("'_resolvedFactory'"), reason: output);
      expect(output, isNot(contains('uri_does_not_exist')), reason: output);
    } finally {
      await root.delete(recursive: true);
    }
  });
}
