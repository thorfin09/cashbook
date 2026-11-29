import 'package:flutter/material.dart';

import '../core/constants/currency_config.dart';
import '../core/utils/currency_formatter.dart';

class AnimatedCurrencyCounter extends StatefulWidget {
  const AnimatedCurrencyCounter({
    super.key,
    required this.amountMinorUnits,
    required this.currency,
    this.style,
    this.showSign = false,
    this.duration = const Duration(milliseconds: 420),
    this.curve = Curves.easeOutCubic,
  });

  final int amountMinorUnits;
  final CurrencyConfig currency;
  final TextStyle? style;
  final bool showSign;
  final Duration duration;
  final Curve curve;

  @override
  State<AnimatedCurrencyCounter> createState() =>
      _AnimatedCurrencyCounterState();
}

class _AnimatedCurrencyCounterState extends State<AnimatedCurrencyCounter> {
  late int _previousAmount;

  @override
  void initState() {
    super.initState();
    _previousAmount = widget.amountMinorUnits;
  }

  @override
  void didUpdateWidget(covariant AnimatedCurrencyCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountMinorUnits != widget.amountMinorUnits) {
      _previousAmount = oldWidget.amountMinorUnits;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: _previousAmount, end: widget.amountMinorUnits),
      duration: widget.duration,
      curve: widget.curve,
      builder: (context, animatedMinorUnits, _) {
        return Text(
          CurrencyFormatter.format(
            animatedMinorUnits,
            widget.currency,
            showSign: widget.showSign,
          ),
          style: widget.style?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}
