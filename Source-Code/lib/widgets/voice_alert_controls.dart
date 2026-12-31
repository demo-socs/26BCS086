import 'package:material_ui/material_ui.dart';

import '../services/voice_alert_service.dart';

/// Compact floating pill displayed whenever a voice safety callout is active.
class VoiceAlertBanner extends StatelessWidget {
  const VoiceAlertBanner({
    super.key,
    required this.alert,
    required this.onStop,
  });

  final SpokenVoiceAlert alert;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = alert.category == VoiceAlertCategory.followingDistance
        ? const Color(0xFFF59E0B)
        : const Color(0xFF2DD4BF);

    return Semantics(
      liveRegion: true,
      label: 'Voice alert: ${alert.message}',
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFF0C1829),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.75), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.record_voice_over_rounded,
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'VOICE ALERT • ${alert.category.label.toUpperCase()}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '"${alert.message}"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: onStop,
                tooltip: 'Dismiss voice alert',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a modal bottom sheet to configure and preview Laneless voice alerts.
Future<void> showVoiceAlertSettingsSheet(
  BuildContext context,
  VoiceAlertService voiceAlerts,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _VoiceAlertSettingsSheet(
      voiceAlerts: voiceAlerts,
    ),
  );
}

class _VoiceAlertSettingsSheet extends StatelessWidget {
  const _VoiceAlertSettingsSheet({required this.voiceAlerts});

  final VoiceAlertService voiceAlerts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AnimatedBuilder(
      animation: voiceAlerts,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.record_voice_over_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Voice Alerts',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: voiceAlerts.enabled,
                    onChanged: voiceAlerts.setEnabled,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Spoken callouts notify you without taking your eyes off the road.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              // Alert category switches.
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Lane Drift Warnings',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Call out left or right departures'),
                value: voiceAlerts.laneDriftEnabled,
                onChanged: voiceAlerts.enabled
                    ? voiceAlerts.setLaneDriftEnabled
                    : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Following Distance Warnings',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Warn when headway becomes unsafe'),
                value: voiceAlerts.followingDistanceEnabled,
                onChanged: voiceAlerts.enabled
                    ? voiceAlerts.setFollowingDistanceEnabled
                    : null,
              ),
              const SizedBox(height: 12),

              // Prompt style selector.
              Text(
                'Prompt Style',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: VoicePromptStyle.values.map((style) {
                  return ChoiceChip(
                    label: Text(style.label),
                    selected: voiceAlerts.style == style,
                    onSelected: voiceAlerts.enabled
                        ? (_) => voiceAlerts.setStyle(style)
                        : null,
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Volume slider.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Voice Volume',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${(voiceAlerts.volume * 100).round()}%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Slider(
                value: voiceAlerts.volume,
                onChanged: voiceAlerts.enabled ? voiceAlerts.setVolume : null,
              ),

              // Speech rate slider.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Speech Pace',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${voiceAlerts.speechRate.toStringAsFixed(1)}x',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Slider(
                min: 0.5,
                max: 1.5,
                value: voiceAlerts.speechRate,
                onChanged:
                    voiceAlerts.enabled ? voiceAlerts.setSpeechRate : null,
              ),
              const SizedBox(height: 12),

              // Preview buttons.
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: voiceAlerts.enabled
                          ? () => voiceAlerts.previewVoice(
                                category: VoiceAlertCategory.laneDrift,
                              )
                          : null,
                      icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                      label: const Text('Test Lane'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: voiceAlerts.enabled
                          ? () => voiceAlerts.previewVoice(
                                category: VoiceAlertCategory.followingDistance,
                              )
                          : null,
                      icon: const Icon(Icons.straighten_rounded, size: 18),
                      label: const Text('Test Gap'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Recent voice callouts log.
              if (voiceAlerts.history.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Voice Callouts',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: voiceAlerts.clearHistory,
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                for (final item in voiceAlerts.history.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.volume_up_outlined,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '"${item.message}"',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.formattedTime,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 6),
              Text(
                'Demo mode displays spoken callouts and plays an alert tone. Attach a TTS engine (e.g., flutter_tts) via VoiceAlertService.speechHandler for live synthesized voice.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
