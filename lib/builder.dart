import 'dart:async';
import 'dart:math';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import './utils.dart';
import './annotations.dart';

Builder constIdBuilder(BuilderOptions options) {
  final isRandomized = options.config['is_randomized'] as bool?;
  final namePrefixSeparator =
      options.config['name_prefix_separator'] as String?;
  final format = options.config['format'] as String?;
  final alphabet = options.config['alphabet'] as String?;

  return ConstIdBuilder(
    isRandomized: isRandomized,
    namePrefixSeparator: namePrefixSeparator,
    format: format,
    alphabet: alphabet,
  );
}

const _constIdExtension = '.cid.g.dart';

class ConstIdBuilder implements Builder {
  final bool _isRandomized;
  final String? _namePrefixSeparator;
  final String _format;
  final String _alphabet;

  ConstIdBuilder({
    bool? isRandomized,
    this._namePrefixSeparator,
    String? format,
    String? alphabet,
  }) : _isRandomized = isRandomized ?? true,
       _format = _valueOrDefaultByString(format, '{9}'),
       _alphabet = _valueOrDefaultByString(alphabet, _baseChars);

  @override
  Map<String, List<String>> buildExtensions = {
    '.dart': [_constIdExtension],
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
    final outputId = inputId.changeExtension(_constIdExtension);
    await buildStep.writeAsString(outputId, outputContent);
  }

  final typeCheckerForConstId = TypeChecker.typeNamed(
    ConstId,
    inPackage: 'const_id_builder',
  );

  _ExtendAnnotationRecord? _matchAnnotation(ElementAnnotation meta) {
    final annotationElement = meta.element;
    if (annotationElement == null) return null;

    // 自身比對
    if (typeCheckerForConstId.isExactly(annotationElement)) {
      return (state: _ExactAnnotationStatus.self, annotation: meta);
    }

    final computedType = meta.computeConstantValue()?.type;
    if (computedType == null) return null;

    // 實例比對
    if (typeCheckerForConstId.isExactlyType(computedType)) {
      return (state: _ExactAnnotationStatus.self, annotation: meta);
    }

    // 繼承比對
    if (typeCheckerForConstId.isSuperTypeOf(computedType)) {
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

    // 以捕獲錯誤看待, 不提供提示訊息.
    if (symbolList == null) return null;

    final List<String> symbolNames = symbolList
        .map((item) => item.toSymbolValue())
        .whereType<String>()
        .toList();

    final isRandomized =
        computedAnnotation?.getField('isRandomized')?.toBoolValue() ??
        _isRandomized;
    final namePrefixSeparator =
        computedAnnotation?.getField('namePrefixSeparator')?.toStringValue() ??
        _namePrefixSeparator;
    final format = computedAnnotation?.getField('format')?.toStringValue();
    final alphabet = computedAnnotation?.getField('alphabet')?.toStringValue();

    return symbolNames
        .map(
          (symbolName) => _GenerationTarget(
            fileId,
            symbolName,
            isRandomized,
            namePrefixSeparator,
            _valueOrDefaultByString(format, _format),
            _valueOrDefaultByString(alphabet, _alphabet),
          ),
        )
        .toList();
  }

  String _outputContent(String mainFileName, List<_GenerationTarget> targets) {
    final varBuffer = StringBuffer();

    for (final target in targets) {
      varBuffer.writeln(
        "const ${target.declareName} = '${target.hashFormat}';",
      );
    }

    return '// GENERATED CODE - DO NOT MODIFY BY HAND\n\n'
        "part of '$mainFileName';\n"
        '\n'
        '${varBuffer.toString()}';
  }
}

String _valueOrDefaultByString(String? raw, String defaultValue) =>
    raw != null && raw.isNotEmpty ? raw : defaultValue;

// 使用全小寫的自訂字元表, 可以符合大多數場景.
// (ex: 不可以用數字開頭, 不可以用特殊符號, ...)
const _baseChars = 'a-z';

typedef _ExtendAnnotationRecord = ({
  _ExactAnnotationStatus state,
  ElementAnnotation annotation,
});

enum _ExactAnnotationStatus { self, parent }

typedef _FormatInfo = ({
  int randTotal,
  List<int> randList,
  List<String> tmplList,
});

final Map<String, _FormatInfo> _formatInfoCache = {};
final Map<String, String> _alphabetCache = {};

final _random = Random();

class _GenerationTarget {
  final String declareName;
  late final String hashFormat;

