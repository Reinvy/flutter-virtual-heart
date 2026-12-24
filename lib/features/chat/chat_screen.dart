// Fitur Chat (FR-05..FR-10) — layar percakapan editorial.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/design/active_shell_tab_provider.dart';
import '../../core/design/components/app_icon_button.dart';
import '../../core/design/components/app_scaffold.dart';
import '../../core/design/components/app_sheet.dart';
import '../../core/design/components/confirm_dialog.dart';
import '../../core/design/components/sheet_header.dart';
import '../../core/design/tokens/app_colors.dart';
import '../../core/design/tokens/app_effects.dart';
import '../../core/design/tokens/app_sizes.dart';
import '../../core/design/tokens/text_styles.dart';
import '../../core/errors/app_logger.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/app_settings.dart';
import '../../models/cloud_speech_config.dart';
import '../../models/message.dart';
import '../../models/persona_config.dart';
import '../../services/ai/ai_provider_controller.dart';
import '../../services/ai/genkit/genkit_cloud_client.dart';
import '../../services/ai/model_service.dart';
import '../../services/ai/prompt_builder.dart';
import '../../services/settings/settings_service.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import '../model/model_error_text.dart';
import '../persona/avatar_catalog.dart';
import '../persona/persona_controller.dart';
import '../persona/persona_edit_sheet.dart';
import '../persona/persona_profile_sheet.dart';
import 'chat_controller.dart';
import 'chat_models.dart';
import 'mood_provider.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/input_bar.dart';
import 'widgets/mood_indicator.dart';
import 'widgets/typing_indicator.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _scrollController = ScrollController();
  final _inputTextController = TextEditingController();
  final _inputFocusNode = FocusNode();

  late final TtsService _ttsService;
  late final SttService _sttService;
  StreamSubscription<bool>? _sttListeningSub;

  int _speakingMessageId = -1;
  int _loadingSpeakerMessageId = -1;
  int _audioSessionEpoch = 0;
  bool _isListening = false;
  bool _isTranscribing = false;
  bool _usedVoiceInput = false;
  bool _didInitialScroll = false;
  bool _showScrollToBottom = false;
  bool _confirmingDraftReplace = false;
  final Set<int> _seenMessageIds = {};

  @override
  void initState() {
    super.initState();
    _ttsService = ref.read(ttsServiceProvider);
    _sttService = ref.read(sttServiceProvider);
    _seenMessageIds.addAll(
      ref.read(chatProvider).messages.map((m) => m.id).where((id) => id != 0),
    );
    _inputTextController.addListener(_onInputChanged);
    _scrollController.addListener(_onScroll);
    _sttListeningSub = _sttService.listeningChanges.listen((listening) {
      if (!mounted) return;
      if (_isListening != listening) {
        setState(() => _isListening = listening);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_consumePendingDraft());
    });
  }

  @override
  void dispose() {
    _audioSessionEpoch++;
    unawaited(_sttListeningSub?.cancel());
    _inputTextController.removeListener(_onInputChanged);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _inputTextController.dispose();
    _inputFocusNode.dispose();
    unawaited(_ttsService.stop());
    unawaited(_sttService.cancel());
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final shouldShow = (pos.maxScrollExtent - pos.pixels) > 240;
    if (shouldShow != _showScrollToBottom && mounted) {
      setState(() => _showScrollToBottom = shouldShow);
    }
  }

  Future<void> _consumePendingDraft() async {
    final draft = ref.read(pendingChatDraftProvider.notifier).consume();
    if (draft == null || draft.isEmpty) return;

    if (_inputTextController.text.trim().isNotEmpty &&
        _inputTextController.text.trim() != draft.trim()) {
      if (_confirmingDraftReplace) return;
      _confirmingDraftReplace = true;
      try {
        final strings = ref.read(appStringsProvider);
        final replace = await showConfirmDialog(
          context,
          title: strings.chatReplaceDraftTitle,
          body: strings.chatReplaceDraftBody,
          confirmLabel: strings.chatReplaceDraftConfirm,
          cancelLabel: strings.commonCancel,
          destructive: false,
        );
        if (!replace || !mounted) return;
      } finally {
        _confirmingDraftReplace = false;
      }
    }

    if (!mounted) return;
    _usedVoiceInput = false;
    _inputTextController.value = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
    );
    _inputFocusNode.requestFocus();
  }

  /// Pertahankan penanda `isVoice` selama teks belum dikosongkan seluruhnya.
  void _onInputChanged() {
    if (_usedVoiceInput && _inputTextController.text.trim().isEmpty) {
      _usedVoiceInput = false;
    }
  }

  void _scrollToBottom({bool animate = true, bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!force && position.pixels < position.maxScrollExtent - 120) return;
      if (animate && !MediaQuery.disableAnimationsOf(context)) {
        unawaited(
          _scrollController.animateTo(
            position.maxScrollExtent,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut,
          ),
        );
      } else {
        _scrollController.jumpTo(position.maxScrollExtent);
      }
    });
  }

  void _scrollToLatestOnOpen() {
    if (_didInitialScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _didInitialScroll = true;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  int _currentMaxInputChars() {
    final settings = ref.read(appSettingsProvider);
    final cloudProfile = settings.aiMode == AiMode.cloud
        ? ref.read(activeCloudProfileProvider)
        : null;
    return cloudProfile?.maxInputChars ?? PromptBuilder.maxLatestUserChars;
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final persona = ref.watch(personaProvider);
    final messages = ref.watch(chatProvider.select((s) => s.messages));
    final isTyping = ref.watch(chatProvider.select((s) => s.isTyping));
    final error = ref.watch(chatProvider.select((s) => s.error));
    final ttsEnabled = ref.watch(
      appSettingsProvider.select((s) => s.ttsEnabled),
    );
    final aiMode = ref.watch(appSettingsProvider.select((s) => s.aiMode));
    final cloudProfile = aiMode == AiMode.cloud
        ? ref.watch(activeCloudProfileProvider)
        : null;
    final maxInputChars =
        cloudProfile?.maxInputChars ?? PromptBuilder.maxLatestUserChars;

    ref.listen(pendingChatDraftProvider, (prev, next) {
      if (next != null && next.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_consumePendingDraft());
        });
      }
    });

    ref.listen(activeShellTabProvider, (prev, next) {
      if (prev == 1 && next != 1) {
        _invalidateAudioSession();
      }
    });

    ref.listen(chatProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length) {
        final userJustSent =
            next.messages.isNotEmpty &&
            next.messages.length > (prev?.messages.length ?? 0) &&
            next.messages.last.role == MessageRole.user;
        _scrollToBottom(force: userJustSent);
      } else if (prev?.streamingBuffer != next.streamingBuffer) {
        _scrollToBottom(animate: false);
      }

      if (!next.isTyping &&
          prev?.isTyping == true &&
          next.messages.isNotEmpty) {
        final last = next.messages.last;
        if ((prev?.streamingBuffer.isNotEmpty ?? false) && last.id != 0) {
          _seenMessageIds.add(last.id);
        }
        if (last.role == MessageRole.assistant &&
            next.error == null &&
            !last.isBlocked) {
          final currentSettings = ref.read(appSettingsProvider);
          if (mounted &&
              ref.read(activeShellTabProvider) == 1 &&
              (ModalRoute.of(context)?.isCurrent ?? false) &&
              currentSettings.ttsEnabled &&
              currentSettings.ttsAutoPlay) {
            unawaited(_speakMessage(last, ref.read(personaProvider)));
          }
        }
      }
    });

    if (messages.isNotEmpty) _scrollToLatestOnOpen();

    return AppScaffold(
      safeArea: false,
      appBar: _buildAppBar(strings, persona),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                _buildMessageList(
                  strings,
                  messages,
                  isTyping,
                  persona,
                  ttsEnabled,
                ),
                if (_showScrollToBottom && messages.isNotEmpty)
                  Positioned(
                    right: AppSizes.spaceMd,
                    bottom: AppSizes.spaceSm,
                    child: _ScrollToBottomButton(
                      tooltip: strings.chatScrollToBottom,
                      onPressed: () =>
                          _scrollToBottom(animate: true, force: true),
                    ),
                  ),
              ],
            ),
          ),
          if (error != null)
            _ChatErrorBanner(
              message: _chatErrorText(strings, error.kind),
              retryLabel: error.canRetry ? strings.chatRetry : null,
              dismissLabel: strings.chatDismiss,
              onRetry: () =>
                  ref.read(chatProvider.notifier).retryLastResponse(),
              onDismiss: () => ref.read(chatProvider.notifier).clearError(),
            ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: InputBar(
                enabled: !isTyping,
                isTyping: isTyping,
                isListening: _isListening,
                isTranscribing: _isTranscribing,
                maxLength: maxInputChars,
                controller: _inputTextController,
                focusNode: _inputFocusNode,
                onMicTap: _handleMicTap,
                onCancelRecording: _cancelRecording,
                onStop: () =>
                    ref.read(chatProvider.notifier).cancelGeneration(),
                onSend: (text) {
                  unawaited(HapticFeedback.lightImpact());
                  if (_isListening) _cancelRecording();
                  final isVoice = _usedVoiceInput;
                  _usedVoiceInput = false;
                  ref
                      .read(chatProvider.notifier)
                      .sendMessage(text, isVoice: isVoice);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _chatErrorText(AppStrings strings, ChatErrorKind kind) =>
      switch (kind) {
        ChatErrorKind.modelUnavailable => strings.chatModelUnavailable,
        ChatErrorKind.contextLimit => strings.chatContextLimit,
        ChatErrorKind.authError => strings.chatAuthError,
        ChatErrorKind.rateLimited => strings.chatRateLimited,
        ChatErrorKind.networkError => strings.chatNetworkError,
        ChatErrorKind.modelNotFound => strings.chatModelNotFound,
        ChatErrorKind.timeout => strings.chatTimeout,
        ChatErrorKind.generationFailed => strings.chatGenerationFailed,
        ChatErrorKind.interrupted => strings.chatInterrupted,
      };

  PreferredSizeWidget _buildAppBar(
    AppStrings strings,
    PersonaConfig? persona,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return AppBar(
      backgroundColor: scheme.surface,
      elevation: 0,
      titleSpacing: 0,
      leadingWidth: 64,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: scheme.outlineVariant,
        ),
      ),
      leading: Semantics(
        button: true,
        label: strings.chatOpenProfile,
        child: InkWell(
          onTap: () => _openPersonaProfile(persona),
          child: Center(
            child: personaAvatar(
              context,
              name: persona?.name,
              avatarId: persona?.avatarId,
              size: 40,
            ),
          ),
        ),
      ),
      title: InkWell(
        onTap: () => _openPersonaProfile(persona),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              persona?.name ?? strings.appName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.personaName(
                context,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 3),
            const MoodIndicator(),
          ],
        ),
      ),
      actions: [
        AppIconButton(
          icon: Icons.person_outline_rounded,
          tooltip: strings.chatOpenProfile,
          onPressed: () => _openPersonaProfile(persona),
        ),
        const SizedBox(width: AppSizes.spaceXs),
      ],
    );
  }

  void _invalidateAudioSession() {
    _audioSessionEpoch++;
    unawaited(_ttsService.stop());
    unawaited(_sttService.cancel());
    if (mounted &&
        (_isListening ||
            _isTranscribing ||
            _speakingMessageId != -1 ||
            _loadingSpeakerMessageId != -1)) {
      setState(() {
        _isListening = false;
        _isTranscribing = false;
        _speakingMessageId = -1;
        _loadingSpeakerMessageId = -1;
      });
    }
  }

  void _cancelRecording() {
    _audioSessionEpoch++;
    unawaited(_sttService.cancel());
    if (mounted && (_isListening || _isTranscribing)) {
      setState(() {
        _isListening = false;
        _isTranscribing = false;
      });
    }
  }

  /// Membuka profil persona; jika pengguna memilih Edit, buka form edit.
  Future<void> _openPersonaProfile(PersonaConfig? persona) async {
    _invalidateAudioSession();
    final edit = await showPersonaProfileSheet(context, persona);
    if (edit == true && mounted) {
      await showAppSheet<void>(context, child: const PersonaEditSheet());
    }
  }

  Future<void> _speakMessage(Message message, PersonaConfig? persona) async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.ttsEnabled) return;

    if (_speakingMessageId == message.id ||
        _loadingSpeakerMessageId == message.id) {
      _audioSessionEpoch++;
      await _ttsService.stop();
      if (!mounted) return;
      setState(() {
        _speakingMessageId = -1;
        _loadingSpeakerMessageId = -1;
      });
      return;
    }

    final epoch = ++_audioSessionEpoch;
    setState(() {
      _loadingSpeakerMessageId = message.id;
      _speakingMessageId = -1;
    });

    final isCloud = TtsService.isCloudBackend(settings.ttsBackend);
    CloudSpeechConfig? cloudConfig;
    String? apiKey;
    GenkitCloudClient? cloudClient;
    if (isCloud) {
      cloudConfig = ref.read(cloudSpeechConfigProvider);
      apiKey = await ref
          .read(cloudSpeechConfigProvider.notifier)
          .resolveTtsApiKey(settings.ttsBackend);
      cloudClient = ref.read(genkitCloudClientProvider);
    }

    final ready = await _ttsService.ensureReady(
      backend: settings.ttsBackend,
      model: settings.ttsModel,
      cloudConfig: cloudConfig,
      apiKey: apiKey,
    );
    if (!mounted ||
        epoch != _audioSessionEpoch ||
        ref.read(activeShellTabProvider) != 1) {
      return;
    }
    if (!ready) {
      setState(() => _loadingSpeakerMessageId = -1);
      final strings = ref.read(appStringsProvider);
      _showSnack(
        isCloud ? strings.speechCloudMissingKey : strings.chatTtsUnavailable,
      );
      return;
    }

    final ok = await _ttsService.speak(
      message.content,
      backend: settings.ttsBackend,
      model: settings.ttsModel,
      gender: persona?.gender,
      languageCode: _speechLanguageCode(settings.language),
      cloudConfig: cloudConfig,
      apiKey: apiKey,
      cloudClient: cloudClient,
      onDone: () {
        if (mounted && epoch == _audioSessionEpoch) {
          setState(() {
            _speakingMessageId = -1;
            _loadingSpeakerMessageId = -1;
          });
        }
      },
    );
    if (!mounted ||
        epoch != _audioSessionEpoch ||
        ref.read(activeShellTabProvider) != 1) {
      if (ok) unawaited(_ttsService.stop());
      return;
    }
    if (!ok) {
      setState(() {
        _speakingMessageId = -1;
        _loadingSpeakerMessageId = -1;
      });
      final strings = ref.read(appStringsProvider);
      final lastErr = _ttsService.takeLastError();
      _showSnack(_speechErrorMessage(strings, lastErr, isTts: true));
      return;
    }
    setState(() {
      _loadingSpeakerMessageId = -1;
      _speakingMessageId = message.id;
    });
  }

  Future<void> _handleMicTap() async {
    final strings = ref.read(appStringsProvider);
    final settings = ref.read(appSettingsProvider);
    final isCloud = SttService.isCloudBackend(settings.sttBackend);

    if (_isListening) {
      final epoch = _audioSessionEpoch;
      if (mounted) {
        setState(() {
          _isListening = false;
          _isTranscribing = isCloud || settings.sttBackend == 'gemma';
        });
      }
      String transcript;
      Object? stopError;
      try {
        CloudSpeechConfig? cloudConfig;
        String? apiKey;
        GenkitCloudClient? cloudClient;
        if (isCloud) {
          cloudConfig = ref.read(cloudSpeechConfigProvider);
          apiKey = await ref
              .read(cloudSpeechConfigProvider.notifier)
              .resolveSttApiKey(settings.sttBackend);
          cloudClient = ref.read(genkitCloudClientProvider);
        }
        transcript = await _sttService.stopListening(
          backend: settings.sttBackend,
          languageCode: _speechLanguageCode(settings.language),
          cloudConfig: cloudConfig,
          apiKey: apiKey,
          cloudClient: cloudClient,
          rethrowErrors: true,
        );
      } catch (e) {
        AppLogger.debug('STT stop failed', e);
        transcript = '';
        stopError = e;
      }
      if (!mounted || epoch != _audioSessionEpoch) return;
      setState(() {
        _isListening = false;
        _isTranscribing = false;
      });
      if (stopError != null) {
        _showSnack(_speechErrorMessage(strings, stopError, isTts: false));
      } else if (transcript.trim().isNotEmpty) {
        unawaited(HapticFeedback.lightImpact());
        _insertTranscript(transcript.trim());
      }
      return;
    }

    final epoch = ++_audioSessionEpoch;
    await _ttsService.stop();
    if (!mounted ||
        epoch != _audioSessionEpoch ||
        ref.read(activeShellTabProvider) != 1) {
      return;
    }
    setState(() {
      _speakingMessageId = -1;
      _loadingSpeakerMessageId = -1;
    });

    CloudSpeechConfig? cloudConfig;
    String? apiKey;
    if (isCloud) {
      cloudConfig = ref.read(cloudSpeechConfigProvider);
      apiKey = await ref
          .read(cloudSpeechConfigProvider.notifier)
          .resolveSttApiKey(settings.sttBackend);
      if (!mounted ||
          epoch != _audioSessionEpoch ||
          ref.read(activeShellTabProvider) != 1) {
        return;
      }
    }

    final result = await _sttService.startListening(
      backend: settings.sttBackend,
      languageCode: _speechLanguageCode(settings.language),
      cloudConfig: cloudConfig,
      apiKey: apiKey,
    );
    if (!mounted ||
        epoch != _audioSessionEpoch ||
        ref.read(activeShellTabProvider) != 1) {
      if (result == SttStartResult.started) unawaited(_sttService.cancel());
      return;
    }

    switch (result) {
      case SttStartResult.started:
        unawaited(HapticFeedback.lightImpact());
        setState(() => _isListening = true);
      case SttStartResult.permissionDenied:
        _showSnack(
          strings.chatMicPermission,
          action: SnackBarAction(
            label: strings.chatMicOpenSettings,
            onPressed: openAppSettings,
          ),
        );
      case SttStartResult.unavailable:
        _showSnack(
          isCloud ? strings.speechCloudMissingKey : strings.chatSttUnavailable,
        );
      case SttStartResult.busy:
        break;
    }
  }

  static String _speechErrorMessage(
    AppStrings strings,
    Object? error, {
    required bool isTts,
  }) {
    if (error is ModelException) {
      return modelErrorMessage(strings, error.kind);
    }
    if (error != null) {
      final kind = classifyModelError(error);
      if (kind != ModelErrorKind.unknown) {
        return modelErrorMessage(strings, kind);
      }
    }
    return isTts ? strings.chatTtsUnavailable : strings.chatSttUnavailable;
  }

  void _insertTranscript(String transcript) {
    final value = _inputTextController.value;
    final text = value.text;
    final maxChars = _currentMaxInputChars();
    final rawStart = value.selection.isValid ? value.selection.start : text.length;
    final rawEnd = value.selection.isValid ? value.selection.end : text.length;
    final start = rawStart.clamp(0, text.length);
    final end = rawEnd.clamp(start, text.length);

    final prefix = text.substring(0, start);
    final suffix = text.substring(end);
    final needsLeadingSpace =
        prefix.isNotEmpty && !RegExp(r'\s$').hasMatch(prefix);
    final needsTrailingSpace =
        suffix.isNotEmpty && !RegExp(r'^\s').hasMatch(suffix);

    final insert =
        '${needsLeadingSpace ? ' ' : ''}$transcript${needsTrailingSpace ? ' ' : ''}';
    final combined = '$prefix$insert$suffix';
    final clamped = PromptBuilder.truncate(combined, maxChars);
    final cursor = (start + insert.length).clamp(0, clamped.length);

    _usedVoiceInput = true;
    _inputTextController.value = TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  Future<void> _showMessageActions(
    Message msg, {
    required bool canRegenerate,
  }) async {
    final strings = ref.read(appStringsProvider);
    unawaited(HapticFeedback.selectionClick());

    final action = await showAppSheet<_MessageAction>(
      context,
      child: _MessageActionsSheet(
        strings: strings,
        canRegenerate: canRegenerate,
      ),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case _MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: msg.content));
        if (mounted) _showSnack(strings.chatCopied);
      case _MessageAction.regenerate:
        unawaited(ref.read(chatProvider.notifier).retryLastResponse());
      case _MessageAction.delete:
        final confirmed = await showConfirmDialog(
          context,
          title: strings.chatDeleteMessageTitle,
          body: strings.chatDeleteMessageBody,
          confirmLabel: strings.chatDeleteMessage,
          cancelLabel: strings.commonCancel,
        );
        if (confirmed && mounted) {
          if (_speakingMessageId == msg.id ||
              _loadingSpeakerMessageId == msg.id) {
            _invalidateAudioSession();
          }
          ref.read(chatProvider.notifier).deleteMessage(msg.id);
        }
    }
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static String _speechLanguageCode(AppLanguage language) =>
      language == AppLanguage.english ? 'en-US' : 'id-ID';

  Widget _buildMessageList(
    AppStrings strings,
    List<Message> messages,
    bool isTyping,
    PersonaConfig? persona,
    bool ttsEnabled,
  ) {
    final itemCount = messages.length + (isTyping ? 1 : 0);

    if (itemCount == 0) {
      return _EmptyChat(
        strings: strings,
        personaName: persona?.name,
        persona: persona,
        onStarterTap: (starter) {
          _usedVoiceInput = false;
          _inputTextController.value = TextEditingValue(
            text: starter,
            selection: TextSelection.collapsed(offset: starter.length),
          );
          _inputFocusNode.requestFocus();
        },
      );
    }

    final lastIndex = messages.length - 1;

    return SelectionArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceSm),
            itemCount: itemCount,
            itemBuilder: (ctx, i) {
              if (i == messages.length) {
                return _StreamingSlot(persona: persona);
              }

              final msg = messages[i];
              final showDateSeparator =
                  i == 0 ||
                  !DateFormatter.isSameDay(
                    messages[i - 1].timestamp,
                    msg.timestamp,
                  );
              final animateEntry = msg.id == 0 || _seenMessageIds.add(msg.id);
              final canRegenerate =
                  !isTyping &&
                  i == lastIndex &&
                  msg.role == MessageRole.assistant &&
                  !msg.isBlocked;

              final bubble = ChatBubble(
                key: ValueKey(msg.id),
                message: msg,
                persona: persona,
                animateEntry: animateEntry,
                speakerLabel: _speakingMessageId == msg.id
                    ? strings.chatStopSpeaking
                    : strings.chatSpeak,
                onSpeak: ttsEnabled && msg.role == MessageRole.assistant
                    ? () => _speakMessage(msg, persona)
                    : null,
                isSpeaking: _speakingMessageId == msg.id,
                isLoadingSpeak: _loadingSpeakerMessageId == msg.id,
                onLongPress: isTyping
                    ? null
                    : () => _showMessageActions(
                        msg,
                        canRegenerate: canRegenerate,
                      ),
              );

              if (!showDateSeparator) return bubble;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DateSeparatorPill(
                    label: DateFormatter.formatDate(msg.timestamp, strings),
                  ),
                  bubble,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _MessageAction { copy, regenerate, delete }

/// Isolasi rebuild streaming token agar daftar pesan lama tidak ikut rebuild.
class _StreamingSlot extends ConsumerWidget {
  const _StreamingSlot({required this.persona});

  final PersonaConfig? persona;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = ref.watch(
      chatProvider.select((s) => (s.isTyping, s.streamingBuffer)),
    );
    if (!slot.$1) return const SizedBox.shrink();
    if (slot.$2.isNotEmpty) {
      final streamingMsg = Message(
        role: MessageRole.assistant,
        content: slot.$2,
        timestamp: DateTime.now(),
      );
      return ChatBubble(
        key: const ValueKey('streaming'),
        message: streamingMsg,
        persona: persona,
        isStreaming: true,
      );
    }
    return TypingIndicator(persona: persona);
  }
}

