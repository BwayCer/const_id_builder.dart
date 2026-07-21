import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'package:crypto/crypto.dart';
import './utils.dart';
import './annotations.dart';

Builder uniqstrBuilder(BuilderOptions options) {
  final hashLength = options.config['hash_length'] as int?;
  final isRandomized = options.config['is_randomized'] as bool?;
  final isNameAsPrefix = options.config['is_name_as_prefix'] as bool?;

  return UniqstrBuilder(
    isRandomized: isRandomized,
    hashLength: hashLength,
    isNameAsPrefix: isNameAsPrefix,
  );
}

const _uniqstrExtension = '.uniqstr.g.dart';

class UniqstrBuilder implements Builder {
  final int _hashLength;
  final bool _isRandomized;
  final bool _isNameAsPrefix;

  UniqstrBuilder({int? hashLength, bool? isRandomized, bool? isNameAsPrefix})
    : _hashLength = hashLength ?? 8,
      _isRandomized = isRandomized ?? true,
      _isNameAsPrefix = isNameAsPrefix ?? false;

  final String _separator = 'AnD';

  @override
  Map<String, List<String>> buildExtensions = {
    '.dart': [_uniqstrExtension],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;

    final library = await buildStep.resolver.libraryFor(inputId);

    final fileId = inputId.toString();
    final mainFileName = inputId.uri.pathSegments.last;

    final allElement = getAllElement(library);

    final List<_GenerationTarget> targets = [];
    for (final element in allElement) {
      final annotations = element.metadata.annotations;

      for (final annotation in annotations) {
        final _ExtendAnnotationRecord? annotationInfo = _matchAnnotation(
          annotation,
        );
        if (annotationInfo == null) continue;

        final allTarget = _resolveAnnotation(fileId, annotationInfo);
        if (allTarget != null) targets.addAll(allTarget);
      }
    }
    if (targets.isEmpty) return;

    final outputContent = _outputContent(mainFileName, targets);
    final outputId = inputId.changeExtension(_uniqstrExtension);
    await buildStep.writeAsString(outputId, outputContent);
  }

  final typeCheckerForUniqStr = TypeChecker.typeNamed(
    UniqStr,
    inPackage: 'const_uniq_str_builder',
  );

  _ExtendAnnotationRecord? _matchAnnotation(ElementAnnotation meta) {
    // 透過 constantValue 或是 element 進行安全檢查
    final annotationElement = meta.element;
    if (annotationElement == null) return null;

    // 自身比對
    if (typeCheckerForUniqStr.isExactly(annotationElement)) {
      return (state: _ExactAnnotationStatus.self, annotation: meta);
    }

    final computedType = meta.computeConstantValue()?.type;
    if (computedType == null) return null;

    // 實例比對
    if (typeCheckerForUniqStr.isExactlyType(computedType)) {
      return (state: _ExactAnnotationStatus.self, annotation: meta);
    }

    // 繼承比對
    if (typeCheckerForUniqStr.isSuperTypeOf(computedType)) {
      return (state: _ExactAnnotationStatus.parent, annotation: meta);
    }

    return null;
  }

  List<_GenerationTarget>? _resolveAnnotation(
    String fileId,
    _ExtendAnnotationRecord annotationInfo,
  ) {
    final (:state, :annotation) = annotationInfo;

    final computedAnnotation = switch (state) {
      _ExactAnnotationStatus.self => annotation.computeConstantValue(),
      _ExactAnnotationStatus.parent =>
        annotation.computeConstantValue()?.getField('(super)'),
    };

    // 取得 Annotation 參數

    final symbolList = computedAnnotation?.getField('syms')?.toListValue();
    if (symbolList == null) return null;

    final List<String> symbolNames = symbolList
        .map((item) => item.toSymbolValue())
        .whereType<String>()
        .toList();

    final tmpl = computedAnnotation?.getField('tmpl')?.toStringValue();
    final hashLength =
        computedAnnotation?.getField('hashLength')?.toIntValue() ?? _hashLength;
    final isRandomized =
        computedAnnotation?.getField('isRandomized')?.toBoolValue() ??
        _isRandomized;
    final isNameAsPrefix =
        computedAnnotation?.getField('isNameAsPrefix')?.toBoolValue() ??
        _isNameAsPrefix;
    final separator =
        computedAnnotation?.getField('separator')?.toStringValue() ??
        _separator;

    return symbolNames
        .map(
          (symbolName) => _GenerationTarget(
            fileId,
            symbolName,
            tmpl,
            hashLength,
            isRandomized,
            isNameAsPrefix,
            separator,
          ),
        )
        .toList();
  }

