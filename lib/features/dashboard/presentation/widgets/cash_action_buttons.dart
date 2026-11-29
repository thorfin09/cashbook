import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../themes/app_colors.dart';
import '../../../../widgets/press_scale_button.dart';

class CashActionButtons extends StatelessWidget {
  const CashActionButtons({
    super.key,
    required this.onCashIn,
    required this.onCashOut,
  });

  final VoidCallback onCashIn;
  final VoidCallback onCashOut;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;

    return Row(
      children: [
        Expanded(
          child: PressScaleButton(
            onTap: onCashIn,
            child: Container(
              height: 58,
              decoration: BoxDecoration(
                color: colors.cashIn,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: colors.cashIn.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.plus, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'CASH IN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: PressScaleButton(
            onTap: onCashOut,
            child: Container(
              height: 58,
              decoration: BoxDecoration(
                color: colors.cashOut,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: colors.cashOut.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.minus, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'CASH OUT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
