import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/currency_config.dart';
import '../core/utils/currency_formatter.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class CsvExportService {
  CsvExportService._();

  static String buildCsvContent({
    required List<CashTransaction> transactions,
    required Map<String, CashCategory> categoriesById,
    required CurrencyConfig currency,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Date,Time,Type,Description,Category,Payment Method,Amount (${currency.code}),Notes',
    );

    final dateFmt = DateFormat('yyyy-MM-dd');
    final timeFmt = DateFormat('HH:mm');

    for (final tx in transactions) {
      final categoryName = categoriesById[tx.categoryId]?.name ?? 'Other';
      final amountText = CurrencyFormatter.formatForInput(
        tx.amountMinorUnits,
        currency,
      );
      final row = [
        dateFmt.format(tx.dateTime),
        timeFmt.format(tx.dateTime),
        tx.type.label,
        tx.description,
        categoryName,
        tx.paymentMethod.label,
        amountText,
        tx.notes ?? '',
      ].map(_escapeCsvField).join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }

  static Future<File> writeCsvFile({
    required List<CashTransaction> transactions,
    required Map<String, CashCategory> categoriesById,
    required CurrencyConfig currency,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(exportDir.path, 'cashflow_export_$timestamp.csv'));
    final content = buildCsvContent(
      transactions: transactions,
      categoriesById: categoriesById,
      currency: currency,
    );
    return file.writeAsString(content);
  }

  static String _escapeCsvField(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
