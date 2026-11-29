import 'package:flutter/material.dart';

import '../../../../core/constants/currency_config.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../themes/app_colors.dart';

class DateSectionHeader extends StatelessWidget {
  const DateSectionHeader({
    super.key,
    required this.date,
    required this.netMinorUnits,
    required this.currency,
  });

  final DateTime date;
  final int netMinorUnits;
  final CurrencyConfig currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.cashFlowColors;
    final textTheme = Theme.of(context).textTheme;
    final netColor = netMinorUnits >= 0 ? colors.cashIn : colors.cashOut;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Text(
            DateFormatter.groupHeader(date),
            style: textTheme.labelMedium?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Text(
            CurrencyFormatter.format(
              netMinorUnits,
              currency,
              showSign: true,
            ),
            style: textTheme.labelMedium?.copyWith(
              color: netColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
