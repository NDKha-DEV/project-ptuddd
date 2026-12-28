/// Kỹ năng gắn với tài liệu B1 trong M2, khớp với `SkillType` của M4.
enum MaterialSkill {
  vocabulary,
  reading,
  listening,
  writing,
  speaking;

  String get key => name;

  String get labelVi {
    switch (this) {
      case MaterialSkill.vocabulary:
        return 'Từ vựng';
      case MaterialSkill.reading:
        return 'Đọc';
      case MaterialSkill.listening:
        return 'Nghe';
      case MaterialSkill.writing:
        return 'Viết';
      case MaterialSkill.speaking:
        return 'Nói';
    }
  }

  static MaterialSkill fromKey(String? key) {
    return MaterialSkill.values.firstWhere(
      (skill) => skill.name == key,
      orElse: () => MaterialSkill.reading,
    );
  }
}

/// Dạng nội dung chi tiết của một tài liệu M2.
enum MaterialKind {
  vocabulary,
  grammar,
  listening,
  writing,
  speaking;

  String get key => name;

  String get labelVi {
    switch (this) {
      case MaterialKind.vocabulary:
        return 'Bộ từ vựng';
      case MaterialKind.grammar:
        return 'Ngữ pháp';
      case MaterialKind.listening:
        return 'Chiến lược nghe';
      case MaterialKind.writing:
        return 'Hướng dẫn viết';
      case MaterialKind.speaking:
        return 'Hướng dẫn nói';
    }
  }

  static MaterialKind fromKey(String? key) {
    return MaterialKind.values.firstWhere(
      (kind) => kind.name == key,
      orElse: () => MaterialKind.grammar,
    );
  }
}

/// Một mục từ vựng B1 kèm phiên âm IPA, nghĩa tiếng Việt và câu ví dụ.
class VocabItem {
  const VocabItem({
    required this.id,
    required this.word,
    required this.partOfSpeech,
    required this.ipa,
    required this.meaningVi,
    required this.example,
    required this.exampleVi,
  });

  factory VocabItem.fromJson(Map<String, dynamic> json) {
    return VocabItem(
      id: json['id'] as String? ?? '',
      word: json['word'] as String? ?? '',
      partOfSpeech: json['partOfSpeech'] as String? ?? '',
      ipa: json['ipa'] as String? ?? '',
      meaningVi: json['meaningVi'] as String? ?? '',
      example: json['example'] as String? ?? '',
      exampleVi: json['exampleVi'] as String? ?? '',
    );
  }

  final String id;
  final String word;
  final String partOfSpeech;
  final String ipa;
  final String meaningVi;
  final String example;
  final String exampleVi;

  bool matchesQuery(String q) {
    return word.toLowerCase().contains(q) ||
        meaningVi.toLowerCase().contains(q) ||
        example.toLowerCase().contains(q);
  }
}

/// Ví dụ song ngữ dùng trong ngữ pháp và mẫu câu.
class PhraseItem {
  const PhraseItem({required this.sentence, required this.meaningVi});

  factory PhraseItem.fromJson(Map<String, dynamic> json) {
    return PhraseItem(
      sentence: json['sentence'] as String? ?? '',
      meaningVi: json['meaningVi'] as String? ?? '',
    );
  }

  final String sentence;
  final String meaningVi;
}

/// Cặp câu sai - đúng minh họa lỗi ngữ pháp B1 hay gặp.
class GrammarMistake {
  const GrammarMistake({
    required this.wrong,
    required this.correct,
    required this.noteVi,
  });

  factory GrammarMistake.fromJson(Map<String, dynamic> json) {
    return GrammarMistake(
      wrong: json['wrong'] as String? ?? '',
      correct: json['correct'] as String? ?? '',
      noteVi: json['noteVi'] as String? ?? '',
    );
  }

  final String wrong;
  final String correct;
  final String noteVi;
}

