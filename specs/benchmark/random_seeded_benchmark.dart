import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:xxh3/xxh3.dart';

void main() {
  print('=== 範例查看 ===');
  for (int idx = 0; idx < 3; idx++) {
    final text = '~/ys/git>cno>Fon>const_id_builder.dart/example $idx';
    final bytes = utf8.encode(text);
    final alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    final baseLength = 64;

    print('sha256:             ${sha256.convert(bytes)}');
    print(
      'sha256      stream: '
      '${sha256Stream(text, baseLength, alphabet).join('')}',
    );
    print(
      'xxh3        stream: '
      '${xxh3Stream(text, baseLength, alphabet).join('')}',
    );
    print(
      'xxh3 + PRNG stream: '
      '${xxh3PrngStream(text, baseLength, alphabet).join('')}',
    );
  }
  print('\n---   ---   ---\n');

  hashSpeedBenchmark('10 MB', 10 * 1024 * 1024, 50);
  print('\n---   ---   ---\n');
  hashSpeedBenchmark('99 Bytes', 99, 1024 * 1024);
  print('\n---   ---   ---\n');

  // UUID 長度為 36
  randomSeededBenchmark('99 Bytes', 99, 32, 1024 * 1024);
  print('\n---   ---   ---\n');
  // sha256.convert().bytes 為 32 位的 0 ~ 256 區間的數值, 換算長度為 128
  randomSeededBenchmark('99 Bytes', 99, 128 * 1024, 1024);
}

void hashSpeedBenchmark(String sizeTxt, int size, int iterations) {
  // 1. 準備 [size] 的隨機資料
  final bytes = Uint8List(size);
  for (int idx = 0; idx < bytes.length; idx++) {
    bytes[idx] = idx % 256;
  }

  // 2. 預熱 JIT 機器碼（避免第一次執行時編譯時間影響數據）
  xxh3(bytes);
  sha256.convert(bytes);

  print('開始基準測試 (資料大小: $sizeTxt, 執行次數: $iterations 次)...\n');

  // 3-1. 測試 XXH3
  final stopwatchXXH3 = Stopwatch()..start();
  for (int idx = 0; idx < iterations; idx++) {
    xxh3String(bytes);
  }
  stopwatchXXH3.stop();
  final xxh3Time = stopwatchXXH3.elapsedMilliseconds;

  // 3-2. 測試 SHA-256
  final stopwatchSHA256 = Stopwatch()..start();
  for (int idx = 0; idx < iterations; idx++) {
    sha256.convert(bytes);
  }
  stopwatchSHA256.stop();
  final sha256Time = stopwatchSHA256.elapsedMilliseconds;

  // 4. 輸出結果比較
  print('=== 測試結果 ===');
  print(
    'XXH3    總耗時: ${xxh3Time} ms (平均每次 ${(xxh3Time / iterations).toStringAsFixed(2)} ms)',
  );
  print(
    'SHA-256 總耗時: ${sha256Time} ms (平均每次 ${(sha256Time / iterations).toStringAsFixed(2)} ms)',
  );

  if (xxh3Time > 0) {
    final speedup = (sha256Time / xxh3Time).toStringAsFixed(2);
    print('\n結論: XXH3 比 SHA-256 快了約 $speedup 倍！');
  }
}

void randomSeededBenchmark(
  String sizeTxt,
  int size,
  int rtnLength,
  int iterations,
) {
  // 1. 準備 [size] 的隨機資料
  // final bytes = Uint8List(99);
  final bytes = Uint8List(size);
  for (int idx = 0; idx < bytes.length; idx++) {
    bytes[idx] = idx % 256;
  }

  final text = bytes.toString();
  final alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';

  print(
    '開始基準測試 '
    '(資料大小: $sizeTxt, 取得長度: $rtnLength, 執行次數: $iterations 次)...\n',
  );

  // 3-1. 測試 XXH3
  final stopwatchXxh3 = Stopwatch()..start();
  for (int idx = 0; idx < iterations; idx++) {
    xxh3Stream(text, rtnLength, alphabet).join('');
  }
  stopwatchXxh3.stop();
  final xxh3Time = stopwatchXxh3.elapsedMilliseconds;

  // 3-2. 測試 XXH3 Seed + PRNG
  final stopwatchXxh3Prng = Stopwatch()..start();
  for (int idx = 0; idx < iterations; idx++) {
    xxh3PrngStream(text, rtnLength, alphabet).join('');
  }
  stopwatchXxh3Prng.stop();
  final xxh3PrngTime = stopwatchXxh3Prng.elapsedMilliseconds;

  // 3-3. 測試 sha256
  final stopwatchSha256 = Stopwatch()..start();
  for (int idx = 0; idx < iterations; idx++) {
    sha256Stream(text, rtnLength, alphabet).join('');
  }
  stopwatchSha256.stop();
  final sha256Time = stopwatchSha256.elapsedMilliseconds;

  // 4. 輸出結果比較
  print('=== 測試結果 ===');
  print(
    'XXH3      總耗時: ${xxh3Time} ms (平均每次 ${(xxh3Time / iterations).toStringAsFixed(2)} ms)',
  );
  print(
    'XXH3+PRNG 總耗時: ${xxh3PrngTime} ms (平均每次 ${(xxh3PrngTime / iterations).toStringAsFixed(2)} ms)',
  );
  print(
    'sha256    總耗時: ${sha256Time} ms (平均每次 ${(sha256Time / iterations).toStringAsFixed(2)} ms)',
  );

  if (xxh3PrngTime > 0) {
    final speedup = (xxh3Time / xxh3PrngTime).toStringAsFixed(2);
    print('\n結論: XXH3+PRNG 比 XXH3 快了約 $speedup 倍！');

    final speedup2 = (sha256Time / xxh3PrngTime).toStringAsFixed(2);
    print('結論: XXH3+PRNG 比 sha256 快了約 $speedup2 倍！');
  }
}

