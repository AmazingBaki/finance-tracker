import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'imports_controller.dart';

class StatementHistoryScreen extends StatefulWidget {
  const StatementHistoryScreen({super.key});

  @override
  State<StatementHistoryScreen> createState() => _StatementHistoryScreenState();
}

class _StatementHistoryScreenState extends State<StatementHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ImportsController>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final imports = context.watch<ImportsController>();
    final currencyFmt = NumberFormat.currency(symbol: 'сом');

    return Scaffold(
      appBar: AppBar(title: const Text('История импортов')),
      body: imports.isLoading
          ? const Center(child: CircularProgressIndicator())
          : imports.history.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsRegular.clockCounterClockwise,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Пока нет импортированных выписок',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => imports.loadHistory(),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: imports.history.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = imports.history[index];
                  String dateFormatted = '';
                  if (item.createdAt != null) {
                    try {
                      dateFormatted = DateFormat(
                        'd MMMM y, HH:mm',
                        'ru',
                      ).format(DateTime.parse(item.createdAt!).toLocal());
                    } catch (_) {
                      try {
                        dateFormatted = DateFormat('dd.MM.yyyy HH:mm')
                            .format(DateTime.parse(item.createdAt!).toLocal());
                      } catch (_) {
                        dateFormatted = item.createdAt!;
                      }
                    }
                  }

                  return Card(
                    elevation: 1.5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                item.fileName.endsWith('.xlsx') ||
                                        item.fileName.endsWith('.xls')
                                    ? PhosphorIconsRegular.table
                                    : PhosphorIconsRegular.fileText,
                                color: Theme.of(context).primaryColor,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.fileName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.bankDisplayName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue.shade900,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (item.accountName != null)
                            Text(
                              'Счёт: ${item.accountName}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          Text(
                            'Дата импорта: $dateFormatted',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Импортировано: ${item.importedCount} из ${item.totalRows}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              if (item.skippedCount > 0)
                                Text(
                                  'Пропущено: ${item.skippedCount}',
                                  style: const TextStyle(
                                    color: Colors.orange,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Приход: +${currencyFmt.format(item.totalIncome)}',
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Расход: -${currencyFmt.format(item.totalExpense)}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
