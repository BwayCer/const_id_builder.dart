class ConstId {
  /// 生成的變數名稱表
  final List<Symbol> syms;

  /// 若為 `true` 則每次生成的值都不同 (default);
  /// 若為 `false` 則為固定的 `Hash(專案名, 文件路徑, Symbol 名稱)`.
  final bool? isRandomized;

  /// 提供 `Symbol` 名稱與 [format] 的分隔字元, 同時啟用名稱前綴.
  final String? namePrefixSeparator;

  /// default: `'{9}'`
  final String? format;

  /// 生成的字元會限制在 [alphabet] 的許可集合之中. 最大長度 64.
  /// (default: "a-z")
  final String? alphabet;

  /// // UUID
  /// ```dart
  /// @ConstId(
  ///   [#_first],
  ///   format: '{8}-{4}-{4}-{4}-{12}',
  ///   alphabet: '0-9a-f',
  /// )
  /// ```
  ///
  /// // Generate:
  /// ```dart
  /// const _first = '123e4567-e89b-12d3-a456-426655440000';
  /// ```
  const ConstId(
    this.syms, {
    this.isRandomized,
    this.namePrefixSeparator,
    this.format,
    this.alphabet,
  });
}

class UuidCid extends ConstId {
  /// // UUID
  /// ```dart
  /// @UuidCid([#_first])
  /// ```
  ///
  /// // Generate:
  /// ```dart
  /// const _first = '123e4567-e89b-12d3-a456-426655440000';
  /// ```
  const UuidCid(super.syms, {super.isRandomized, super.namePrefixSeparator})
    : super(format: '{8}-{4}-{4}-{4}-{12}', alphabet: '0-9a-f');
}
