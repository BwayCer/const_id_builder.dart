import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path_utils;

void main() async {
  final samplingDataPath = resolveFilePath(
    'specs/character_transition_frequency/sampling_data.json',
    // 'specs/character_transition_frequency/sampling_data_for_shakespeare.json',
  );

  // MorphemeTransitionAnalyzer analyzerBuild = MorphemeTransitionAnalyzer()
  //   ..minUsedCount = 33
  //   ..maxEndRatioForStart = 0.2
  //   // ..forbiddenStartTokens.add()
  // ;

  // await samplingData(
  //   analyzerBuild,

  //   samplingDataPath: samplingDataPath,

  //   // 莎士比亞全集 (5.8 MB)
  //   // dataSetUrl: 'https://ocw.mit.edu/ans7870/6/6.006/s08/lecturenotes/files/t8.shakespeare.txt',
  //   // 自 1880 年以來出現過的所有名字清單
  //   dataSetUrl: 'https://raw.githubusercontent.com/hackerb9/ssa-baby-names/0b1a131/allnames.txt',

  //   // morphemesUrl: 'https://raw.githubusercontent.com/colingoldberg/morphemes/d8fd821/data/morphemes.json',
  // );

  final jsonTxt = File(samplingDataPath).readAsStringSync();
  final json = jsonDecode(jsonTxt) as Map<String, dynamic>;
  final analysisResult = AnalysisResult.fromJson(json);

  // final seed = 42; // 設定固定種子值 (可以是任意 non-negative int)
  // final random = Random(seed);
  final random = Random();
  for (int idx = 0; idx < 10; idx++) {
    final theWord = generateWordUntilEnd(
      startToken: drawNextTokenFromProcessed(
        analysisResult.data['[START]']!,
        random.nextInt(analysisResult.data['[START]']!.total),
      ),
      samplingDataMap: analysisResult.data,
      rng: random,
      maxTokens: 7,
    );
    print('word: $theWord');
  }
}

String resolveFilePath(String path) =>
    Function.apply(path_utils.join, path.split('/')) as String;

Future<void> samplingData(
  MorphemeTransitionAnalyzer analyzer, {
  required String samplingDataPath,
  required String dataSetUrl,
  String? morphemesUrl,
}) async {
  // 1. 取得 morphemes.json
  var morphemesJsonTxt = '{}';
  if (morphemesUrl != null) {
    final (error: morphemesErr, result: morphemesJsonTxt_) = await fetchContent(
      morphemesUrl,
    );
    if (morphemesErr != null) {
      print('Read "morphemes.json" error: $morphemesErr');
      return;
    }
    morphemesJsonTxt = morphemesJsonTxt_!;
  }

  // 2. 取得資料集
  final (error: dataSetErr, result: dataSetTxt) = await fetchContent(
    dataSetUrl,
  );
  if (dataSetErr != null) {
    print('Read "Complete works of Shakespeare" error: $dataSetErr');
    return;
  }

  // 3. 執行分析
  analyzer.initMorphemes(morphemesJsonTxt);

  final analysisResult = analyzer.analyzeText(dataSetTxt!);

  // 4. 轉為 JSON 格式化字串
  JsonEncoder encoder = const JsonEncoder.withIndent('  ');
  final jsonTxt = encoder.convert(analysisResult.toJson());

  // 5. 寫入到指定檔案位置
  File(samplingDataPath).writeAsStringSync(jsonTxt);
}

/// 讀取遠端 URL 內容
/// 回傳格式為 `({String? error, String? result})`
/// - 成功時: (null, "內容字串")
/// - 失敗時: ("錯誤訊息", null)
Future<({String? error, String? result})> fetchContent(String url) async {
  try {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      return (error: null, result: response.body);
    } else {
      return (
        error: 'HTTP Error ${response.statusCode}: ${response.reasonPhrase}',
        result: null,
      );
    }
  } catch (err) {
    return (error: err.toString(), result: null);
  }
}

/// analyzeText() 的完整輸出根物件
class AnalysisResult {
  final Map<String, Map<String, int>> originData;
  final Map<String, TokenSamplingData> data;

  AnalysisResult({required this.originData, required this.data});

  /// 反序列化: 從 Map<String, dynamic> 建立物件
  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    // 解析 origin_data
    final rawOrigin = json['origin_data'] as Map<String, dynamic>? ?? {};
    final Map<String, Map<String, int>> parsedOrigin = {};

    rawOrigin.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedOrigin[key] = value.map(
          (k, v) => MapEntry(k, (v as num).toInt()),
        );
      }
    });

    // 解析 data
    final rawData = json['data'] as Map<String, dynamic>? ?? {};
    final Map<String, TokenSamplingData> parsedData = {};

    rawData.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedData[key] = TokenSamplingData.fromJson(value);
      }
    });

    return AnalysisResult(originData: parsedOrigin, data: parsedData);
  }

  /// 序列化: 轉為 Map<String, dynamic>
  Map<String, dynamic> toJson() {
    return {
      'origin_data': originData,
      'data': data.map((key, value) => MapEntry(key, value.toJson())),
    };
  }

  /// 序列化：直接轉為 JSON 字串
  String toRawJson() => jsonEncode(toJson());
}

