class DictionaryEntry {
  final int id;
  final String word;
  final String partOfSpeech;
  final String homonymNumber;
  final List<DictionarySense> senses;

  DictionaryEntry({
    required this.id,
    required this.word,
    required this.partOfSpeech,
    required this.homonymNumber,
    List<DictionarySense>? senses,
  }) : senses = senses ?? [];
}

class DictionarySense {
  final int order;
  final String definition;
  final List<String> examples;

  const DictionarySense({
    required this.order,
    required this.definition,
    required this.examples,
  });
}
