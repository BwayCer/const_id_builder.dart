`@ConstId` Builder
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
  import 'package:const_id_builder/annotations.dart';
  part './example.cid.g.dart';

  @ConstId([#_someColor], format: '#{6}', alphabet: '0-9A-F')
  @ConstId(
    [#_someUuid],
    format: '{8}-{4}-{4}-{4}-{12}',
    alphabet: '0-9a-f',
  )
  const colorCode = 'Color code: $_someColor'; // Color code: #0E52C7
  const randUuid = '$_someUuid'; // cfcb3979-8276-8c20-5961-1d41b6bacd50
  ```

**Generator:**

  ```dart
  // lib/example.cid.g.dart
  // GENERATED CODE - DO NOT MODIFY BY HAND

  part of 'example.dart';

  const _someColor = '#0E52C7';
  const _someUuid = 'cfcb3979-8276-8c20-5961-1d41b6bacd50';
  ```


## 全域參數選項

全域參數總共有 `isRandomized`, `namePrefixSeparator`, `format`, `alphabet` 四項。
可以在 `build.yaml` 或者 `ConstId` 宣告時設定。


  ```yml
  // build.yaml
  targets:
    $default:
      builders:
        const_uniq_str_builder|uniq_str_builder:
          options:
            is_randomized: true
            # name_prefix_separator: null
            format: "{9}"
            alphabet: "a-z"
  ```

  ```dart
  @ConstId(
    isRandomized: true,
    namePrefixSeparator: null,
    format: '{9}',
    alphabet: 'a-z',
  )
  ```

參數說明：

  - `isRandomized`:
    若為 `true` 則每次生成的值都不同 (預設)；
    若為 `false` 則為固定的 `Hash(專案名 + 文件路徑 + 名稱)`。
