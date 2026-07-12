import 'package:flutter/material.dart';

import '../i18n/app_controller.dart';
import '../utils/format.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';

class DayDetailScreen extends StatelessWidget {
  final String day;

  const DayDetailScreen({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([
        Repo.instance.getFoodEntries(day),
        Repo.instance.getConsumedCalories(day),
        Repo.instance.getConsumedWaterMl(day),
        Repo.instance.getCategories(),
        Repo.instance.getCategoryTargets(),
        Repo.instance.getConsumedGramsByCategory(day),
      ]),
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(context.t('day.title'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final entries = snap.data![0] as List<FoodEntry>;
        final kcal = snap.data![1] as double;
        final waterMl = snap.data![2] as int;
        final cats = snap.data![3] as List<Category>;
        final targets = snap.data![4] as List<CategoryTarget>;
        final gramsByCat = snap.data![5] as Map<int, double>;

        final targetsMap = {for (final t in targets) t.categoryId: t.targetGrams};
        final catsMap = {for (final c in cats) c.id: c.name};
        final dt = DateTime.parse(day);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              context.t('day.titleDate', {'date': Fmt.dayTitle(dt)}),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('day.summary'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.t(
                          'day.calories',
                          {'value': kcal.toStringAsFixed(0)},
                        ),
                      ),
                      Text(
                        context.t(
                          'day.water',
                          {'value': Fmt.litersFromMl(waterMl)},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('day.categories'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (targetsMap.isEmpty) Text(context.t('day.targetsMissing')),
                      ...targetsMap.entries.map((entry) {
                        final categoryId = entry.key;
                        final targetGrams = entry.value;
                        final sourceName = catsMap[categoryId] ?? context.t('common.category');
                        final name = localizedCategoryName(context, sourceName);
                        final consumedGrams = gramsByCat[categoryId] ?? 0.0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(name)),
                                  Text(
                                    '${Fmt.grams(consumedGrams)} / $targetGrams ${context.t('common.grams')}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: (consumedGrams / targetGrams).clamp(0.0, 1.0),
                                minHeight: 10,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.t('day.entries'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (entries.isEmpty) Text(context.t('day.noEntries')),
              ...entries.map(
                (entry) => Card(
                  child: ListTile(
                    title: Text(entry.productName),
                    subtitle: Text(
                      '${Fmt.grams(entry.grams)} ${context.t('common.grams')} • '
                      '${entry.kcal.toStringAsFixed(0)} ${context.t('common.kcal')}',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
