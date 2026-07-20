class UniqStr {
  final List<Symbol> syms;
  final String? tmpl;
  final int? hashLength;
  final bool? isRandomized;
  final bool? isNameAsPrefix;
  final String? separator;

  const UniqStr(
    this.syms, {
    this.tmpl,
    this.hashLength,
    this.isRandomized,
    this.isNameAsPrefix,
    this.separator,
  });
}