class _DateSeparatorPill extends StatelessWidget {
  const _DateSeparatorPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceSm),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceSm,
            vertical: AppSizes.spaceXxs,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSizes.radiusFull),
            border: Border.all(color: scheme.outlineVariant, width: 1),
          ),
          child: Text(
            label,
            style: AppTextStyles.caption(color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _ScrollToBottomButton extends StatelessWidget {
  const _ScrollToBottomButton({
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: scheme.surface,
          shape: CircleBorder(
            side: BorderSide(color: scheme.outlineVariant, width: 1),
          ),
          elevation: 1,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppSizes.touchTarget,
              height: AppSizes.touchTarget,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageActionsSheet extends StatelessWidget {
  const _MessageActionsSheet({
    required this.strings,
    required this.canRegenerate,
  });

  final AppStrings strings;
  final bool canRegenerate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusSheet),
        ),
        border: Border(top: AppBorders.hairline(context)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              appSheetHandle(context),
              const SizedBox(height: AppSizes.spaceXs),
              ListTile(
                leading: Icon(Icons.copy_rounded, color: scheme.onSurface),
                title: Text(
                  strings.chatCopy,
                  style: AppTextStyles.settingsLabel(color: scheme.onSurface),
                ),
                onTap: () => Navigator.of(context).pop(_MessageAction.copy),
              ),
              if (canRegenerate)
                ListTile(
                  leading: Icon(Icons.refresh_rounded, color: scheme.onSurface),
                  title: Text(
                    strings.chatRegenerate,
                    style: AppTextStyles.settingsLabel(color: scheme.onSurface),
                  ),
                  onTap: () =>
                      Navigator.of(context).pop(_MessageAction.regenerate),
                ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.error,
                ),
                title: Text(
                  strings.chatDeleteMessage,
                  style: AppTextStyles.settingsLabel(color: scheme.error),
                ),
                onTap: () => Navigator.of(context).pop(_MessageAction.delete),
              ),
              const SizedBox(height: AppSizes.spaceXs),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatErrorBanner extends StatelessWidget {
  const _ChatErrorBanner({
    required this.message,
    required this.retryLabel,
    required this.dismissLabel,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final String? retryLabel;
  final String dismissLabel;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSizes.spaceMd,
        0,
        AppSizes.spaceMd,
        AppSizes.spaceXs,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.spaceSm,
        AppSizes.spaceXs,
        AppSizes.spaceXxs,
        AppSizes.spaceXs,
      ),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: scheme.error, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
          const SizedBox(width: AppSizes.spaceXs),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodyMedium(color: scheme.onErrorContainer),
            ),
          ),
          if (retryLabel != null)
            TextButton(
              onPressed: onRetry,
              child: Text(
                retryLabel!,
                style: AppTextStyles.button(color: scheme.error),
              ),
            ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: dismissLabel,
            color: scheme.onErrorContainer,
            size: 20,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends ConsumerWidget {
  const _EmptyChat({
    required this.strings,
    required this.onStarterTap,
    this.personaName,
    this.persona,
  });

  final AppStrings strings;
  final String? personaName;
  final PersonaConfig? persona;
  final ValueChanged<String> onStarterTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final mood = ref.watch(moodProvider);
    final greeting = fillPlaceholders(strings.chatEmptyGreeting, {
      'name': personaName ?? strings.chatFallbackName,
    });
    final firstHobby = (persona?.hobbies.isNotEmpty ?? false)
        ? strings.personaHobbyLabel(persona!.hobbies.first)
        : null;
    final starters = strings
        .hubContextualStarters(
          hour: DateTime.now().hour,
          moodName: mood.current.name,
          hobbyLabel: firstHobby,
        )
        .take(3)
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageGutter,
          vertical: AppSizes.spaceLg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppSizes.spaceLg * 2).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  personaAvatar(
                    context,
                    name: personaName,
                    avatarId: persona?.avatarId,
                    size: 56,
                  ),
                  const SizedBox(height: AppSizes.spaceLg),
                  Text(
                    greeting,
                    style: AppTextStyles.displaySmall(
                      context,
                      color: scheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    strings.chatEmptyBody,
                    style: AppTextStyles.bodyLarge(
                      color: AppColors.textSecondaryFor(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSizes.spaceLg),
                  SizedBox(
                    width: 64,
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: scheme.outlineVariant,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  for (int i = 0; i < starters.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSizes.spaceXs),
                    Material(
                      color: scheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('chat-empty-starter-$i'),
                        onTap: () => onStarterTap(starters[i]),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceMd,
                            vertical: AppSizes.spaceSm,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  starters[i],
                                  style: AppTextStyles.bodyMedium(
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSizes.spaceXs),
                              Icon(
                                Icons.north_east_rounded,
                                size: 16,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
