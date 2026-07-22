import 'dart:io';

import 'package:build_test/build_test.dart';
import 'package:test/test.dart';

import 'package:path/path.dart' as path_utils;

import 'package:const_id_builder/builder.dart';

void main() {
  final dependencies = {
    'const_id_builder|lib/annotations.dart': _readFileSync(
      'lib/annotations.dart',
    ),
  };

  group('輸出內容測試:', () {
    test('生成 .cid.g.dart 腳本', () async {
      await testBuilder(
        ConstIdBuilder(isRandomized: false),

        {
          ...dependencies,

          'my_project|lib/app.dart': '''
            import 'package:const_id_builder/annotations.dart';
            part './example.cid.g.dart';

            class MacCid extends ConstId {
              const MacCid(
                super.syms, {
                super.isRandomized,
                super.namePrefixSeparator,
              }) : super(
                format: '{2}:{2}:{2}:{2}:{2}:{2}',
                alphabet: '0-9A-F',
              );
            }

            @ConstId([#_uniqDefault])
            @ConstId([#publicName, #_privateName], namePrefixSeparator: '-')
            @ConstId([#_someColor], format: '#{6}', alphabet: '0-9A-F')
            @UuidCid([#_someUuid])
            @MacCid([#_comeMac])
            void main() {}
          ''',
        },

        outputs: {
          'my_project|lib/app.cid.g.dart': _trimIndent('              ', '''
              // GENERATED CODE - DO NOT MODIFY BY HAND

              part of 'app.dart';

              const _uniqDefault = 'iptmegbxi';
              const publicName = 'publicName-isesemfsz';
              const _privateName = 'privateName-iiepdamdj';
              const _someColor = '#021EA5';
              const _someUuid = '43f5e22b-80e4-5504-16db-7dc1e6a4feb2';
              const _comeMac = '21:75:0B:65:E8:12';
              '''),
        },

        rootPackage: 'my_project',
      );
    });
  });
}

String _resolveFilePath(String path) =>
    Function.apply(path_utils.join, path.split('/')) as String;

String _readFileSync(String path) {
  return File(_resolveFilePath(path)).readAsStringSync();
}

String _trimIndent(String indent, String text) {
  return text
      .split('\n')
      .map((line) => line.replaceFirst(indent, ''))
      .join('\n');
}
