import 'package:flutter/material.dart';
import '../i18n/app_controller.dart';
import '../utils/format.dart';
import '../i18n/localized_values.dart';
import '../utils/ui.dart';
import '../data/repo.dart';
import '../models/models.dart';
import 'settings_screen.dart';
import 'history_screen.dart';
import '../data/backup.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late String day;

  @override
  void initState() {
    super.initState();
    day = Fmt.dayKey(DateTime.now());
  }

  Future<void> _openMenu(String v) async {
    if (v == 'settings') {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
      setState(() {});
    } else if (v == 'history') {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
      setState(() {});
    } else if (v == 'export') {
      final include = await _askIncludeHistory();
      if (!mounted) return;
      if (include == null) return;
      final path = await Backup.exportJson(
        includeHistory: include,
        dialogTitle: context.t('backup.saveDialog'),
      );
      if (!mounted || path == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('today.backupSaved'))),
      );
    } else if (v == 'import') {
      final replace = await _askReplaceAll();
      if (!mounted) return;
      if (replace == null) return;
      try {
        final imported = await Backup.importJson(
          replaceAll: replace,
          dialogTitle: context.t('backup.pickDialog'),
          readError: context.t('backup.readError'),
          invalidFormatError: context.t('backup.invalidFormat'),
          unsupportedVersionError: context.t('backup.unsupportedVersion'),
        );
        if (!mounted || !imported) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('today.backupImported'))),
        );
        setState(() {});
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('common.error', {'error': e}))),
        );
      }
    }
  }

  Future<bool?> _askReplaceAll() async {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t('today.importTitle')),
        content: Text(context.t('today.importQuestion')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('today.merge'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('today.replaceAll'))),
        ],
      ),
    );
  }

  Future<bool?> _askIncludeHistory() async {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t('today.exportTitle')),
        content: Text(context.t('today.exportQuestion')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('today.withoutHistory'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('today.withHistory'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([
        Repo.instance.getSettings(),
        Repo.instance.getFoodEntries(day),
        Repo.instance.getConsumedCalories(day),
        Repo.instance.getConsumedWaterMl(day),
        Repo.instance.getCategories(),
        Repo.instance.getCategoryTargets(),
        Repo.instance.getConsumedGramsByCategory(day),
      ]),
      builder: (context, snap) {
        final loading = !snap.hasData;
        if (loading) {
          return Scaffold(
            appBar: AppBar(
              title: Text(context.t('today.title')),
              actions: [
                PopupMenuButton<String>(
                  onSelected: _openMenu,
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'settings', child: Text(context.t('common.settings'))),
                    PopupMenuItem(value: 'history', child: Text(context.t('common.history'))),
                    PopupMenuDivider(),
                    PopupMenuItem(value: 'export', child: Text(context.t('today.exportBackup'))),
                    PopupMenuItem(value: 'import', child: Text(context.t('today.importBackup'))),
                  ],
                ),
              ],
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final settings = snap.data![0] as Settings;
        final entries = snap.data![1] as List<FoodEntry>;
        final consumedCalories = snap.data![2] as double;
        final consumedWaterMl = snap.data![3] as int;
        final categories = snap.data![4] as List<Category>;
        final targets = snap.data![5] as List<CategoryTarget>;
        final gramsByCat = snap.data![6] as Map<int, double>;

        final targetsMap = {for (final t in targets) t.categoryId: t.targetGrams};
        final catsMap = {for (final c in categories) c.id: c};

        final calDelta = consumedCalories - settings.targetCalories;
        final calColor = Ui.statusColor(delta: calDelta, tol: settings.calTolerance, warn: settings.calWarning);

        final waterDelta = consumedWaterMl - settings.targetWaterMl;
        final waterColor = _waterStatusColor(
          deltaMl: waterDelta,
          tolMl: settings.waterToleranceMl,
          warnMl: settings.waterWarningMl,
        );

        final theme = Theme.of(context);
        final cs = theme.colorScheme;

        final calProgressRaw = settings.targetCalories <= 0 ? 0.0 : (consumedCalories / settings.targetCalories);
        final calProgress = calProgressRaw.clamp(0.0, 1.0);

        final waterProgressRaw = settings.targetWaterMl <= 0 ? 0.0 : (consumedWaterMl / settings.targetWaterMl);
        final waterProgress = waterProgressRaw.clamp(0.0, 1.0);

        return Scaffold(
          appBar: AppBar(
            title: Text(context.t('today.title')),
            actions: [
              PopupMenuButton<String>(
                onSelected: _openMenu,
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'settings', child: Text(context.t('common.settings'))),
                  PopupMenuItem(value: 'history', child: Text(context.t('common.history'))),
                  PopupMenuDivider(),
                  PopupMenuItem(value: 'export', child: Text(context.t('today.exportBackup'))),
                  PopupMenuItem(value: 'import', child: Text(context.t('today.importBackup'))),
                ],
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                children: [
                  _HeroCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            title: context.t('today.calories'),
                            icon: Icons.restaurant_rounded,
                            fill: calProgress,
                            fillColor: calColor,
                            value: '${Fmt.kcal(consumedCalories)}',
                            unit: context.t('common.kcal'),
                            sub: context.t('today.ofTarget', {'target': settings.targetCalories}),
                            status: Ui.statusTextCalories(
                              context,
                              consumed: consumedCalories,
                              target: settings.targetCalories,
                              tol: settings.calTolerance,
                            ),
                            statusColor: calColor,
                            overflowBadge: calProgressRaw > 1.0 ? '+${(calDelta).round()}' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricTile(
                            title: context.t('today.water'),
                            icon: Icons.water_drop_rounded,
                            fill: waterProgress,
                            fillColor: waterColor,
                            value: '${Fmt.litersFromMl(consumedWaterMl)}',
                            unit: context.t('common.liters'),
                            sub: context.t(
                              'today.ofTarget',
                              {'target': Fmt.litersFromMl(settings.targetWaterMl)},
                            ),
                            status: Ui.statusTextWater(
                              context,
                              consumedMl: consumedWaterMl,
                              targetMl: settings.targetWaterMl,
                              tolMl: settings.waterToleranceMl,
                            ),
                            statusColor: waterColor,
                            overflowBadge: (waterDelta.abs() > settings.waterToleranceMl)
                                ? (waterDelta >= 0
                                    ? '+${Fmt.litersFromMl(waterDelta)}'
                                    : '-${Fmt.litersFromMl(waterDelta.abs())}')
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionHeader(
                    title: context.t('today.categoryTargets'),
                    trailing: Text(
                      targetsMap.isEmpty ? context.t('today.none') : '${targetsMap.length}',
                      style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (targetsMap.isEmpty)
                    _SoftCard(
                      child: Text(
                        context.t('today.targetsMissing'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  else
                    ...targetsMap.entries.map((e) {
                      final cid = e.key;
                      final targetG = e.value;
                      final sourceName = catsMap[cid]?.name ?? context.t('common.category');
                      final name = localizedCategoryName(context, sourceName);
                      final consumedG = gramsByCat[cid] ?? 0.0;

                      final ratioRaw = targetG <= 0 ? 0.0 : (consumedG / targetG);
                      final ratio = ratioRaw.clamp(0.0, 1.0);
                      final p = ratioRaw.clamp(0.0, 3.0);

                      Color barColor = cs.primary;
                      if (p >= 2.0) {
                        barColor = Colors.red;
                      } else if (p > 1.1) {
                        barColor = Colors.amber;
                      } else if (p >= 0.8 && p <= 1.1) {
                        barColor = Colors.green;
                      }

                      final emoji = categoryEmoji(sourceName);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _GoalTile(
                          emoji: emoji,
                          title: name,
                          right: '${Fmt.grams(consumedG)} / $targetG ${context.t('common.grams')}',
                          progress: ratio,
                          color: barColor,
                          subtitle: ratioRaw > 1.0
                              ? context.t(
                                  'today.overByGrams',
                                  {'grams': Fmt.grams(consumedG - targetG)},
                                )
                              : null,
                        ),
                      );
                    }),
                  const SizedBox(height: 6),
                  _SectionHeader(
                    title: context.t('today.foodEntries'),
                    trailing: Text(
                      entries.isEmpty ? '0' : '${entries.length}',
                      style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (entries.isEmpty)
                    _SoftCard(
                      child: Text(
                        context.t('today.noEntries'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  else
                    ...entries.map((e) {
                      final time = DateTime.fromMillisecondsSinceEpoch(e.ts);
                      final hh = time.hour.toString().padLeft(2, '0');
                      final mm = time.minute.toString().padLeft(2, '0');

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Dismissible(
                          key: ValueKey('fe_${e.id}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.delete_rounded, color: Colors.red),
                          ),
                          confirmDismiss: (_) async {
                            return await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: Text(context.t('today.deleteEntryTitle')),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
                                  FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('common.delete'))),
                                ],
                              ),
                            );
                          },
                          onDismissed: (_) async {
                            await Repo.instance.deleteFoodEntry(e.id);
                            setState(() {});
                          },
                          child: _EntryTile(
                            time: '$hh:$mm',
                            title: e.productName,
                            subtitle: '${Fmt.grams(e.grams)} ${context.t('common.grams')} • ${Fmt.kcal(e.kcal)} ${context.t('common.kcal')}',
                          ),
                        ),
                      );
                    }),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: SafeArea(
                  top: false,
                  child: _ActionDock(
                    onAddFood: () async {
                      await _addFoodDialog();
                      setState(() {});
                    },
                    onAddWater: () async {
                      await _addWaterDialog();
                      setState(() {});
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addWaterDialog() async {
    final ctrl = TextEditingController();
    int quick = 250;

    final res = await showDialog<int>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            title: Text(context.t('today.addWater')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('100 ${context.t('common.ml')}'),
                      selected: quick == 100,
                      onSelected: (_) => setLocal(() => quick = 100),
                    ),
                    ChoiceChip(
                      label: Text('200 ${context.t('common.ml')}'),
                      selected: quick == 200,
                      onSelected: (_) => setLocal(() => quick = 200),
                    ),
                    ChoiceChip(
                      label: Text('250 ${context.t('common.ml')}'),
                      selected: quick == 250,
                      onSelected: (_) => setLocal(() => quick = 250),
                    ),
                    ChoiceChip(
                      label: Text('500 ${context.t('common.ml')}'),
                      selected: quick == 500,
                      onSelected: (_) => setLocal(() => quick = 500),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.t('today.enterMl'),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
              FilledButton(
                onPressed: () {
                  final v = int.tryParse(ctrl.text.trim());
                  Navigator.pop(context, v ?? quick);
                },
                child: Text(context.t('common.add')),
              ),
            ],
          );
        },
      ),
    );

    if (res == null) return;
    await Repo.instance.addWater(day: day, ml: res, storeEntries: false);
  }

  Future<void> _addFoodDialog() async {
    final products = await Repo.instance.getProducts(includeArchived: false);
    if (!mounted) return;

    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('today.addProductsFirst'))),
      );
      return;
    }

    Product? selected;
    final gramsCtrl = TextEditingController(text: '100');
    final searchCtrl = TextEditingController();

    String query = '';
    List<Product> filtered = List<Product>.from(products);

    void applyFilter(String v) {
      query = v.trim().toLowerCase();
      if (query.isEmpty) {
        filtered = List<Product>.from(products);
      } else {
        filtered = products.where((p) => p.name.toLowerCase().contains(query)).toList();
      }
      if (selected != null && !filtered.any((x) => x.id == selected!.id)) {
        selected = null;
      }
    }

    applyFilter('');

    await showDialog<void>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(context.t('today.addFood')),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchCtrl,
                      decoration: InputDecoration(
                        labelText: context.t('today.productSearch'),
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) {
                        applyFilter(v);
                        setLocal(() {});
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: selected?.id,
                      decoration: InputDecoration(
                        labelText: context.t('today.product'),
                        border: OutlineInputBorder(),
                      ),
                      items: filtered
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  '${p.name} (${p.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')})',
                                ),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        selected = filtered.firstWhere((x) => x.id == id);
                        setLocal(() {});
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: gramsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.t('today.grams'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.t('common.cancel')),
                ),
                FilledButton(
                  onPressed: () async {
                    if (selected == null) return;
                    final grams = double.tryParse(gramsCtrl.text.trim().replaceAll(',', '.'));
                    if (grams == null || grams <= 0) return;

                    final kcal = (selected!.kcalPer100g * grams) / 100.0;
                    await Repo.instance.addFoodEntry(day: day, productId: selected!.id, grams: grams, kcal: kcal);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  },
                  child: Text(context.t('common.add')),
                ),
              ],
            );
          },
        );
      },
    );

    searchCtrl.dispose();
    gramsCtrl.dispose();
  }
}

