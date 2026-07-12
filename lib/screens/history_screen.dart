import 'package:flutter/material.dart';

import '../i18n/app_controller.dart';
import '../utils/format.dart';
import '../data/repo.dart';
import '../models/models.dart';
import 'day_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DaySummary>>(
      future: Repo.instance.getHistory(limit: 120),
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(context.t('history.title'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final days = snap.data!;
        return Scaffold(
          appBar: AppBar(title: Text(context.t('history.title'))),
          body: days.isEmpty
              ? Center(child: Text(context.t('history.empty')))
              : ListView.separated(
                  itemCount: days.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final summary = days[index];
                    final date = DateTime.parse(summary.day);
                    return ListTile(
                      title: Text(Fmt.dayTitle(date)),
                      subtitle: Text(
                        '${summary.kcal.toStringAsFixed(0)} ${context.t('common.kcal')} • '
                        '${Fmt.litersFromMl(summary.waterMl)} ${context.t('common.liters')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DayDetailScreen(day: summary.day),
                          ),
                        );
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}