  _GenerationTarget(
    String fileId,
    String symbolName,
    bool isRandomized,
    String? namePrefixSeparator,
    String format,
    String alphabet,
  ) : declareName = symbolName {
    final isPrivate = symbolName.startsWith('_');
    final pureName = isPrivate ? symbolName.substring(1) : symbolName;

    final _FormatInfo(:randTotal, :randList, :tmplList) = _resolveFormat(
      format,
    );
    final String normalizedAlphabet = _normalizeAlphabet(alphabet);

    final randStream = isRandomized
        ? _getRandomizedChars(randTotal)
        // DeterministicHash: `Hash(文件識別碼 + 名稱)`
        : xxh3PrngStream('$fileId $pureName', randTotal);

    // 為了不讓 [xxh3PrngStream] 產生過長的無用部分所以改成 `Iterable`.
    // 因此 [hashFormat] 的邏輯調整為把 [format] 切成 [_FormatInfo.randList]
    // 和 [_FormatInfo.tmplList] 來適應.
    final buffer = StringBuffer();
    var idx = 0;
    var randCount = 0;
    buffer.write(tmplList[idx]);
    for (final rand in randStream) {
      buffer.write(normalizedAlphabet[rand]);
      if (++randCount >= randList[idx]) {
        randCount = 0;
        buffer.write(tmplList[++idx]);
      }
    }
    buffer.write(tmplList[idx]);

    this.hashFormat =
        (namePrefixSeparator == null ? '' : '$pureName$namePrefixSeparator') +
        buffer.toString();
  }

  static const _alphabetNeedLength = 64;

  final _lengthRegex = RegExp(r'\{(\d+)\}');

  /// 組合邏輯為 `tmplList[0] + randList[0] + tmplList[1] + randList[1] + ... + tmplList[n + 1]`.
  _FormatInfo _resolveFormat(String format) {
    final _FormatInfo? cached = _formatInfoCache[format];
    if (cached != null) {
      return cached;
    }

    final randList = <int>[];
    final tmplList = <String>[];
    int randTotal = 0;
    int lastEnd = 0;

    for (final match in _lengthRegex.allMatches(format)) {
      tmplList.add(format.substring(lastEnd, match.start));

      final len = int.parse(match.group(1)!);
      randList.add(len);
      randTotal += len;

      lastEnd = match.end;
    }
    tmplList.add(format.substring(lastEnd));

    final _FormatInfo result = (
      randTotal: randTotal,
      randList: List<int>.unmodifiable(randList),
      tmplList: List<String>.unmodifiable(tmplList),
    );

    _formatInfoCache[format] = result;
    return result;
  }

  /// 把 [alphabet] 處理成至少 64 個字元的字串.
  String _normalizeAlphabet(String rawAlphabet) {
    final cached = _alphabetCache[rawAlphabet];
    if (cached != null) {
      return cached;
    }

    final buffer = StringBuffer();
    final len = rawAlphabet.length;
    int idx = 0;

    if (rawAlphabet.contains('-')) {
      // 處理範圍語法, 例如 "a-z".
      // 條件: '-' 不在首尾，且前一個字元的 CodeUnit 小於等於後一個字元
      while (idx < len && buffer.length < _alphabetNeedLength) {
        if (idx > 0 && idx < len - 1 && rawAlphabet[idx] == '-') {
          final start = rawAlphabet.codeUnitAt(idx - 1);
          final end = rawAlphabet.codeUnitAt(idx + 1);

          // 展開範圍
          if (start < end) {
            // `start` 已經在上一輪加入過了, 所以從 `start + 1` 開始;
            // `end` 優化到 if 結束後加入, 所以在 `codeIdx < end` 結束.
            for (int codeIdx = start + 1; codeIdx < end; codeIdx++) {
              buffer.writeCharCode(codeIdx);
              if (buffer.length >= _alphabetNeedLength) break;
            }
          }
          // 錯誤寫法的處理
          else if (start > end) {
            buffer.writeCharCode(start);
            buffer.write('-');
          }
          // start > end && start == end && start < end 都需要
          buffer.writeCharCode(end);

          idx += 2;
        } else {
          // 普通字元，包含開頭/結尾的 '-'，或是無效的範圍（如 'z-a'）
          buffer.write(rawAlphabet[idx]);
          idx++;
        }
      }
    } else {
      buffer.write(rawAlphabet);
    }

    // 短於 [_alphabetNeedLength] 時，首尾相接補齊
    // 等比倍增 (減少迴圈的次數)
    while (buffer.length < _alphabetNeedLength) {
      buffer.write(buffer);
    }
    final result = buffer.toString();

    _alphabetCache[rawAlphabet] = result;
    return result;
  }

  Iterable<int> _getRandomizedChars(int length) sync* {
    for (var idx = 0; idx < length; idx++) {
      yield _random.nextInt(_alphabetNeedLength);
    }
  }
}