Color _waterStatusColor({required int deltaMl, required int tolMl, required int warnMl}) {
  final a = deltaMl.abs();
  if (a <= tolMl) return Colors.teal;
  if (deltaMl < 0) {
    return a >= warnMl ? Colors.blue.shade700 : Colors.lightBlue.shade600;
  } else {
    return a >= warnMl ? Colors.deepPurple.shade700 : Colors.deepPurple.shade400;
  }
}

class _HeroCard extends StatelessWidget {
  final Widget child;
  const _HeroCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.75),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }
}

class _SoftCard extends StatelessWidget {
  final Widget child;
  const _SoftCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const Spacer(),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withOpacity(0.65),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
            ),
            child: trailing!,
          ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final double fill;
  final Color fillColor;
  final String value;
  final String unit;
  final String sub;
  final String status;
  final Color statusColor;
  final String? overflowBadge;

  const _MetricTile({
    required this.title,
    required this.icon,
    required this.fill,
    required this.fillColor,
    required this.value,
    required this.unit,
    required this.sub,
    required this.status,
    required this.statusColor,
    this.overflowBadge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
              const Spacer(),
              if (overflowBadge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: fillColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: fillColor.withOpacity(0.25)),
                  ),
                  child: Text(overflowBadge!, style: theme.textTheme.labelLarge?.copyWith(color: fillColor, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _FilledIcon(
                icon: icon,
                fill: fill,
                color: fillColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: Text(
                        '$value $unit',
                        key: ValueKey('$title-$value-$unit'),
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Text(
                      status,
                      style: theme.textTheme.bodySmall?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fill.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: cs.surfaceContainerHighest.withOpacity(0.7),
              color: fillColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilledIcon extends StatelessWidget {
  final IconData icon;
  final double fill;
  final Color color;

  const _FilledIcon({
    required this.icon,
    required this.fill,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final f = fill.clamp(0.0, 1.0);

    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        children: [
          Center(
            child: Icon(icon, size: 44, color: cs.onSurfaceVariant.withOpacity(0.22)),
          ),
          Center(
            child: ShaderMask(
              shaderCallback: (rect) {
                final cut = 1.0 - f;
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [cut, cut],
                  colors: [Colors.transparent, color],
                ).createShader(rect);
              },
              blendMode: BlendMode.srcIn,
              child: Icon(icon, size: 44, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String right;
  final double progress;
  final Color color;
  final String? subtitle;

  const _GoalTile({
    required this.emoji,
    required this.title,
    required this.right,
    required this.progress,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                right,
                style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: cs.surface.withOpacity(0.55),
              color: color,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final String time;
  final String title;
  final String subtitle;

  const _EntryTile({
    required this.time,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: cs.surface.withOpacity(0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.schedule_rounded, size: 18),
                const SizedBox(height: 2),
                Text(time, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant.withOpacity(0.7)),
        ],
      ),
    );
  }
}

class _ActionDock extends StatelessWidget {
  final VoidCallback onAddFood;
  final VoidCallback onAddWater;

  const _ActionDock({
    required this.onAddFood,
    required this.onAddWater,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      elevation: 10,
      borderRadius: BorderRadius.circular(22),
      color: cs.surfaceContainerHighest.withOpacity(0.9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onAddFood,
                icon: const Icon(Icons.add_rounded),
                label: Text(context.t('today.food')),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: onAddWater,
                icon: const Icon(Icons.water_drop_rounded),
                label: Text(context.t('today.water')),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
