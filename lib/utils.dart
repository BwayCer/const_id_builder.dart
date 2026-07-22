import 'dart:convert';
import 'dart:typed_data';

import 'package:analyzer/dart/element/element.dart';

import 'package:xxh3/xxh3.dart';

/// 收集所有語法允許帶有註解的 [Element].
List<Element> getAllElement(LibraryElement library) {
  final List<Element> allElement = [];

  // 全域元素
  allElement.addAll(library.children);

  // 容器元素
  final containerElements = [
    ...library.classes,
    ...library.enums,
    ...library.mixins,
    ...library.extensions,
    ...library.extensionTypes,
  ];
  for (final node in containerElements) {
    allElement.add(node);
    allElement.addAll(node.children);
  }

  return allElement;
}

/// 根據原始文字 [rawText] 產生指定長度 [length] 的數值串流
/// (by XXH3 Seed + SplitMix64)
Iterable<int> xxh3PrngStream(String rawText, int length) sync* {
  if (length <= 0) return;

  // XXH3 作為 PRNG 的 Seed
  final Uint8List originalBytes = utf8.encode(rawText);
  int state = xxh3(originalBytes); // 64-bit seed

  int generatedCount = 0;

  // 利用 PRNG (SplitMix64) 引擎無窮量產 64-bit 亂數
  while (generatedCount < length) {
    final (:nextState, :randomInt64) = splitMix64(state);
    state = nextState;

    // 一個 64-bit int 可以安全拆出 10 個 6-bit (十進位為 64)
    // (最後一個是 4 bits)
    for (int idx = 0; idx < 10; idx++) {
      // 無符號右移 >>> 配合 0x3F 遮罩，徹底避開負數問題
      final int index = (randomInt64 >>> (idx * 6)) & 0x3F;

      yield index;

      generatedCount++;
      if (generatedCount >= length) return;
    }
  }
}

/// SplitMix64 演算法函式 (偽隨機數產生器)
///
/// 傳入當前狀態 [state], 回傳包含 `(nextState, randomInt64)` 的紀錄 (Record).
/// - [nextState]: 更新後的下一次狀態（供下次傳入）
/// - [randomInt64]: 經雪崩效應混淆後的 64-bit 偽隨機整數
///
/// PRNG: https://prng.di.unimi.it/
/// MurmurHash3: https://github.com/aappleby/smhasher/wiki/MurmurHash3
({int nextState, int randomInt64}) splitMix64(int state) {
  // 狀態推進: 加上黃金比例常數 (2^64 / 𝜙)
  final int nextState = (state + 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF;

  // 狀態混淆 (MurmurHash3 fmix64 變體)
  int z = nextState;
  z = ((z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9) & 0xFFFFFFFFFFFFFFFF;
  z = ((z ^ (z >>> 27)) * 0x94D049BB133111EB) & 0xFFFFFFFFFFFFFFFF;
  final int randomInt64 = z ^ (z >>> 31);

  return (nextState: nextState, randomInt64: randomInt64);
}
