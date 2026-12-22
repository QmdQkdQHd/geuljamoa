import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/dictionary_entry.dart';

class DbHelper {
  static Database? _database;
  static const int _targetDbVersion = 4;
  static final Set<String> _wordSetCache = {};

  static Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// 💡 상세 진단 로그가 포함된 DB 초기화
  static Future<void> init() async {
    print("🔄 [DB_DEBUG] DbHelper.init() 시작...");
    try {
      final db = await database;
      _wordSetCache.clear();

      List<Map<String, dynamic>> records =
          await db.query('words', columns: ['word']);
      print("📊 [DB_DEBUG] DB 'words' 테이블 레코드 수: ${records.length}개");

      for (var row in records) {
        String? w = row['word'] as String?;
        if (w != null && w.trim().isNotEmpty) {
          _wordSetCache.add(w.trim());
        }
      }

      print("✅ [DB_DEBUG] 메모리 캐시 로드 성공! 총 단어 수: ${_wordSetCache.length}개");

      if (_wordSetCache.isEmpty) {
        print("⚠️ [DB_DEBUG] 단어가 0개입니다. DB 강제 재설치를 시도합니다.");
        await forceReinstall();
      }
    } catch (e, stacktrace) {
      print("❌ [DB_DEBUG] init() 중 에러 발생: $e");
      print(stacktrace);
      await forceReinstall();
    }
  }

  /// 💡 에셋 파일 강제 재복사 로직
  static Future<void> forceReinstall() async {
    print("🧹 [DB_DEBUG] 기존 DB 파일 삭제 및 assets 복사 시작...");
    try {
      var databasesPath = await getDatabasesPath();
      var path = join(databasesPath, "korean_dictionary.db");

      if (_database != null && _database!.isOpen) {
        await _database!.close();
        _database = null;
      }

      var file = File(path);
      if (await file.exists()) {
        await file.delete();
        print("🗑️ [DB_DEBUG] 기존 DB 파일 삭제 완료: $path");
      }

      await Directory(dirname(path)).create(recursive: true);

      // Assets에서 대용량 바이트 읽어오기
      ByteData data = await rootBundle.load("assets/korean_dictionary.db");
      List<int> bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(path).writeAsBytes(bytes, flush: true);
      print(
          "📦 [DB_DEBUG] assets/korean_dictionary.db -> 폰 내부 복사 완료! (${bytes.length} bytes)");

      _database = await openDatabase(path);
      await _database!.setVersion(_targetDbVersion);

      List<Map<String, dynamic>> records =
          await _database!.query('words', columns: ['word']);
      _wordSetCache.clear();
      for (var row in records) {
        String? w = row['word'] as String?;
        if (w != null && w.trim().isNotEmpty) {
          _wordSetCache.add(w.trim());
        }
      }
      print("🎉 [DB_DEBUG] 강제 재설치 후 최종 로드 단어 수: ${_wordSetCache.length}개");
    } catch (e) {
      print("❌ [DB_DEBUG] forceReinstall 실패: $e");
    }
  }

  static Future<Database> _initDatabase() async {
    var databasesPath = await getDatabasesPath();
    var path = join(databasesPath, "korean_dictionary.db");

    var exists = await databaseExists(path);
    print("📁 [DB_DEBUG] DB 파일 존재 여부 ($path): $exists");

    bool needCopy = !exists;

    if (exists) {
      try {
        var tempDb = await openDatabase(path);
        int currentVersion = await tempDb.getVersion();
        await tempDb.close();
        print(
            "📌 [DB_DEBUG] 현재 DB 버전: $currentVersion (목표 버전: $_targetDbVersion)");

        if (currentVersion < _targetDbVersion) {
          await deleteDatabase(path);
          needCopy = true;
        }
      } catch (e) {
        print("⚠️ [DB_DEBUG] 기존 DB 버전 확인 실패: $e");
        needCopy = true;
      }
    }

    if (needCopy) {
      print("📥 [DB_DEBUG] assets/korean_dictionary.db 복사 수행 중...");
      try {
        await Directory(dirname(path)).create(recursive: true);
      } catch (_) {}

      ByteData data = await rootBundle.load("assets/korean_dictionary.db");
      List<int> bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(path).writeAsBytes(bytes, flush: true);
      print("📦 [DB_DEBUG] 복사 완료! 파일 크기: ${bytes.length} bytes");

      var updatedDb = await openDatabase(path);
      await updatedDb.setVersion(_targetDbVersion);
      await updatedDb.close();
    }

    return await openDatabase(path);
  }

  static Future<bool> isWordValid(String word) async {
    String cleanWord = word.trim();
    if (cleanWord.length < 2) return false;

    if (_wordSetCache.isNotEmpty) {
      return _wordSetCache.contains(cleanWord);
    }

    try {
      final db = await database;
      List<Map<String, dynamic>> maps = await db.query(
        'words',
        where: 'TRIM(word) = ?',
        whereArgs: [cleanWord],
      );
      return maps.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  static Future<List<DictionaryEntry>> searchDictionary(
    String query, {
    int limit = 30,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final escapedQuery = cleanQuery
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final db = await database;
    final rows = await db.rawQuery(
      r'''
      SELECT
        w.id AS word_id,
        w.word,
        w.part_of_speech,
        w.homonym_number,
        s.id AS sense_id,
        s.sense_order,
        s.definition,
        s.examples
      FROM words AS w
      LEFT JOIN senses AS s ON s.word_id = w.id
      WHERE w.id IN (
        SELECT id
        FROM words
        WHERE word LIKE ? ESCAPE '\'
        ORDER BY CASE WHEN word = ? THEN 0 ELSE 1 END,
                 word, part_of_speech, homonym_number
        LIMIT ?
      )
      ORDER BY w.word, w.part_of_speech, w.homonym_number, s.sense_order
      ''',
      ['$escapedQuery%', cleanQuery, limit.clamp(1, 50)],
    );

    final entriesById = <int, DictionaryEntry>{};
    final sensesById = <int, DictionarySense>{};
    for (final row in rows) {
      final wordId = row['word_id'] as int;
      final entry = entriesById.putIfAbsent(
        wordId,
        () => DictionaryEntry(
          id: wordId,
          word: row['word'] as String,
          partOfSpeech: row['part_of_speech'] as String,
          homonymNumber: row['homonym_number'] as String,
        ),
      );

      final senseId = row['sense_id'] as int?;
      if (senseId == null || sensesById.containsKey(senseId)) continue;

      final decodedExamples = jsonDecode(row['examples'] as String) as List;
      final sense = DictionarySense(
        order: row['sense_order'] as int,
        definition: row['definition'] as String,
        examples: decodedExamples.cast<String>(),
      );
      sensesById[senseId] = sense;
      entry.senses.add(sense);
    }

    return entriesById.values.toList();
  }
}
