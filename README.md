`@UniqStr` Builder
=======

Random constant string builder applied to scenarios requiring IDs.

編譯時隨機常數字串生成器，適用於需要唯一識別碼的場景。


## TL;DR

**Usage:**

  ```yml
  // build.yaml
  targets:
    $default:
      builders:
        const_uniq_str_builder|uniq_str_builder:
          options:
            is_randomized: false
  ```

  ```dart
  // lib/example.dart (project name: example)
  import 'package:const_uniq_str_builder/annotations.dart';
  part './example.uniqstr.g.dart';

  class UniqCssName extends UniqStr {
    const UniqCssName(
      super.lists, {
      super.hashLength,
      super.isRandomized,
      super.isNameAsPrefix,
    }) : super(tmpl: '.{}', separator: '-');
  }

  @UniqStr([#_cssId], tmpl: '#{}', isNameAsPrefix: true, separator: '-')
  @UniqCssName([#_cssName], isNameAsPrefix: true)
  const cssIdTxt = '$_cssIdOrig: $_cssId';
  // cssIdTxt == cssId-axmoqkeq: #cssId-axmoqkeq
  const cssNameTxt = '$_cssNameOrig: $_cssName';
  // cssNameTxt == cssName-esasgkxf: .cssName-esasgkxf
  ```

**Generator:**

  ```dart
  // lib/example.uniqstr.g.dart
  // GENERATED CODE - DO NOT MODIFY BY HAND

  part of 'example.dart';

  const _cssId = '#cssId-axmoqkeq';
  const _cssIdOrig = 'cssId-axmoqkeq';
  const _cssName = '.cssName-esasgkxf';
  const _cssNameOrig = 'cssName-esasgkxf';
  ```


## 全域參數選項

全域參數總共有 `hashLength`, `isRandomized`, `isNameAsPrefix` 三項。
可以在 `build.yaml` 或者 `UniqStr` 宣告時設定。

  ```yml
  // build.yaml
  targets:
    $default:
      builders:
        const_uniq_str_builder|uniq_str_builder:
          options:
            hash_length: 8
            is_randomized: true
            is_name_as_prefix: false
  ```

  ```dart
  @UniqStr(
    hashLength: 8,
    isRandomized: true,
    isNameAsPrefix: false,
    ...,
  )
  ```

用途：

  - `isRandomized`:
    若為 `true` 則為亂數 (預設)；
    若為 `false` 則為 `Hash(專案名 + 文件路徑 + 名稱)`。

  - `isNameAsPrefix`: 是否加上 `Symbol` 的名稱當前綴。


## 一般參數選項

一般參數總共有 `List<Symbol>` (位置參數), `tmpl`, `separator` 三項。
只能在 `UniqStr` 宣告時設定。

  ```dart
  @UniqStr(
    [#first, ...],
    tmpl: 'format: how to show {} <- this is random string'
    separator: ' - separator used when isNameAsPrefix is true - '
    ...,
  )
  ```
