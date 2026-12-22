import '../models/tile.dart';
import '../utils/hangul_assembler.dart';
import 'db_helper.dart';

class BoardEngine {
  List<List<Tile>> boardGroups = [];
  List<Tile> workingPool = [];

  List<List<Tile>> _boardSnapshot = [];
  List<Tile> _poolSnapshot = [];

  bool hasUnpackedThisTurn = false;

  void saveSnapshot() {
    _boardSnapshot = boardGroups
        .map((group) => group.map((t) => t.copyWith()).toList())
        .toList();
    _poolSnapshot = workingPool.map((t) => t.copyWith()).toList();
    hasUnpackedThisTurn = false;
  }

  bool restoreSnapshot() {
    boardGroups = _boardSnapshot
        .map((group) => group.map((t) => t.copyWith()).toList())
        .toList();
    workingPool = _poolSnapshot.map((t) => t.copyWith()).toList();
    hasUnpackedThisTurn = false;
    return true; // 💡 bool 반환값 추가로 에러 해결
  }

  void unpackGroup(int index) {
    if (index >= 0 && index < boardGroups.length) {
      List<Tile> removed = boardGroups.removeAt(index);
      workingPool.addAll(removed);
      hasUnpackedThisTurn = true;
    }
  }

  void unpackAllGroups() {
    for (var group in boardGroups) {
      workingPool.addAll(group);
    }
    boardGroups.clear();
    hasUnpackedThisTurn = true;
  }

  void setBoardGroups(List<List<Tile>> groups) {
    boardGroups = groups;
  }

  /// 💡 타일 목록을 한글 완성형 단어("도포")로 완성
  static String assembleWord(List<Tile> group) {
    List<String> rawJamos = group.map((t) => t.letter).toList();
    return HangulAssembler.assemble(rawJamos);
  }

  Future<String?> findInvalidWord() async {
    for (var group in boardGroups) {
      final word = assembleWord(group);
      if (word.length < 2) return word;
      if (!await DbHelper.isWordValid(word)) return word;
    }
    return null;
  }
}