  String _outputContent(String mainFileName, List<_GenerationTarget> targets) {
    final mapBuffer = StringBuffer();
    final varBuffer = StringBuffer();

    mapBuffer.writeln('const Map<String, String> _constUniqStrMap = {');
    for (final target in targets) {
      mapBuffer.writeln("  '${target.hashFormat}': '${target.hashName}',");
      varBuffer.writeln(
        "const ${target.declareName} = _ConstUniqStr('${target.hashFormat}');",
      );
    }
    mapBuffer.writeln('};');

    return '// GENERATED CODE - DO NOT MODIFY BY HAND\n\n'
        "part of '$mainFileName';\n"
        '\n'
        'extension type const _ConstUniqStr(String _raw) implements String {\n'
        '  String get orig => _constUniqStrMap[_raw]!;\n'
        '}\n'
        '\n'
        '${mapBuffer.toString()}'
        '\n'
        '${varBuffer.toString()}';
  }
}

typedef _ExtendAnnotationRecord = ({
  _ExactAnnotationStatus state,
  ElementAnnotation annotation,
});

enum _ExactAnnotationStatus { self, parent }

final _random = Random();

class _GenerationTarget {
  late final String hashName;
  late final String hashFormat;
  final String declareName;

  _GenerationTarget(
    String fileId,
    String symbolName,
    String? tmpl,
    int hashLength,
    bool isRandomized,
    bool isNameAsPrefix,
    String separator,
  ) : declareName = symbolName {
    final isPrivate = symbolName.startsWith('_');
    final pureName = isPrivate ? symbolName.substring(1) : symbolName;

    final hashName =
        (isNameAsPrefix ? '$pureName$separator' : '') +
        (isRandomized
            ? _getRandomizedChars(hashLength)
            : _getHashChars(hashLength, fileId, pureName));

    this.hashName = hashName;
    this.hashFormat = tmpl == null ? hashName : tmpl.replaceAll('{}', hashName);
  }

  // 使用全小寫的自訂字元表, 可以符合大多數場景.
  // (ex: 不可以用數字開頭, 不可以用特殊符號, ...)
  static const _baseChars = 'abcdefghijklmnopqrstuvwxyz';
  static const _baseCharsLength = _baseChars.length;

  String _getRandomizedChars(int length) {
    final buffer = StringBuffer();
    for (var idx = 0; idx < length; idx++) {
      buffer.write(_baseChars[_random.nextInt(_baseCharsLength)]);
    }
    return buffer.toString();
  }

  String _getHashChars(int length, String fileId, String symbolName) {
    final bytes = _getDeterministicHash(fileId, symbolName);

    final buffer = StringBuffer();
    for (var idx = 0; idx < length; idx++) {
      buffer.write(_baseChars[bytes[idx] % _baseCharsLength]);
    }
    return buffer.toString();
  }

  /// 取得 `Hash(文件識別碼 + 名稱)` 相關的識別碼.
  List<int> _getDeterministicHash(String fileId, String symbolName) {
    final bytes = utf8.encode('$fileId$symbolName');
    final digest = sha256.convert(bytes);
    return digest.bytes;
  }
}