/// 以 SHA-256 為核心的字元串流生成器
Iterable<String> sha256Stream(
  String rawText,
  int length,
  String alphabet,
) sync* {
  if (length <= 0) return;

  // 1. 正規化 Alphabet 至剛好 64 個字元
  final String normalizedAlphabet = _normalizeAlphabet(alphabet);

  // 2. 準備原始位元組與當前運算用的位元组
  final Uint8List originalBytes = utf8.encode(rawText);
  Uint8List currentBytes = originalBytes;

  int generatedCount = 0;

  // 3. 循環產生直到滿足指定長度
  while (generatedCount < length) {
    // 計算當前資料的 SHA-256 (得到 32 位元組 / 256 bits 的清單)
    final List<int> digestBytes = sha256.convert(currentBytes).bytes;

    // 256-bit 可以安全提煉出 42 個 6-bit 索引 (42 * 6 = 252 bits)
    for (int idx = 0; idx < 42; idx++) {
      // 計算當前 6-bit 的位元偏移量
      final int bitOffset = idx * 6;
      final int byteIndex = bitOffset ~/ 8;
      final int bitShift = bitOffset % 8;

      // 跨 Byte 拼接出 16-bit 暫存值，再透過位移與 0x3F 取出 6 bits
      final int twoBytes =
          (digestBytes[byteIndex] << 8) | digestBytes[byteIndex + 1];
      final int index = (twoBytes >> (10 - bitShift)) & 0x3F;

      yield normalizedAlphabet[index];

      generatedCount++;
      if (generatedCount >= length) return;
    }

    // 4. 數量還不夠時：拿當前的雜湊值加倍後作為下一輪輸入
    final builder = BytesBuilder(copy: false);
    builder.add(digestBytes);
    builder.add(digestBytes);
    currentBytes = builder.takeBytes();
  }
}

/// 根據原始文字 [rawText] 產生指定長度 [length] 和指定字元 [alphabet] 串流
/// (by XXH3 Seed)
Iterable<String> xxh3Stream(String rawText, int length, String alphabet) sync* {
  if (length <= 0) return;

  // 1. 正規化 Alphabet 至剛好 64 個字元
  final String normalizedAlphabet = _normalizeAlphabet(alphabet);

  // 2. 準備原始位元組與當前運算用的位元組
  final Uint8List originalBytes = utf8.encode(rawText);
  Uint8List currentBytes = originalBytes;

  int generatedCount = 0;

  // 3. 循環產生直到滿足指定長度
  while (generatedCount < length) {
    // 計算當前資料的 XXH3 (64-bit int)
    final int hashVal = xxh3(currentBytes);

    // 一個 64-bit int 可以安全拆出 10 個 6-bit (十進位為 64)
    // (最後一個是 4 bits)
    for (int idx = 0; idx < 10; idx++) {
      // 無符號右移 >>> 配合 0x3F 遮罩，徹底避開負數問題
      final int shift = idx * 6;
      final int index = (hashVal >>> shift) & 0x3F;

      yield normalizedAlphabet[index];

      generatedCount++;
      if (generatedCount >= length) return;
    }

    // 4. 數量還不夠時：拿當前的雜湊值加倍後作為下一輪輸入
    final Uint8List hashBytes = utf8.encode(hashVal.toString());
    // 此作法比文字相加更快
    final builder = BytesBuilder(copy: false);
    builder.add(hashBytes);
    builder.add(hashBytes);
    currentBytes = builder.takeBytes();
  }
}

/// 根據原始文字 [rawText] 產生指定長度 [length] 和指定字元 [alphabet] 串流
/// (by XXH3 Seed + SplitMix64)
Iterable<String> xxh3PrngStream(
  String rawText,
  int length,
  String alphabet,
) sync* {
  if (length <= 0) return;

  // 1. 正規化 Alphabet 至剛好 64 個字元
  final String normalizedAlphabet = _normalizeAlphabet(alphabet);

  // 2. XXH3 作為 PRNG 的 Seed
  final Uint8List originalBytes = utf8.encode(rawText);
  int state = xxh3(originalBytes); // 64-bit seed

  int generatedCount = 0;

  // 3. 利用 PRNG (SplitMix64) 引擎無窮量產 64-bit 亂數
  while (generatedCount < length) {
    final (:nextState, :randomInt64) = splitMix64(state);
    state = nextState;

    // 一個 64-bit int 可以安全拆出 10 個 6-bit (十進位為 64)
    // (最後一個是 4 bits)
    for (int idx = 0; idx < 10; idx++) {
      // 無符號右移 >>> 配合 0x3F 遮罩，徹底避開負數問題
      final int index = (randomInt64 >>> (idx * 6)) & 0x3F;

      yield normalizedAlphabet[index];

      generatedCount++;
      if (generatedCount >= length) return;
    }
  }
}

/// 把 [alphabet] 處理成至少 64 個字元的字串.
String _normalizeAlphabet(String alphabet) {
  // if (alphabet.length >= 64) {
  //   return alphabet.substring(0, 64);
  // }

  // 短於 64 時，首尾相接補齊
  final buffer = StringBuffer();
  while (buffer.length < 64) {
    buffer.write(alphabet);
  }
  return buffer.toString();
  // return buffer.toString().substring(0, 64);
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
