import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/constants/stocks_catalog.dart';
import '../../core/models/order.dart';
import '../../core/models/stock_tick.dart';
import '../../core/utils/formatters.dart';
import 'order_confirmation_screen.dart';

/// Feature 3: Buy/Sell Ticket.
///
/// Displays live LTP and real-time projected order value (quantity × LTP),
/// validates inline against available margin (Buy) or held shares (Sell),
/// and executes atomically at the exact live LTP upon submission.
class BuySellSheet extends StatefulWidget {
  const BuySellSheet({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  static Future<void> show(
    BuildContext context, {
    required String symbol,
    OrderSide initialSide = OrderSide.buy,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BuySellSheet(
        symbol: symbol,
        initialSide: initialSide,
      ),
    );
  }

  @override
  State<BuySellSheet> createState() => _BuySellSheetState();
}

class _BuySellSheetState extends State<BuySellSheet> {
  late OrderSide _side;
  late final TextEditingController _qtyController;
  bool _hasInteracted = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
    _qtyController = TextEditingController(text: '1');
    _qtyController.addListener(_onQtyChanged);
  }

  void _onQtyChanged() {
    if (mounted) {
      setState(() {
        _hasInteracted = true;
        _submitError = null;
      });
    }
  }

  void _incrementQty(int delta) {
    final current = int.tryParse(_qtyController.text.trim()) ?? 0;
    final next = (current + delta).clamp(1, 999999);
    _qtyController.text = next.toString();
    _qtyController.selection = TextSelection.collapsed(
      offset: _qtyController.text.length,
    );
  }

  void _setMaxQty(int maxQty) {
    if (maxQty <= 0) return;
    _qtyController.text = maxQty.toString();
    _qtyController.selection = TextSelection.collapsed(
      offset: _qtyController.text.length,
    );
  }

  void _submit() {
    final scope = AppScope.of(context);
    final result = scope.portfolioController.placeOrder(
      symbol: widget.symbol,
      side: _side,
      rawQuantity: _qtyController.text,
    );

    if (!result.isSuccess) {
      setState(() {
        _hasInteracted = true;
        _submitError = result.errorMessage;
      });
      return;
    }

    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(order: result.order!),
      ),
    );
  }

  @override
  void dispose() {
    _qtyController.removeListener(_onQtyChanged);
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final marketFeed = scope.marketFeed;
    final portfolio = scope.portfolioController;
    final info = StocksCatalog.infoFor(widget.symbol);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: ValueListenableBuilder<StockTick>(
          valueListenable: marketFeed.notifierFor(widget.symbol),
          builder: (context, tick, _) {
          return ListenableBuilder(
            listenable: portfolio,
            builder: (context, _) {
              final heldQty = portfolio.heldQuantity(widget.symbol);
              final validation = portfolio.validateOrder(
                symbol: widget.symbol,
                side: _side,
                rawQuantity: _qtyController.text,
                currentLtp: tick.ltp,
              );

              final isBuy = _side == OrderSide.buy;
              final sideColor = isBuy ? AppColors.gain : AppColors.loss;
              final inlineError = _submitError ??
                  (_hasInteracted || !validation.isValid
                      ? validation.errorMessage
                      : null);

              final maxBuyQty = tick.ltp.paise > 0
                  ? portfolio.walletBalance.paise ~/ tick.ltp.paise
                  : 0;
              final maxQty = isBuy ? maxBuyQty : heldQty;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              info.symbol,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              info.name,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'LIVE LTP',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            Formatters.formatInr(tick.ltp),
                            style: AppTheme.tabularNumber.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${Formatters.formatSignedAmount(tick.change)} (${Formatters.formatPercent(tick.changePercent)})',
                            style: AppTheme.tabularNumber.copyWith(
                              fontSize: 11,
                              color: tick.change.paise >= 0
                                  ? AppColors.gain
                                  : AppColors.loss,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Buy / Sell side toggle
                  Row(
                    children: [
                      Expanded(
                        child: _SideButton(
                          label: 'BUY',
                          selected: isBuy,
                          activeColor: AppColors.gain,
                          onTap: () => setState(() {
                            _side = OrderSide.buy;
                            _submitError = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SideButton(
                          label: 'SELL',
                          selected: !isBuy,
                          activeColor: AppColors.loss,
                          onTap: () => setState(() {
                            _side = OrderSide.sell;
                            _submitError = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Quantity input
                  TextField(
                    controller: _qtyController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    style: AppTheme.tabularNumber.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Quantity (Market Order)',
                      hintText: 'Enter whole number of shares',
                      suffixText: 'shares',
                      errorText: inlineError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Quick quantity chips
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('+1'),
                        onPressed: () => _incrementQty(1),
                        visualDensity: VisualDensity.compact,
                      ),
                      ActionChip(
                        label: const Text('+5'),
                        onPressed: () => _incrementQty(5),
                        visualDensity: VisualDensity.compact,
                      ),
                      ActionChip(
                        label: const Text('+10'),
                        onPressed: () => _incrementQty(10),
                        visualDensity: VisualDensity.compact,
                      ),
                      ActionChip(
                        label: Text(isBuy ? 'Max ($maxQty)' : 'All ($heldQty)'),
                        onPressed: maxQty > 0 ? () => _setMaxQty(maxQty) : null,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Order summary panel
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Projected Order Value',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              validation.orderValue != null
                                  ? Formatters.formatInr(validation.orderValue!)
                                  : '—',
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isBuy ? 'Available Margin' : 'Quantity Held',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              isBuy
                                  ? Formatters.formatInr(portfolio.walletBalance)
                                  : '$heldQty shares',
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: validation.isValid ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: sideColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.surfaceElevated,
                      disabledForegroundColor: AppColors.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      isBuy
                          ? 'Place BUY Order'
                          : 'Place SELL Order',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor.withAlpha(38) : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? activeColor : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: selected ? activeColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
