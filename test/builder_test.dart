import 'dart:io';

import 'package:build_test/build_test.dart';
import 'package:test/test.dart';

import 'package:path/path.dart' as path_utils;

import 'package:const_uniq_str_builder/builder.dart';

void main() {
  final dependencies = {
    'const_uniq_str_builder|lib/annotations.dart': readFileSync(
      'lib/annotations.dart',
    ),
  };

  group('輸出內容測試:', () {
    test('生成 .uniqstr.g.dart 腳本', () async {
      await testBuilder(
        UniqstrBuilder(isRandomized: false),

        {
          ...dependencies,

          'my_project|lib/app.dart': '''
            import 'package:const_uniq_str_builder/annotations.dart';

            part './example.uniqstr.g.dart';

            class UniqCssName extends UniqStr {
              const UniqCssName(
                super.syms, {
                super.hashLength,
                super.isRandomized,
                super.isNameAsPrefix,
              }) : super(tmpl: '.{}', separator: '-');
            }

            @UniqStr([#_uniqDefault])
            @UniqStr([#publicName, #_privateName], isNameAsPrefix: true)
            @UniqStr([#_times3], tmpl: 'ID:{}-{}-{}')
            @UniqCssId([#_cssId], isNameAsPrefix: true)
            @UniqCssName([#_cssName], isNameAsPrefix: true)
            @UniqStr([#_len3], hashLength: 3, isNameAsPrefix: true)
            @UniqStr([#_len9], hashLength: 9, isNameAsPrefix: true)
            void main() {}
          ''',
        },

        outputs: {
          'my_project|lib/app.uniqstr.g.dart': trimIndent('              ', '''
              // GENERATED CODE - DO NOT MODIFY BY HAND

              part of 'app.dart';

              const _uniqDefault = 'rxwrqccp';
              const _uniqDefaultOrig = 'rxwrqccp';
              const publicName = 'publicNameAnDfkeopyqe';
              const publicNameOrig = 'publicNameAnDfkeopyqe';
              const _privateName = 'privateNameAnDqfohvebk';
              const _privateNameOrig = 'privateNameAnDqfohvebk';
              const _times3 = 'ID:kmwiyetn-kmwiyetn-kmwiyetn';
              const _times3Orig = 'kmwiyetn';
              const _cssName = '.cssName-nkrlktpe';
              const _cssNameOrig = 'cssName-nkrlktpe';
              const _len3 = 'len3AnDdoy';
              const _len3Orig = 'len3AnDdoy';
              const _len9 = 'len9AnDwjhvotzdc';
              const _len9Orig = 'len9AnDwjhvotzdc';
              '''),
        },

        rootPackage: 'my_project',
      );
    });
  });
}

String readFileSync(String path) {
  final filePath = Function.apply(path_utils.join, path.split('/')) as String;
  return File(filePath).readAsStringSync();
}

String trimIndent(String indent, String text) {
  return text
      .split('\n')
      .map((line) => line.replaceFirst(indent, ''))
      .join('\n');
}
