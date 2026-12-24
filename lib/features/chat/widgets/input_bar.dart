// Fitur Chat (FR-06) — input bar datar hairline (text + mic + send + HUD rekam).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens/app_durations.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';

class InputBar extends ConsumerStatefulWidget {
  const InputBar({
    super.key,
    required this.onSend,
    this.enabled = true,
    this.isTyping = false,
    this.isListening = false,
    this.isTranscribing = false,
    this.maxLength = 2000,
    this.onMicTap,
    this.onCancelRecording,
    this.onStop,
    this.controller,
    this.focusNode,
  });

  final void Function(String text) onSend;
  final bool enabled;
  final bool isTyping;
  final bool isListening;
  final bool isTranscribing;
  final int maxLength;
  final VoidCallback? onMicTap;
  final VoidCallback? onCancelRecording;
  final VoidCallback? onStop;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  @override
  ConsumerState<InputBar> createState() => _InputBarState();
}

class _InputBarState extends ConsumerState<InputBar> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSend(text);
    _controller.clear();
  }

  void _handleMicTap() {
    if (widget.onMicTap != null) {
      widget.onMicTap!();
    } else {
      final strings = ref.read(appStringsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.chatSttUnavailable),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.spaceMd,
        0,
        AppSizes.spaceMd,
        AppSizes.spaceXs,
      ),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(
          color: widget.isListening ? scheme.primary : scheme.outlineVariant,
          width: widget.isListening ? 1.5 : 1,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.isListening)
              _RecordingHud(
                label: strings.chatRecordingLabel,
                cancelLabel: strings.chatRecordingCancel,
                onCancel: widget.onCancelRecording,
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _MicButton(
                  isListening: widget.isListening,
                  isTranscribing: widget.isTranscribing,
                  onTap: (widget.enabled && !widget.isTranscribing)
                      ? _handleMicTap
                      : null,
                  semanticLabel: widget.isTranscribing
                      ? strings.speechTranscribing
                      : (widget.isListening
                            ? strings.chatMicStop
                            : strings.chatMicStart),
                ),
                const SizedBox(width: AppSizes.spaceXs),
                Expanded(
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        control: true,
                      ): _handleSend,
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        meta: true,
                      ): _handleSend,
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.chatInputHeight - 8,
                        maxHeight: AppSizes.inputMaxHeight,
                      ),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        enabled: widget.enabled,
                        maxLines: null,
                        maxLength: widget.maxLength,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: AppTextStyles.bubbleText(
                          color: scheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: widget.isTranscribing
                              ? strings.speechTranscribing
                              : strings.chatInputHint,
                          hintStyle: AppTextStyles.inputHint(
                            color: scheme.onSurfaceVariant,
                          ),
                          counterText: null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceSm,
                            vertical: AppSizes.spaceSm,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                        buildCounter:
                            (_, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) =>
                                currentLength >=
                                    (widget.maxLength * 0.9).round()
                                ? Text(
                                    '$currentLength/${widget.maxLength}',
                                    style: AppTextStyles.timestamp(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  )
                                : null,
                        onSubmitted: (_) => _handleSend(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.spaceXs),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (_, value, _) {
                    final canSend =
                        value.text.trim().isNotEmpty && widget.enabled;
                    return _SendButton(
                      isStop: widget.isTyping,
                      semanticLabel: widget.isTyping
                          ? strings.chatStop
                          : strings.chatSend,
                      onTap: widget.isTyping
                          ? widget.onStop
                          : (canSend ? _handleSend : null),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Strip HUD perekaman suara langsung dengan timer durasi & tombol Batal.
class _RecordingHud extends StatefulWidget {
  const _RecordingHud({
    required this.label,
    required this.cancelLabel,
    this.onCancel,
  });

  final String label;
  final String cancelLabel;
  final VoidCallback? onCancel;

  @override
  State<_RecordingHud> createState() => _RecordingHudState();
}

class _RecordingHudState extends State<_RecordingHud> {
  Timer? _timer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatElapsed(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: '${widget.label} ${_formatElapsed(_elapsedSeconds)}',
      child: Container(
        key: const ValueKey('voice-recording-hud'),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.spaceSm,
          vertical: AppSizes.spaceXxs + 2,
        ),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scheme.error,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSizes.spaceXs),
            Expanded(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall(
                  color: scheme.onPrimaryContainer,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppSizes.spaceXs),
            Text(
              _formatElapsed(_elapsedSeconds),
              style: AppTextStyles.timestamp(
                color: scheme.onPrimaryContainer,
              ),
            ),
            if (widget.onCancel != null) ...[
              const SizedBox(width: AppSizes.spaceXs),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: widget.onCancel,
                child: Text(
                  widget.cancelLabel,
                  style: AppTextStyles.caption(
                    color: scheme.error,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MicButton extends StatefulWidget {
  const _MicButton({
    required this.isListening,
    this.isTranscribing = false,
    required this.onTap,
    required this.semanticLabel,
  });

  final bool isListening;
  final bool isTranscribing;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool _motionOk = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ok = !MediaQuery.disableAnimationsOf(context);
    if (ok == _motionOk) return;
    _motionOk = ok;
    if (ok && widget.isListening) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(_MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_motionOk) return;
    if (widget.isListening && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isListening && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = widget.onTap != null;
    final listening = widget.isListening;
    final iconColor = listening
        ? scheme.primary
        : (active
              ? scheme.onSurfaceVariant
              : scheme.onSurfaceVariant.withValues(alpha: 0.4));

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
    );

    final button = SizedBox(
      width: AppSizes.touchTarget,
      height: AppSizes.touchTarget,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          customBorder: shape,
          child: Center(
            child: AnimatedContainer(
              duration: AppDurations.durationFast,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                color: listening
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerLow,
                border: Border.all(
                  color: listening ? scheme.primary : scheme.outlineVariant,
                  width: listening ? 1.5 : 1,
                ),
              ),
              child: widget.isTranscribing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    )
                  : Icon(
                      listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      color: iconColor,
                      size: 20,
                    ),
            ),
          ),
        ),
      ),
    );

    if (!listening || !_motionOk) {
      return Semantics(button: true, label: widget.semanticLabel, child: button);
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 40 + 8 * t,
                height: 40 + 8 * t,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSm + 2),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.4 * (1 - t)),
                    width: 1.5,
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: button,
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({this.onTap, this.isStop = false, this.semanticLabel});

  final VoidCallback? onTap;
  final bool isStop;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final active = onTap != null || isStop;
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
    );
    final button = SizedBox(
      width: AppSizes.touchTarget,
      height: AppSizes.touchTarget,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Center(
            child: AnimatedContainer(
              duration: AppDurations.durationFast,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                color: active
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.06),
              ),
              alignment: Alignment.center,
              child: Icon(
                isStop ? Icons.stop_rounded : Icons.send_rounded,
                color: active
                    ? scheme.onPrimary
                    : scheme.onSurface.withValues(alpha: 0.38),
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
    if (semanticLabel == null) return button;
    return Semantics(
      button: true,
      enabled: active,
      label: semanticLabel,
      child: ExcludeSemantics(child: button),
    );
  }
}
