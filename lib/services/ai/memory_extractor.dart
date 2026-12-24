import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_logger.dart';
import '../../models/memory_fact.dart';
import 'prompt_builder.dart';
/// Extracts [MemoryFact] items from a raw conversation snippet by sending a
/// dedicated extraction prompt to the on-device model.
///
/// The class is stateless; the caller supplies an inference function so that
/// [MemoryExtractor] has no direct dependency on [ModelServiceNotifier].
/// This keeps it independently testable.
///
/// Usage:
/// ```dart
/// final extractor = ref.read(memoryExtractorProvider);
/// final facts = await extractor.extractFacts(
///   conversation,
///   (p) => ref.read(modelServiceProvider.notifier).generateResponse(p),
/// );
/// ```
class MemoryExtractor {
  const MemoryExtractor();

  // Expected output line format: "FACT: <category> | <key> | <value>"
  // Intentionally avoids concrete named examples so small models do not
  // hallucinate example personas/foods when no user facts exist.
  static const String _prompt = '''
Read the following conversation and extract ONLY durable, explicitly stated facts about the User (never about the Assistant).
If there are no new important facts about the User, write ONLY: NONE
Otherwise format EACH fact on a single line:
FACT: <category> | <key> | <value>

Valid categories: personal, event, preference, date
Do not invent or assume anything not stated by the User.

Conversation:
{conversation}

Facts (write ONLY FACT: lines or NONE):''';

  static final RegExp _factLineRegex = RegExp(
    r'^(?:[-*•]\s*|\d+[.)]\s*)*(?:\*{1,2}|_{1,2})?(?:FACT|FAKTA)(?:\*{1,2}|_{1,2})?\s*:\s*(?:\*{1,2}|_{1,2})?\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _placeholderRegex = RegExp(r'^<[^<>]+>$');

  /// Sends [conversation] to the model via [generateFn] and parses the
  /// structured output into [MemoryFact] objects.
  ///
  /// Returns an empty list when no facts are found or if inference fails.
  Future<List<MemoryFact>> extractFacts(
    String conversation,
    Future<String> Function(String prompt) generateFn,
  ) async {
    if (conversation.trim().isEmpty) return const [];

    final bounded = PromptBuilder.truncate(conversation, 3000);
    final prompt = _prompt.replaceFirst('{conversation}', bounded);

    try {
      final raw = await generateFn(prompt);
      return _parse(raw);
    } catch (e) {
      AppLogger.debug('Memory extraction failed', e);
      return const [];
    }
  }

  List<MemoryFact> _parse(String raw) {
    final facts = <MemoryFact>[];

    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.toUpperCase() == 'NONE') continue;

      final match = _factLineRegex.firstMatch(trimmed);
      if (match == null) continue;

      final body = match.group(1)!.trim();
      final parts = body.split('|');
      if (parts.length < 3) continue;

      final categoryRaw = _stripEmphasis(parts[0]).toLowerCase();
      final key = _stripEmphasis(parts[1]);
      final value = _stripEmphasis(parts.sublist(2).join('|'));

      if (key.isEmpty || value.isEmpty) continue;
      if (_placeholderRegex.hasMatch(key) || _placeholderRegex.hasMatch(value)) {
        continue;
      }

      facts.add(
        MemoryFact(
          category: _parseCategory(categoryRaw),
          key: key,
          value: value,
        ),
      );
    }

    return facts;
  }

  static String _stripEmphasis(String value) {
    var out = value.trim();
    while (out.length >= 2 &&
        ((out.startsWith('*') && out.endsWith('*')) ||
            (out.startsWith('`') && out.endsWith('`')))) {
      out = out.substring(1, out.length - 1).trim();
    }
    return out;
  }

  MemoryCategory _parseCategory(String raw) {
    switch (raw) {
      case 'event':
      case 'acara':
      case 'kejadian':
      case 'peristiwa':
        return MemoryCategory.event;
      case 'preference':
      case 'preferensi':
      case 'kesukaan':
      case 'hobi':
        return MemoryCategory.preference;
      case 'date':
      case 'tanggal':
        return MemoryCategory.date;
      case 'personal':
      case 'pribadi':
      default:
        return MemoryCategory.personal;
    }
  }
}

final memoryExtractorProvider = Provider<MemoryExtractor>((_) => const MemoryExtractor());
