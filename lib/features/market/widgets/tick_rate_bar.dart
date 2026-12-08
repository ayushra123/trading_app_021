import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../services/market_feed_service.dart';

/// Compact debug/stress-test control bar for adjusting mock feed frequency
/// (1/s, 2/s, 5/s = 50 ticks/s total, 10/s = 100 ticks/s total) and pause/resume.
class TickRateBar extends StatelessWidget {
  const TickRateBar({
    super.key,
    required this.marketFeed,
  });

  final MarketFeedService marketFeed;

  static const List<int> _presets = [1, 2, 5, 10];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: marketFeed.isRunningNotifier,
            builder: (context, isRunning, _) {
              return InkWell(
                onTap: marketFeed.toggleRunning,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: (isRunning ? AppColors.gain : AppColors.textSecondary)
                        .withAlpha(28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 15,
                        color: isRunning
                            ? AppColors.gain
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isRunning ? 'LIVE' : 'PAUSED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: isRunning
                              ? AppColors.gain
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: marketFeed.tickRateNotifier,
              builder: (context, rate, _) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _presets.map((preset) {
                      final selected = rate == preset;
                      final total = preset * 10;
                      final label = preset >= 5
                          ? '$preset/s ($total/s)'
                          : '$preset/s';
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          onSelected: (_) =>
                              marketFeed.setTicksPerSecondPerStock(preset),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                          selectedColor: AppColors.accent,
                          backgroundColor: AppColors.surfaceElevated,
                          side: BorderSide(
                            color: selected
                                ? AppColors.accent
                                : AppColors.border,
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
