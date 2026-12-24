// Fitur Chat (FR-05) — pesan user (kapsul solid) & pesan AI (Editorial Thread).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/speaker_button.dart';
import '../../../core/design/tokens/app_colors.dart';
import '../../../core/design/tokens/app_durations.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/message.dart';
import '../../../models/persona_config.dart';
import '../../persona/avatar_catalog.dart';

class ChatBubble extends ConsumerStatefulWidget {
  const ChatBubble({
    super.key,
    required this.message,
    this.persona,
    this.isStreaming = false,
    this.animateEntry = true,
    this.onSpeak,
    this.isSpeaking = false,
    this.isLoadingSpeak = false,
    this.speakerLabel,
    this.onLongPress,
  });

  final Message message;
  final PersonaConfig? persona;
  final bool isStreaming;
  final bool animateEntry;
  final VoidCallback? onSpeak;
  final bool isSpeaking;
  final bool isLoadingSpeak;

  /// Label aksesibilitas untuk tombol speaker.
  final String? speakerLabel;

  /// Aksi long-press (Salin / Ulangi / Hapus) — dimatikan selama streaming.
  final VoidCallback? onLongPress;

  @override
  ConsumerState<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends ConsumerState<ChatBubble> {
  bool _showTimestamp = false;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final isUser = widget.message.role == MessageRole.user;

    final Widget item = isUser
        ? _buildUserBubble(context, strings)
        : _buildEditorialThread(context, strings);

    final tapped = GestureDetector(
      onTap: () => setState(() => _showTimestamp = !_showTimestamp),
      onLongPress: widget.isStreaming ? null : widget.onLongPress,
      behavior: HitTestBehavior.opaque,
      child: item,
    );

    if (widget.isStreaming || !widget.animateEntry) return tapped;
    if (MediaQuery.disableAnimationsOf(context)) return tapped;
    return tapped.animate().slideY(
      begin: 0.05,
      end: 0,
      duration: AppDurations.durationFast,
      curve: AppDurations.curveStandard,
    );
  }

  Widget _buildUserBubble(BuildContext context, AppStrings strings) {
    final scheme = Theme.of(context).colorScheme;
    final maxWidth = math.min(
      MediaQuery.sizeOf(context).width * 0.78,
      AppSizes.bubbleMaxWidth,
    );
    final radius = AppSizes.radiusBubble;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pageGutter,
        vertical: AppSizes.spaceXxs + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Container(
                key: const ValueKey('chat-bubble-user'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceMd,
                  vertical: AppSizes.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.userBubbleBgFor(context),
                  border: Border.all(
                    color: AppColors.userBubbleBorderFor(context),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(radius),
                    topRight: Radius.circular(radius),
                    bottomLeft: Radius.circular(radius),
                    bottomRight: const Radius.circular(AppSizes.bubbleTail),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BubbleContent(
                      message: widget.message,
                      isUser: true,
                      isStreaming: false,
                      strings: strings,
                    ),
                    if (widget.message.isVoice) ...[
                      const SizedBox(height: 4),
                      _InlineMetaBadge(
                        icon: Icons.mic_none_rounded,
                        label: strings.chatVoiceBadge,
                        color: AppColors.bubbleUserOnFor(context).withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          _buildTimestamp(
            context,
            leftPadding: 0,
            rightPadding: 4,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildEditorialThread(BuildContext context, AppStrings strings) {
    final scheme = Theme.of(context).colorScheme;
    final maxWidth = math.min(
      MediaQuery.sizeOf(context).width - AppSizes.pageGutter * 2,
      AppSizes.bubbleMaxWidth,
    );
    final personaName = widget.persona?.name ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pageGutter,
        vertical: AppSizes.spaceXs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: const ValueKey('chat-bubble-assistant'),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: widget.message.isBlocked
                          ? scheme.outlineVariant
                          : scheme.secondary.withValues(alpha: 0.65),
                      width: 2,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(
                  left: AppSizes.spaceSm,
                  top: 2,
                  bottom: 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        personaAvatar(
                          context,
                          name: widget.persona?.name,
                          avatarId: widget.persona?.avatarId,
                          size: 24,
                        ),
                        if (personaName.isNotEmpty) ...[
                          const SizedBox(width: AppSizes.spaceXs),
                          Expanded(
                            child: Text(
                              personaName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleSmall(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ] else
                          const Spacer(),
                        if (widget.message.isBlocked)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSizes.spaceXxs,
                            ),
                            child: _InlineMetaBadge(
                              icon: Icons.shield_outlined,
                              label: strings.chatSafetyNoticeBadge,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (widget.onSpeak != null)
                          SpeakerButton(
                            isSpeaking: widget.isSpeaking,
                            isLoading: widget.isLoadingSpeak,
                            onTap: widget.onSpeak,
                            semanticLabel: widget.speakerLabel,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _BubbleContent(
                      message: widget.message,
                      isUser: false,
                      isStreaming: widget.isStreaming,
                      strings: strings,
                    ),
                  ],
                ),
              ),
              _buildTimestamp(
                context,
                leftPadding: AppSizes.spaceSm + 2,
                rightPadding: 0,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimestamp(
    BuildContext context, {
    required double leftPadding,
    required double rightPadding,
    required Color color,
  }) {
    return AnimatedSize(
      duration: AppDurations.durationFast,
      curve: AppDurations.curveStandard,
      child: _showTimestamp
          ? Padding(
              padding: EdgeInsets.only(
                top: AppSizes.spaceXxs,
                left: leftPadding,
                right: rightPadding,
              ),
              child: Text(
                DateFormatter.formatTime(widget.message.timestamp),
                style: AppTextStyles.timestamp(color: color),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _InlineMetaBadge extends StatelessWidget {
  const _InlineMetaBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label, style: AppTextStyles.timestamp(color: color)),
      ],
    );
  }
}

class _BubbleContent extends StatelessWidget {
  const _BubbleContent({
    required this.message,
    required this.isUser,
    required this.isStreaming,
    required this.strings,
  });

  /// `![alt](url)` — dibuang agar model tidak bisa memicu fetch gambar.
  static final RegExp _markdownImagePattern = RegExp(r'!\[[^\]]*\]\([^)]*\)');

  final Message message;
  final bool isUser;
  final bool isStreaming;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final text = message.content.isEmpty ? '...' : message.content;
    final textColor = isUser
        ? AppColors.bubbleUserOnFor(context)
        : Theme.of(context).colorScheme.onSurface;

    if (isUser) {
      return Text(text, style: AppTextStyles.bubbleText(color: textColor));
    }
    final sanitized = _markdownImagePattern.hasMatch(text)
        ? text.replaceAll(_markdownImagePattern, '')
        : text;
    return GptMarkdown(
      sanitized,
      style: AppTextStyles.bubbleText(color: textColor),
      html: false,
      isStreaming: isStreaming,
      imageBuilder: (_, _, _, _) => const SizedBox.shrink(),
      onLinkTap: (url, _) {
        if (url.trim().isEmpty) return;
        unawaited(Clipboard.setData(ClipboardData(text: url)));
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(strings.chatLinkCopied),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }
}
