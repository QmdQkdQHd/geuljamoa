import 'package:flutter/material.dart';
import '../theme/game_palette.dart';

class HowToPlayDialog extends StatefulWidget {
  const HowToPlayDialog({super.key});

  @override
  State<HowToPlayDialog> createState() => _HowToPlayDialogState();
}

class _HowToPlayDialogState extends State<HowToPlayDialog> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 6;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 600),
        padding:
            const EdgeInsets.fromLTRB(20, 16, 12, 20), // 💡 우상단 X버튼 터치 영역 확보
        child: Column(
          children: [
            // 💡 1. 상단 헤더 (타이틀, 페이지 카운터, X 닫기 버튼)
            Row(
              children: [
                const Icon(Icons.menu_book_rounded,
                    color: GamePalette.felt, size: 26),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    "게임 방법",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 19,
                      color: GamePalette.ink,
                    ),
                  ),
                ),
                Semantics(
                  label: "${_currentPage + 1} / $_totalPages 페이지",
                  child: Text(
                    "${_currentPage + 1}/$_totalPages",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: GamePalette.felt,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close_rounded,
                      color: GamePalette.ink, size: 26),
                  tooltip: "닫기",
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 💡 2. 슬라이드 콘텐츠 영역 (6개 페이지)
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildPage1Goal(),
                  _buildPage2HangulCombine(),
                  _buildPage3TurnSteps(),
                  _buildPage4Unpack(),
                  _buildPage5Tools(),
                  _buildPage6Rewards(),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 💡 3. 하단 페이지 점(Dot) 인디케이터
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _totalPages,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentPage == index ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? GamePalette.felt
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 💡 4. 하단 이전 / 다음 / 닫기 버튼
            Row(
              children: [
                if (_currentPage > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousPage,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GamePalette.felt,
                        side: const BorderSide(
                            color: GamePalette.felt, width: 1.5),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("이전",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("창 닫기",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _currentPage == _totalPages - 1
                        ? () => Navigator.pop(context)
                        : _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GamePalette.felt,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: Text(
                      _currentPage == _totalPages - 1
                          ? "알겠습니다! (닫기)"
                          : "다음으로 ➔",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 1페이지: 게임의 목표
  // ---------------------------------------------------------------------------
  Widget _buildPage1Goal() {
    return _buildCardWrapper(
      title: "1. 🎯 게임의 목표",
      color: GamePalette.felt,
      child: Column(
        children: [
          const Text(
            "자음과 모음 타일을 합쳐 단어를 만들어 내려놓고,\n내 손패를 가장 먼저 털어내면 승리합니다!",
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                height: 1.4,
                color: GamePalette.ink),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildMiniTile(
                  "ㅎ", Colors.blue.shade100, Colors.blue.shade900, "자음(파랑)"),
              const Text("+",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              _buildMiniTile(
                  "ㅏ", Colors.amber.shade100, Colors.brown.shade800, "모음(노랑)"),
              const Text("+",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              _buildMiniTile(
                  "ㄴ", Colors.blue.shade100, Colors.blue.shade900, "자음(파랑)"),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GamePalette.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              "💡 국어사전에 등재된 2글자 이상의 올바른 단어만 바닥에 내려놓을 수 있습니다.",
              style: TextStyle(
                  fontSize: 13,
                  color: GamePalette.ink,
                  fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 2페이지: 쌍자음 & 복합모음 조합법
  // ---------------------------------------------------------------------------
  Widget _buildPage2HangulCombine() {
    return _buildCardWrapper(
      title: "2. 🔤 쌍자음 & 모음 조합법",
      color: GamePalette.felt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: GamePalette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              "💡 기본 타일을 이어 붙이면 쌍자음, 이중모음, 겹받침이 완성됩니다!\n예) 닭장 = ㄷ ㅏ ㄹ ㄱ ㅈ ㅏ ㅇ",
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: GamePalette.ink),
            ),
          ),
          const SizedBox(height: 14),

          // 1) 쌍자음 조합
          const Text("1) 쌍자음 (같은 자음 2개 결합)",
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: GamePalette.ink)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              _buildMiniTile(
                  "ㄱ", Colors.blue.shade100, Colors.blue.shade900, "기역"),
              const Text("+",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              _buildMiniTile(
                  "ㄱ", Colors.blue.shade100, Colors.blue.shade900, "기역"),
              const Text("➔",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: GamePalette.accent)),
              _buildMiniTile(
                  "ㄲ", GamePalette.surfaceAlt, GamePalette.ink, "쌍기역"),
            ],
          ),

          const SizedBox(height: 16),

          // 2) 이중모음 조합
          const Text("2) 이중/복합 모음 (모음 2개 결합)",
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: GamePalette.ink)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              _buildMiniTile(
                  "ㅗ", Colors.amber.shade100, Colors.brown.shade800, "오"),
              const Text("+",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              _buildMiniTile(
                  "ㅏ", Colors.amber.shade100, Colors.brown.shade800, "아"),
              const Text("➔",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: GamePalette.accent)),
              _buildMiniTile("ㅘ", GamePalette.surfaceAlt, GamePalette.ink, "와"),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              _buildMiniTile(
                  "ㅡ", Colors.amber.shade100, Colors.brown.shade800, "으"),
              const Text("+",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              _buildMiniTile(
                  "ㅣ", Colors.amber.shade100, Colors.brown.shade800, "이"),
              const Text("➔",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: GamePalette.accent)),
              _buildMiniTile("ㅢ", GamePalette.surfaceAlt, GamePalette.ink, "의"),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 3페이지: 내 턴 조작 3단계
  // ---------------------------------------------------------------------------
  Widget _buildPage3TurnSteps() {
    return _buildCardWrapper(
      title: "3. 🎮 내 턴 조작 방법",
      color: GamePalette.felt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepRow("1", "타일 선택", "손패나 바닥 단어를 터치하여 [🛠️ 임시 작업대]로 모읍니다."),
          const SizedBox(height: 12),
          _buildStepRow("2", "바닥 등록", "작업대에서 2글자 이상 모이면 [바닥에 놓기]를 누릅니다."),
          const SizedBox(height: 12),
          _buildStepRow(
            "3",
            "턴 완료",
            "작업대가 비어 있고, 내 손패 타일을 최소 1개 이상 사용했는지 확인한 뒤 [턴 완료]를 누릅니다.",
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 4페이지: 바닥 단어 쪼개기
  // ---------------------------------------------------------------------------
  Widget _buildPage4Unpack() {
    return _buildCardWrapper(
      title: "4. 🔀 바닥 단어 쪼개기 (Unpack)",
      color: GamePalette.accent,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GamePalette.accentSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: GamePalette.accent),
            ),
            child: const Row(
              children: [
                Icon(Icons.call_split, color: GamePalette.accent, size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "바닥에 이미 놓인 단어를 쪼개어 내 타일과 재조합할 수 있습니다!",
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: GamePalette.accent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            "• 바닥 단어 옆의 [해체] 버튼을 눌러 작업대로 가져옵니다.\n• 내 손패 타일과 결합하여 완전히 새로운 단어로 재구성합니다.\n• 쪼개기에 성공하면 보너스 점수(+5점)를 받습니다!",
            style: TextStyle(fontSize: 13, height: 1.45, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 5페이지: 특수 기능 활용
  // ---------------------------------------------------------------------------
  Widget _buildPage5Tools() {
    return _buildCardWrapper(
      title: "5. 🃏 특수 기능 활용하기",
      color: GamePalette.felt,
      child: Column(
        children: [
          _buildToolTile("💡 힌트", "막힐 때 조합 가능한 단어를 추천받습니다.", GamePalette.hint),
          const SizedBox(height: 8),
          _buildToolTile("🗑️ 패 버리기", "손패를 선택해 새 타일로 교체합니다. (게임당 최대 2회)",
              GamePalette.accent),
          const SizedBox(height: 8),
          _buildToolTile(
              "🔄 원복 버튼", "실수했을 때 이번 턴 조작을 턴 시작 전으로 되돌립니다.", GamePalette.felt),
          const SizedBox(height: 8),
          _buildToolTile("➕ 자음 뽑기, 모음 뽑기", "내놓을 단어가 없을 때 타일 1개를 뽑고 차례를 넘깁니다.",
              Colors.grey.shade700),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📄 6페이지: 별 보상 달성 기준
  // ---------------------------------------------------------------------------
  Widget _buildPage6Rewards() {
    return _buildCardWrapper(
      title: "6. ⭐ 별 보상 달성 기준",
      color: GamePalette.felt,
      child: Column(
        children: [
          const Text(
            "게임에서 높은 점수를 얻어 별 3개를 완성해보세요!",
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: GamePalette.ink),
          ),
          const SizedBox(height: 16),
          _buildRewardRow("⭐ 별 1개", "50점 이상 달성"),
          const SizedBox(height: 8),
          _buildRewardRow("⭐⭐ 별 2개", "100점 이상 달성"),
          const SizedBox(height: 8),
          _buildRewardRow("⭐⭐⭐ 별 3개", "200점 이상 완벽 달성!", isMax: true),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🛠️ 공통 UI 헬퍼 메소드들
  // ---------------------------------------------------------------------------
  Widget _buildCardWrapper(
      {required String title, required Color color, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 12),
          Expanded(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }

  Widget _buildMiniTile(
      String letter, Color bgColor, Color textColor, String label) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 42,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black12, blurRadius: 2, offset: Offset(1, 1))
            ],
          ),
          child: Center(
            child: Text(letter,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildStepRow(String step, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: GamePalette.felt,
          child: Text(step,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: GamePalette.felt)),
              const SizedBox(height: 2),
              Text(desc,
                  style: const TextStyle(
                      fontSize: 13, color: Colors.black87, height: 1.3)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToolTile(String name, String desc, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14, color: color)),
          const SizedBox(height: 4),
          Text(desc,
              style: const TextStyle(
                  fontSize: 12, color: Colors.black87, height: 1.3)),
        ],
      ),
    );
  }

  Widget _buildRewardRow(String starText, String desc, {bool isMax = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMax ? GamePalette.playerTurn : GamePalette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GamePalette.line),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(starText,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: GamePalette.ink)),
          Text(desc,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: GamePalette.muted)),
        ],
      ),
    );
  }
}
