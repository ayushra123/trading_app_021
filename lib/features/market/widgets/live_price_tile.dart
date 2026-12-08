import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../core/constants/stocks_catalog.dart';
import '../../../core/models/stock_tick.dart';
import '../../../core/utils/formatters.dart';

/// A single stock row that subscribes ONLY to its own symbol's
/// [ValueListenable<StockTick>].
///
/// Wrapped in a [RepaintBoundary] so green/red price-tick flashes at 50+ ticks/s
/// never trigger repaints or rebuilds in sibling rows.
class LivePriceTile extends StatefulWidget {
  const LivePriceTile({
    super.key,
    required this.symbol,
    required this.tickListenable,
    required this.onTap,
    this.trailing,
    this.showSector = false,
  });

  final String symbol;
  final ValueListenable<StockTick> tickListenable;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showSector;

  @override
  State<LivePriceTile> createState() => _LivePriceTileState();
}

class _LivePriceTileState extends State<LivePriceTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  late StockTick _tick;
  Color _flashColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _tick = widget.tickListenable.value;
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    widget.tickListenable.addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant LivePriceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tickListenable != widget.tickListenable) {
      oldWidget.tickListenable.removeListener(_onTick);
      _tick = widget.tickListenable.value;
      _flashColor = Colors.transparent;
      _flashController.reset();
      widget.tickListenable.addListener(_onTick);
    }
  }

  void _onTick() {
    final next = widget.tickListenable.value;
    if (next == _tick) return;

    if (next.direction == PriceDirection.up) {
      _flashColor = AppColors.gain;
      _flashController.forward(from: 0.0);
    } else if (next.direction == PriceDirection.down) {
      _flashColor = AppColors.loss;
      _flashController.forward(from: 0.0);
    }

    if (mounted) {
      setState(() {
        _tick = next;
      });
    }
  }

  @override
  void dispose() {
    widget.tickListenable.removeListener(_onTick);
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = StocksCatalog.infoFor(widget.symbol);
    final isUp = _tick.change.paise >= 0;
    final changeColor = _tick.change.paise == 0
        ? AppColors.textSecondary
        : (isUp ? AppColors.gain : AppColors.loss);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flashController,
        builder: (context, child) {
          final t = 1.0 - _flashController.value;
          final alpha = (t * 42).round().clamp(0, 42);
          final bgColor = _flashController.isAnimating && alpha > 0
              ? _flashColor.withAlpha(alpha)
              : Colors.transparent;
          return ColoredBox(color: bgColor, child: child);
        },
        child: InkWell(
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            info.symbol,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: 0.2,
                            ),
                          ),
                          if (widget.showSector) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                info.sector,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        info.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_tick.direction != PriceDirection.unchanged)
                          Padding(
                            padding: const EdgeInsets.only(right: 3),
                            child: Icon(
                              _tick.direction == PriceDirection.up
                                  ? Icons.arrow_drop_up
                                  : Icons.arrow_drop_down,
                              size: 18,
                              color: _tick.direction == PriceDirection.up
                                  ? AppColors.gain
                                  : AppColors.loss,
                            ),
                          ),
                        Text(
                          Formatters.formatInr(_tick.ltp),
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${Formatters.formatSignedAmount(_tick.change)} (${Formatters.formatPercent(_tick.changePercent)})',
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: changeColor,
                      ),
                    ),
                  ],
                ),
                if (widget.trailing != null) ...[
                  const SizedBox(width: 8),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