/// 針對個別字組/字元優化後的抽籤節點
class TokenSamplingData {
  final int total;
  final List<String> targets;
  final List<int> thresholds;

  TokenSamplingData({
    required this.total,
    required this.targets,
    required this.thresholds,
  });

  /// 反序列化：從 Map<String, dynamic> 建立物件
  factory TokenSamplingData.fromJson(Map<String, dynamic> json) {
    return TokenSamplingData(
      total: (json['total'] as num?)?.toInt() ?? 0,
      targets:
          (json['targets'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      thresholds:
          (json['thresholds'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [],
    );
  }

  /// 序列化：轉為 Map<String, dynamic>
  Map<String, dynamic> toJson() {
    return {'total': total, 'targets': targets, 'thresholds': thresholds};
  }

  /// 依照你要求的「由後往前判斷」抽籤方法
  String draw(int randomValue) {
    for (int idx = thresholds.length - 1; idx >= 0; idx--) {
      if (randomValue >= thresholds[idx]) {
        return targets[idx + 1];
      }
    }
    return targets[0];
  }
}

class MorphemeTransitionAnalyzer {
  late List<String> morphemes;

  /// 初始化：傳入 morphemes.json 並按照字串長度由長到短排序
  void initMorphemes(dynamic morphemeJsonData) {
    Set<String> morphemeSet = {};

    Map<String, dynamic> data = (morphemeJsonData is String)
        ? jsonDecode(morphemeJsonData)
        : morphemeJsonData;

    // 解析包含 prefix, root, suffix 等結構的 morphemes.json
    data.forEach((key, value) {
      if (value is Map) {
        // 解析帶有 forms 或形態變體的欄位
        if (value.containsKey('forms') && value['forms'] is List) {
          for (var item in value['forms']) {
            if (item is Map && item.containsKey('form')) {
              morphemeSet.add(item['form'].toString().toLowerCase());
            }
          }
        }
      }
    });

    // 關鍵策略: 長度越長的字組排越前面 (優先匹配長字組)
    morphemes = morphemeSet.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
  }

  /// 將單字切分為語素字組或單個字元 (Tokens)
  List<String> tokenizeWord(String word) {
    List<String> tokens = [];
    int idx = 0;
    String cleanWord = word.toLowerCase();

    while (idx < cleanWord.length) {
      bool matched = false;

      // 嘗試從當前位置匹配 morphemes
      for (String m in morphemes) {
        if (cleanWord.startsWith(m, idx)) {
          tokens.add(m);
          idx += m.length; // 移動索引
          matched = true;
          break;
        }
      }

      // 若所有 morphemes 都沒匹配成功，退回使用單個字元
      if (!matched) {
        tokens.add(cleanWord[idx]);
        idx++;
      }
    }

    return tokens;
  }

  double minUsedCount = 77;

  double maxEndRatioForStart = 0.2;

  final Set<String> forbiddenStartTokens = {
    // 經典字尾
    "ness", "ist", "ista", "ism", "ize", "ise", "ous", "ate", "ion", "ish",
    "ee", "oo", "asm", "tial", "ean", "wards", "tomy", "sophy", "logi",
    "trophy", "vore", "vour", "phile", "ata", "ute", "tuit", "ence", "stanc",
    "er", "ie", "az", "tm", "z", "xi", "x",
  };

  /// 分析文本，輸出轉移頻率與末尾統計表格
  AnalysisResult analyzeText(String text) {
    // 1. 先計算原始轉移頻率
    Map<String, Map<String, int>> originData = analyzeTextForOriginData(text);

    // 2. 轉換為指定格式 data (排序 + 累加門檻)
    final Map<String, TokenSamplingData> processedData = {};
    final processedOriginData = createProcessedOriginData(processedData);

    originData.forEach((String token, Map<String, int> transitions) {
      if (token == '[START]') return;
      processedOriginData(token, transitions);
    });

    // 3. 篩選並建立 [START] 節點
    Map<String, int> startTransitions = {};
    final Map<String, int> rawStartData = originData['[START]']!;

    rawStartData.forEach((token, count) {
      // 檢查 1：是否在黑名單中
      if (forbiddenStartTokens.contains(token)) return;

      // 檢查 2：計算該 token 的 [END] 比例
      final tokenTransitions = processedData[token];
      if (tokenTransitions != null) {
        int endIdx = tokenTransitions.targets.indexOf('[END]');
        if (endIdx != -1) {
          // 若在 index 0 則直接取 thresholds[0]，否則用當前門檻減去前一項門檻
          int endCount = endIdx == 0
              ? tokenTransitions.thresholds[0]
              : tokenTransitions.thresholds[endIdx] -
                    tokenTransitions.thresholds[endIdx - 1];

          double endRatio = endCount / tokenTransitions.total;

          // 如果 [END] 比例高於設定值，則排除
          if (endRatio > maxEndRatioForStart) {
            return;
          }
        }
      }

      startTransitions[token] = count;
    });

    // 更新原本的 [START] 數據為過濾後的數據
    // 萬一全部被過濾光，保留原本數據避免崩潰
    startTransitions = startTransitions.isNotEmpty
        ? startTransitions
        : rawStartData;

    processedOriginData('[START]', startTransitions);

    return AnalysisResult(originData: originData, data: processedData);
  }

  void Function(String token, Map<String, int> transitions)
  createProcessedOriginData(Map<String, TokenSamplingData> processedData) =>
      (String token, Map<String, int> transitions) {
        // 依照頻率「由小到大」排序
        var sortedEntries = transitions.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));

        List<String> targets = [];
        List<int> thresholds = [];
        int currentSum = 0;

        for (var entry in sortedEntries) {
          currentSum += entry.value;
          targets.add(entry.key);
          thresholds.add(currentSum);
        }

        if (currentSum < minUsedCount) return;

        processedData[token] = TokenSamplingData(
          total: currentSum,
          targets: targets,
          thresholds: thresholds,
        );
      };

  Map<String, Map<String, int>> analyzeTextForOriginData(String text) {
    // 轉移機率計數器
    Map<String, Map<String, int>> transitionTable = {};

    // 清理文本：只保留字母與空白，轉為小寫
    RegExp exp = RegExp(r'[a-zA-Z]+');
    Iterable<RegExpMatch> matches = exp.allMatches(text);

    for (Match match in matches) {
      String word = match.group(0)!;
      if (word.isEmpty) continue;

      List<String> tokens = tokenizeWord(word);
      if (tokens.isEmpty) continue;

      // 1. 紀錄 [START] 轉移至單字第一個 Token 的頻率
      String firstToken = tokens[0];
      transitionTable.putIfAbsent('[START]', () => {});
      transitionTable['[START]']![firstToken] =
          (transitionTable['[START]']![firstToken] ?? 0) + 1;

      // 2. 紀錄 Token 之間的轉移與末尾 [END]
      for (int idx = 0; idx < tokens.length; idx++) {
        String currentToken = tokens[idx];

        transitionTable.putIfAbsent(currentToken, () => {});

        if (idx == tokens.length - 1) {
          // 如果是單字末尾，累加 [END] 頻率
          transitionTable[currentToken]!['[END]'] =
              (transitionTable[currentToken]!['[END]'] ?? 0) + 1;
        } else {
          // 累加接續字詞/字元頻率
          String nextToken = tokens[idx + 1];
          transitionTable[currentToken]![nextToken] =
              (transitionTable[currentToken]![nextToken] ?? 0) + 1;
        }
      }
    }

    return transitionTable;
  }
}

/// 搭配「由後往前判斷」的抽籤函式範例
String drawNextTokenFromProcessed(TokenSamplingData nodeData, int randomValue) {
  List<String> targets = List<String>.from(nodeData.targets);
  List<int> thresholds = List<int>.from(nodeData.thresholds);

  // 由後往前搜尋：第一個大於等於 threshold 的位置
  for (int idx = thresholds.length - 1; idx >= 0; idx--) {
    if (randomValue >= thresholds[idx]) {
      return targets[idx + 1];
    }
  }

  // 若小於第一個門檻，則直接回傳第一個 targets (頻率最小的那項)
  return targets[0];
}

/// 從指定起始 token 開始抽籤生成單字，直到抽到 '[END]' 為止
///
/// [startToken] 起始的字組/字元 (例如: "trans")
/// [samplingDataMap] 分析資料集的 data 欄位 (即 AnalysisResult.data)
/// [rng] 隨機數產生器
/// [maxTokens] 安全上限，防止出現無限循環 (預設最多生成 50 個 token)
String generateWordUntilEnd({
  required String startToken,
  required Map<String, TokenSamplingData> samplingDataMap,
  Random? rng,
  int maxTokens = 50,
}) {
  final random = rng ?? Random();
  StringBuffer wordBuffer = StringBuffer(startToken);
  String currentToken = startToken;

  // print('letter -1: $currentToken');
  for (int step = 0; step < maxTokens; step++) {
    // 1. 檢查目前 token 是否在 Sampling Data 中
    final nodeData = samplingDataMap[currentToken];

    // 如果沒有後續轉移資料，直接中斷
    if (nodeData == null || nodeData.total <= 0) {
      break;
    }

    // 2. 產生 0 ~ (total - 1) 的隨機數
    int randomValue = random.nextInt(nodeData.total);

    // 3. 呼叫單次抽籤
    String nextToken = drawNextTokenFromProcessed(nodeData, randomValue);

    // 4. 若抽到 '[END]' 則完成單字生成並終止迴圈
    if (nextToken == '[END]') {
      if (wordBuffer.length > 3)
        break;
      else
        continue;
    }

    // 5. 拼接到單字中，並將下一個 token 設為當前 token 繼續推進
    wordBuffer.write(nextToken);
    currentToken = nextToken;
    // print('letter $step: $currentToken');
  }

  return wordBuffer.toString();
}
