import 'package:flutter/material.dart';
import '../models/ai_difficulty.dart';
import '../services/db_helper.dart';
import '../services/score_manager.dart';
import '../services/settings_manager.dart';
import '../widgets/settings_dialog.dart';
import 'game_screen.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/tutorial_dialog.dart';
import '../theme/game_palette.dart';

enum _LearningChoice { rules, tutorial }

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  int _aiCount = 1;
  AiDifficulty _selectedDifficulty = AiDifficulty.medium;
  bool _isDbLoading = true;
  Map<AiDifficulty, int> _highScores = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await DbHelper.init();
    await SettingsManager.loadSettings(); // 💡 설정값(글자크기/고대비) 불러오기
    await _loadHighScores();
    if (mounted) {
      setState(() {
        _isDbLoading = false;
      });
    }
  }

  Future<void> _loadHighScores() async {
    Map<AiDifficulty, int> scores = {};
    for (var diff in AiDifficulty.values) {
      scores[diff] = await ScoreManager.getHighScore(diff);
    }
    if (mounted) {
      setState(() {
        _highScores = scores;
      });
    }
  }

  void _decrementAiCount() {
    if (_aiCount > 1) setState(() => _aiCount--);
  }

  void _incrementAiCount() {
    if (_aiCount < 4) setState(() => _aiCount++);
  }

  /// 💡 설정(⚙️) 팝업 열기
  void _openSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => SettingsDialog(
        onSettingsChanged: () {
          setState(() {}); // 설정 변경 시 화면 즉시 갱신
        },
      ),
    );
  }

  /// 💡 AI 난이도 안내 팝업창
  void _showDifficultyInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.psychology, color: GamePalette.felt),
            SizedBox(width: 8),
            Text("🧠 AI 난이도 안내", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DifficultyItem(
                title: "🌱 쉬움",
                desc: "타일 쪼개기(해체)를 하지 않으며, 짧고 쉬운 단어 위주로 천천히 플레이합니다.",
              ),
              Divider(height: 16),
              _DifficultyItem(
                title: "🌿 보통",
                desc: "기본적인 단어를 맞추며, 필요할 때 단어를 쪼개어 조합합니다.",
              ),
              Divider(height: 16),
              _DifficultyItem(
                title: "🔥 어려움",
                desc: "바닥 단어를 적극적으로 해체하며 자신의 손패를 가장 빨리 털어냅니다.",
              ),
              Divider(height: 16),
              _DifficultyItem(
                title: "👑 매우 어려움",
                desc: "모든 수를 정밀하게 계산하여 가장 높은 점수를 주는 단어를 만들어냅니다.",
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: GamePalette.felt,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("확인",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Future<void> _showLearningChoices() async {
    final choice = await showDialog<_LearningChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("무엇을 해볼까요?"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () =>
                    Navigator.pop(dialogContext, _LearningChoice.rules),
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text("게임 방법 보기"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  backgroundColor: GamePalette.felt,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pop(dialogContext, _LearningChoice.tutorial),
                icon: const Icon(Icons.touch_app_outlined),
                label: const Text("따라 하기 튜토리얼"),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 56),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("닫기"),
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;
    showDialog(
      context: context,
      builder: (context) => choice == _LearningChoice.rules
          ? const HowToPlayDialog()
          : const TutorialDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    int currentHighScore = _highScores[_selectedDifficulty] ?? 0;
    String currentStars = ScoreManager.getStarsDisplay(currentHighScore);

    return Scaffold(
      backgroundColor: GamePalette.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Spacer(flex: 2),

                            // 메인 타이틀
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: GamePalette.felt,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    "글자모아",
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    "자모를 모아 단어를 만드는 한글 놀이",
                                    style: TextStyle(
                                        fontSize: 15,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 16),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _buildMiniTile("ㅎ", Colors.blue.shade100,
                                          Colors.blue.shade900),
                                      _buildMiniTile("ㅏ", Colors.amber.shade100,
                                          Colors.brown.shade800),
                                      _buildMiniTile("ㄴ", Colors.blue.shade100,
                                          Colors.blue.shade900),
                                      _buildMiniTile("ㄱ", Colors.blue.shade100,
                                          Colors.blue.shade900),
                                      _buildMiniTile("ㅡ", Colors.amber.shade100,
                                          Colors.brown.shade800),
                                      _buildMiniTile("ㄹ", Colors.blue.shade100,
                                          Colors.blue.shade900),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(flex: 1),

                            // AI 인원 선택
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.smart_toy,
                                          color: GamePalette.felt, size: 24),
                                      SizedBox(width: 8),
                                      Text("상대 AI 인원",
                                          style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: GamePalette.ink)),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: _aiCount > 1
                                            ? _decrementAiCount
                                            : null,
                                        icon: const Icon(
                                            Icons.remove_circle_outline),
                                        color: GamePalette.felt,
                                        disabledColor: Colors.grey.shade300,
                                        iconSize: 32,
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0),
                                        child: Text("$_aiCount명",
                                            style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: GamePalette.felt)),
                                      ),
                                      IconButton(
                                        onPressed: _aiCount < 4
                                            ? _incrementAiCount
                                            : null,
                                        icon: const Icon(
                                            Icons.add_circle_outline),
                                        color: GamePalette.felt,
                                        disabledColor: Colors.grey.shade300,
                                        iconSize: 32,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20),
                              child: Divider(
                                height: 12,
                                color: GamePalette.line,
                              ),
                            ),

                            // 난이도 및 최고 기록
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              child: Column(
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.psychology,
                                              color: GamePalette.felt,
                                              size: 24),
                                          const SizedBox(width: 8),
                                          const Text("AI 난이도",
                                              style: TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                  color: GamePalette.ink)),
                                          const SizedBox(width: 4),
                                          InkWell(
                                            onTap: () =>
                                                _showDifficultyInfoDialog(
                                                    context),
                                            borderRadius: BorderRadius.all(
                                                const Radius.circular(12)),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(4.0),
                                              child: const Icon(
                                                Icons.info_outline,
                                                size: 20,
                                                color: GamePalette.felt,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      DropdownButton<AiDifficulty>(
                                        value: _selectedDifficulty,
                                        underline: const SizedBox(),
                                        items: AiDifficulty.values.map((diff) {
                                          int score = _highScores[diff] ?? 0;
                                          String stars =
                                              ScoreManager.getStarsDisplay(
                                                  score);
                                          return DropdownMenuItem(
                                            value: diff,
                                            child: Text("${diff.label}  $stars",
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15)),
                                          );
                                        }).toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() =>
                                                _selectedDifficulty = val);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: GamePalette.playerTurn,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: GamePalette.line,
                                      ),
                                    ),
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        Text("최고 기록: $currentHighScore점",
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: GamePalette.ink)),
                                        Text("달성 보상: $currentStars",
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: GamePalette.felt)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(flex: 1),

                            // 게임 시작 및 안내 버튼
                            Column(
                              children: [
                                ElevatedButton(
                                  onPressed: _isDbLoading
                                      ? null
                                      : () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => GameScreen(
                                                aiCount: _aiCount,
                                                difficulty: _selectedDifficulty,
                                              ),
                                            ),
                                          );
                                          _loadHighScores();
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: GamePalette.felt,
                                    foregroundColor: Colors.white,
                                    minimumSize:
                                        const Size(double.infinity, 56),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                    elevation: 3,
                                  ),
                                  child: _isDbLoading
                                      ? const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        color: Colors.white,
                                                        strokeWidth: 2)),
                                            SizedBox(width: 12),
                                            Text("사전 준비 중...",
                                                style: TextStyle(
                                                    fontSize: 17,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ],
                                        )
                                      : Text("🎮 게임 시작하기 ($_aiCount인 AI 대전)",
                                          style: const TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: _showLearningChoices,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: GamePalette.felt,
                                    side: const BorderSide(
                                        color: GamePalette.felt, width: 1.5),
                                    minimumSize:
                                        const Size(double.infinity, 50),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  child: const Text("📖 게임방법 & 튜토리얼",
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),

                            const Spacer(flex: 2),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 스크롤 콘텐츠 위에 두어 설정 버튼 터치를 보장합니다.
            Positioned(
              top: 8,
              right: 12,
              child: IconButton(
                icon: const Icon(Icons.settings,
                    size: 30, color: GamePalette.felt),
                onPressed: _openSettingsDialog,
                tooltip: "화면 및 접근성 설정",
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniTile(String letter, Color bgColor, Color textColor) {
    return Container(
      width: 36,
      height: 42,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(1, 1))
        ],
      ),
      child: Center(
        child: Text(letter,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
      ),
    );
  }
}

class _DifficultyItem extends StatelessWidget {
  final String title;
  final String desc;

  const _DifficultyItem({required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: GamePalette.felt)),
        const SizedBox(height: 4),
        Text(desc,
            style: const TextStyle(
                fontSize: 14, color: Colors.black87, height: 1.3)),
      ],
    );
  }
}