/// Một chủ điểm ngữ pháp (thì hoặc mệnh đề quan hệ).
class GrammarPoint {
  const GrammarPoint({
    required this.id,
    required this.title,
    required this.formula,
    required this.explanationVi,
    this.signalWords = const [],
    this.examples = const [],
    this.mistakes = const [],
  });

  factory GrammarPoint.fromJson(Map<String, dynamic> json) {
    return GrammarPoint(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      formula: json['formula'] as String? ?? '',
      explanationVi: json['explanationVi'] as String? ?? '',
      signalWords: List<String>.from(json['signalWords'] as List? ?? const []),
      examples: (json['examples'] as List? ?? const [])
          .map((e) => PhraseItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      mistakes: (json['mistakes'] as List? ?? const [])
          .map(
            (e) => GrammarMistake.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }

  final String id;
  final String title;
  final String formula;
  final String explanationVi;
  final List<String> signalWords;
  final List<PhraseItem> examples;
  final List<GrammarMistake> mistakes;
}

/// Ví dụ bẫy thông tin thường gặp trong bài Nghe B1.
class ListeningTrapExample {
  const ListeningTrapExample({
    required this.label,
    required this.snippet,
    required this.explanationVi,
  });

  factory ListeningTrapExample.fromJson(Map<String, dynamic> json) {
    return ListeningTrapExample(
      label: json['label'] as String? ?? '',
      snippet: json['snippet'] as String? ?? '',
      explanationVi: json['explanationVi'] as String? ?? '',
    );
  }

  final String label;
  final String snippet;
  final String explanationVi;
}

/// Một mục chiến lược làm bài Nghe.
class StrategySection {
  const StrategySection({
    required this.id,
    required this.title,
    required this.descriptionVi,
    this.steps = const [],
    this.trapExamples = const [],
  });

  factory StrategySection.fromJson(Map<String, dynamic> json) {
    return StrategySection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      descriptionVi: json['descriptionVi'] as String? ?? '',
      steps: List<String>.from(json['steps'] as List? ?? const []),
      trapExamples: (json['trapExamples'] as List? ?? const [])
          .map(
            (e) => ListeningTrapExample.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }

  final String id;
  final String title;
  final String descriptionVi;
  final List<String> steps;
  final List<ListeningTrapExample> trapExamples;
}

/// Một phần trong bố cục bài Viết B1.
class WritingStructurePart {
  const WritingStructurePart({
    required this.partTitle,
    required this.guidanceVi,
    this.samplePhrases = const [],
  });

  factory WritingStructurePart.fromJson(Map<String, dynamic> json) {
    return WritingStructurePart(
      partTitle: json['partTitle'] as String? ?? '',
      guidanceVi: json['guidanceVi'] as String? ?? '',
      samplePhrases: List<String>.from(
        json['samplePhrases'] as List? ?? const [],
      ),
    );
  }

  final String partTitle;
  final String guidanceVi;
  final List<String> samplePhrases;
}

/// Bố cục chuẩn cho một dạng bài Viết (Email / Đoạn văn).
class WritingLayout {
  const WritingLayout({
    required this.id,
    required this.title,
    required this.descriptionVi,
    this.parts = const [],
  });

  factory WritingLayout.fromJson(Map<String, dynamic> json) {
    return WritingLayout(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      descriptionVi: json['descriptionVi'] as String? ?? '',
      parts: (json['parts'] as List? ?? const [])
          .map(
            (e) => WritingStructurePart.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }

  final String id;
  final String title;
  final String descriptionVi;
  final List<WritingStructurePart> parts;
}

/// Nhóm mẫu câu theo chức năng giao tiếp (Viết/Nói).
class PhraseGroup {
  const PhraseGroup({
    required this.id,
    required this.title,
    this.phrases = const [],
  });

  factory PhraseGroup.fromJson(Map<String, dynamic> json) {
    return PhraseGroup(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      phrases: (json['phrases'] as List? ?? const [])
          .map((e) => PhraseItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  final String id;
  final String title;
  final List<PhraseItem> phrases;
}

/// Bài viết mẫu kèm bản dịch và phân tích điểm đạt chuẩn B1.
class SampleEssay {
  const SampleEssay({
    required this.id,
    required this.title,
    required this.taskType,
    required this.prompt,
    required this.content,
    required this.translationVi,
    this.highlightsVi = const [],
  });

  factory SampleEssay.fromJson(Map<String, dynamic> json) {
    return SampleEssay(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      taskType: json['taskType'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      content: json['content'] as String? ?? '',
      translationVi: json['translationVi'] as String? ?? '',
      highlightsVi: List<String>.from(
        json['highlightsVi'] as List? ?? const [],
      ),
    );
  }

  final String id;
  final String title;
  final String taskType;
  final String prompt;
  final String content;
  final String translationVi;
  final List<String> highlightsVi;
}

/// Toàn bộ nội dung hướng dẫn kỹ năng Viết B1.
class WritingGuide {
  const WritingGuide({
    this.layouts = const [],
    this.phraseGroups = const [],
    this.sampleEssays = const [],
  });

  factory WritingGuide.fromJson(Map<String, dynamic> json) {
    return WritingGuide(
      layouts: (json['layouts'] as List? ?? const [])
          .map(
            (e) => WritingLayout.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      phraseGroups: (json['phraseGroups'] as List? ?? const [])
          .map((e) => PhraseGroup.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      sampleEssays: (json['sampleEssays'] as List? ?? const [])
          .map((e) => SampleEssay.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  final List<WritingLayout> layouts;
  final List<PhraseGroup> phraseGroups;
  final List<SampleEssay> sampleEssays;
}

/// Dàn ý một phần trong bài thi Nói B1.
class SpeakingPartOutline {
  const SpeakingPartOutline({
    required this.id,
    required this.partTitle,
    required this.timingInfo,
    this.outlineSteps = const [],
    required this.sampleTopic,
    this.sampleOutline = const [],
    required this.sampleAnswer,
  });

  factory SpeakingPartOutline.fromJson(Map<String, dynamic> json) {
    return SpeakingPartOutline(
      id: json['id'] as String? ?? '',
      partTitle: json['partTitle'] as String? ?? '',
      timingInfo: json['timingInfo'] as String? ?? '',
      outlineSteps: List<String>.from(
        json['outlineSteps'] as List? ?? const [],
      ),
      sampleTopic: json['sampleTopic'] as String? ?? '',
      sampleOutline: List<String>.from(
        json['sampleOutline'] as List? ?? const [],
      ),
      sampleAnswer: json['sampleAnswer'] as String? ?? '',
    );
  }

  final String id;
  final String partTitle;
  final String timingInfo;
  final List<String> outlineSteps;
  final String sampleTopic;
  final List<String> sampleOutline;
  final String sampleAnswer;
}

/// Toàn bộ nội dung hướng dẫn kỹ năng Nói B1.
class SpeakingGuide {
  const SpeakingGuide({
    this.outlines = const [],
    this.phraseGroups = const [],
  });

  factory SpeakingGuide.fromJson(Map<String, dynamic> json) {
    return SpeakingGuide(
      outlines: (json['outlines'] as List? ?? const [])
          .map(
            (e) => SpeakingPartOutline.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      phraseGroups: (json['phraseGroups'] as List? ?? const [])
          .map((e) => PhraseGroup.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  final List<SpeakingPartOutline> outlines;
  final List<PhraseGroup> phraseGroups;
}

/// Một tài liệu B1 thuộc kho M2, mở trực tiếp qua `AppRoutes.materialDetail(id)`.
class B1Material {
  const B1Material({
    required this.id,
    required this.title,
    required this.skill,
    required this.kind,
    required this.topic,
    required this.summary,
    required this.estimatedMinutes,
    required this.sourceNote,
    this.vocabItems = const [],
    this.grammarPoints = const [],
    this.strategySections = const [],
    this.writingGuide,
    this.speakingGuide,
  });

  factory B1Material.fromJson(Map<String, dynamic> json) {
    final writingRaw = json['writingGuide'];
    final speakingRaw = json['speakingGuide'];
    return B1Material(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      skill: MaterialSkill.fromKey(json['skill'] as String?),
      kind: MaterialKind.fromKey(json['kind'] as String?),
      topic: json['topic'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 15,
      sourceNote:
          json['sourceNote'] as String? ?? 'Tài liệu tham khảo do nhóm biên soạn',
      vocabItems: (json['vocabItems'] as List? ?? const [])
          .map((e) => VocabItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      grammarPoints: (json['grammarPoints'] as List? ?? const [])
          .map(
            (e) => GrammarPoint.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      strategySections: (json['strategySections'] as List? ?? const [])
          .map(
            (e) =>
                StrategySection.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      writingGuide: writingRaw is Map
          ? WritingGuide.fromJson(Map<String, dynamic>.from(writingRaw))
          : null,
      speakingGuide: speakingRaw is Map
          ? SpeakingGuide.fromJson(Map<String, dynamic>.from(speakingRaw))
          : null,
    );
  }

  static const defaultSourceNote = 'Tài liệu tham khảo do nhóm biên soạn';

  final String id;
  final String title;
  final MaterialSkill skill;
  final MaterialKind kind;
  final String topic;
  final String summary;
  final int estimatedMinutes;
  final String sourceNote;
  final List<VocabItem> vocabItems;
  final List<GrammarPoint> grammarPoints;
  final List<StrategySection> strategySections;
  final WritingGuide? writingGuide;
  final SpeakingGuide? speakingGuide;

  /// Nhãn tóm tắt số lượng nội dung trong tài liệu.
  String get contentBadgeLabel {
    switch (kind) {
      case MaterialKind.vocabulary:
        return '${vocabItems.length} từ vựng';
      case MaterialKind.grammar:
        return '${grammarPoints.length} chuyên đề';
      case MaterialKind.listening:
        return '${strategySections.length} chiến lược';
      case MaterialKind.writing:
        final essays = writingGuide?.sampleEssays.length ?? 0;
        return '$essays bài mẫu & bố cục';
      case MaterialKind.speaking:
        final parts = speakingGuide?.outlines.length ?? 0;
        return '$parts phần dàn ý';
    }
  }

  /// Kiểm tra tài liệu có khớp từ khóa tìm kiếm (tiêu đề, chủ đề, mô tả, nội dung con).
  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (title.toLowerCase().contains(q) ||
        topic.toLowerCase().contains(q) ||
        summary.toLowerCase().contains(q) ||
        skill.labelVi.toLowerCase().contains(q) ||
        kind.labelVi.toLowerCase().contains(q)) {
      return true;
    }
    if (vocabItems.any((item) => item.matchesQuery(q))) return true;
    if (grammarPoints.any(
      (g) =>
          g.title.toLowerCase().contains(q) ||
          g.explanationVi.toLowerCase().contains(q),
    )) {
      return true;
    }
    if (strategySections.any(
      (s) =>
          s.title.toLowerCase().contains(q) ||
          s.descriptionVi.toLowerCase().contains(q),
    )) {
      return true;
    }
    if (writingGuide != null) {
      final w = writingGuide!;
      if (w.layouts.any((l) => l.title.toLowerCase().contains(q)) ||
          w.sampleEssays.any((e) => e.title.toLowerCase().contains(q))) {
        return true;
      }
    }
    if (speakingGuide != null) {
      final s = speakingGuide!;
      if (s.outlines.any(
        (o) =>
            o.partTitle.toLowerCase().contains(q) ||
            o.sampleTopic.toLowerCase().contains(q),
      )) {
        return true;
      }
    }
    return false;
  }
}
