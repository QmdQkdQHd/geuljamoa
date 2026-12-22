import 'dart:async';
import 'package:flutter/material.dart';
import '../models/dictionary_entry.dart';
import '../services/db_helper.dart';
import '../services/settings_manager.dart';
import '../theme/game_palette.dart';

class DictionaryDialog extends StatefulWidget {
  const DictionaryDialog({super.key});

  @override
  State<DictionaryDialog> createState() => _DictionaryDialogState();
}

class _DictionaryDialogState extends State<DictionaryDialog> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _resultsScrollController = ScrollController();
  Timer? _debounce;
  int _searchRequest = 0;
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _errorMessage;
  List<DictionaryEntry> _results = [];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final request = ++_searchRequest;
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _isLoading = false;
        _hasSearched = false;
        _errorMessage = null;
        _results = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _errorMessage = null;
    });
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _runSearch(query, request);
    });
  }

  Future<void> _searchImmediately() async {
    FocusScope.of(context).unfocus();
    _debounce?.cancel();
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    final request = ++_searchRequest;
    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _errorMessage = null;
    });
    await _runSearch(query, request);
  }

  Future<void> _runSearch(String query, int request) async {
    try {
      final results = await DbHelper.searchDictionary(query, limit: 25);
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _results = results;
        _isLoading = false;
      });
      if (_resultsScrollController.hasClients) {
        _resultsScrollController.jumpTo(0);
      }
    } catch (_) {
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _results = [];
        _isLoading = false;
        _errorMessage = "사전을 불러오지 못했습니다. 잠시 후 다시 검색해 주세요.";
      });
    }
  }

  void _clearQuery() {
    _controller.clear();
    _onQueryChanged("");
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;
    final screenSize = MediaQuery.sizeOf(context);
    final dialogHeight =
        screenSize.height < 700 ? screenSize.height * 0.78 : 620.0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: screenSize.width < 600 ? screenSize.width * 0.92 : 560,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.menu_book_outlined,
                      color: GamePalette.felt, size: 28),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      "글자모아 사전",
                      style: TextStyle(
                        color: GamePalette.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: "사전 닫기",
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: (_) => _searchImmediately(),
                      decoration: InputDecoration(
                        labelText: "단어 검색",
                        hintText: "예: 나무",
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: settings.isHighContrast
                            ? Colors.white
                            : Colors.grey.shade50,
                        suffixIcon: _controller.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: _clearQuery,
                                icon: const Icon(Icons.clear),
                                tooltip: "검색어 지우기",
                              ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: () {
                        _searchImmediately();
                      },
                      icon: const Icon(Icons.search),
                      label: const Text("검색"),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(96, 56),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_isLoading) const LinearProgressIndicator(minHeight: 3),
              Expanded(
                child: _buildResults(settings.isHighContrast),
              ),
              Divider(
                height: 20,
                color: settings.isHighContrast
                    ? Colors.black
                    : Colors.grey.shade300,
              ),
              Text(
                "출처: 국립국어원 한국어기초사전 · CC BY-SA 2.0 대한민국\n"
                "뜻풀이와 예문을 검색용으로 추출·가공했습니다.\n"
                "creativecommons.org/licenses/by-sa/2.0/kr/",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  color: settings.isHighContrast
                      ? Colors.black
                      : Colors.grey.shade800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(bool isHighContrast) {
    if (_errorMessage != null) {
      return Center(
        child: Text(_errorMessage!, textAlign: TextAlign.center),
      );
    }
    if (!_hasSearched) {
      return const Center(
        child: Text(
          "단어를 입력하면 뜻과 예문을 찾아드립니다.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      );
    }
    if (_isLoading && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) {
      return const Center(
        child: Text(
          "검색 결과가 없습니다.\n다른 단어로 검색해 보세요.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return Scrollbar(
      controller: _resultsScrollController,
      thumbVisibility: true,
      child: ListView.separated(
        controller: _resultsScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _results.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final entry = _results[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isHighContrast ? Colors.white : GamePalette.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isHighContrast ? Colors.black : GamePalette.line,
                width: isHighContrast ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        entry.word,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (entry.partOfSpeech.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isHighContrast ? Colors.white : Colors.white,
                          border: Border.all(
                            color: isHighContrast
                                ? Colors.black
                                : GamePalette.line,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          entry.partOfSpeech,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                if (entry.senses.isEmpty)
                  const Text("뜻풀이 정보가 없습니다.")
                else
                  ...entry.senses.map(
                    (sense) => Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${sense.order}. ${sense.definition}",
                            style: const TextStyle(fontSize: 17, height: 1.4),
                          ),
                          for (final example in sense.examples)
                            Padding(
                              padding: const EdgeInsets.only(left: 14, top: 6),
                              child: Text(
                                "예) $example",
                                style: TextStyle(
                                  fontSize: 15,
                                  color: isHighContrast
                                      ? Colors.black
                                      : Colors.grey.shade800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
