import 'dart:math';
import 'package:flutter/material.dart';
import '../i18n/app_controller.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';

Future<void> openProductCalculator(BuildContext context) async {
  final products = await Repo.instance.getProducts(includeArchived: false);
  final categories = await Repo.instance.getCategories();

  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ProductCalculatorSheet(
      products: products,
      categories: categories,
    ),
  );
}

enum _CalcMode { grams, percent }

class _Ingredient {
  final Product? product;
  final String name;
  final double value;
  final bool isTechnical;

  const _Ingredient({
    required this.product,
    required this.name,
    required this.value,
    required this.isTechnical,
  });

  double kcalForGrams(double grams) {
    final kcal100 = product?.kcalPer100g ?? 0.0;
    return kcal100 * grams / 100.0;
  }

  double get kcalPer100g => product?.kcalPer100g ?? 0.0;
}

class _ProductCalculatorSheet extends StatefulWidget {
  final List<Product> products;
  final List<Category> categories;

  const _ProductCalculatorSheet({
    required this.products,
    required this.categories,
  });

  @override
  State<_ProductCalculatorSheet> createState() => _ProductCalculatorSheetState();
}

class _ProductCalculatorSheetState extends State<_ProductCalculatorSheet> {
  final _pickSearchCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _totalWeightCtrl = TextEditingController(text: '100');
  final List<_Ingredient> _items = [];

  Product? _selected;
  _CalcMode _mode = _CalcMode.grams;

  @override
  void dispose() {
    _pickSearchCtrl.dispose();
    _valueCtrl.dispose();
    _totalWeightCtrl.dispose();
    super.dispose();
  }

  double get _totalWeight {
    final v = double.tryParse(_totalWeightCtrl.text.trim().replaceAll(',', '.'));
    return (v == null || v <= 0) ? 0.0 : v;
  }

  double get _sumPercent {
    if (_mode != _CalcMode.percent) return 0.0;
    return _items.fold(0.0, (a, b) => a + (b.value));
  }

  double get _totalGrams {
    if (_mode == _CalcMode.grams) {
      return _items.fold(0.0, (a, b) => a + b.value);
    }
    final tw = _totalWeight;
    if (tw <= 0) return 0.0;
    final sumP = _sumPercent.clamp(0.0, 100.0);
    return tw * sumP / 100.0;
  }

  double get _totalKcal {
    if (_mode == _CalcMode.grams) {
      return _items.fold(0.0, (a, b) => a + b.kcalForGrams(b.value));
    }
    final tw = _totalWeight;
    if (tw <= 0) return 0.0;
    double kcal = 0.0;
    for (final it in _items) {
      final grams = tw * (it.value / 100.0);
      kcal += it.kcalForGrams(grams);
    }
    return kcal;
  }

  double get _kcalPer100g {
    final base = _mode == _CalcMode.percent ? _totalWeight : _totalGrams;
    if (base <= 0) return 0.0;
    return _totalKcal / base * 100.0;
  }

  bool get _canCalculate {
    if (_items.isEmpty) return false;
    if (_mode == _CalcMode.grams) return _totalGrams > 0;
    final tw = _totalWeight;
    if (tw <= 0) return false;
    final sumP = _sumPercent;
    if (sumP <= 0) return false;
    if (sumP > 100.0001) return false;
    return true;
  }

  void _addOrUpdateRemainder() {
    final rest = max(0.0, 100.0 - _sumPercent);
    final idx = _items.indexWhere((x) => x.isTechnical);
    if (idx >= 0) {
      setState(() {
        _items[idx] = _Ingredient(product: null, name: context.t('category.other'), value: rest, isTechnical: true);
      });
    } else {
      setState(() {
        _items.add(_Ingredient(product: null, name: context.t('category.other'), value: rest, isTechnical: true));
      });
    }
  }

  void _removeRemainder() {
    setState(() => _items.removeWhere((x) => x.isTechnical));
  }

  Color _percentStatusColor(ColorScheme cs) {
    final p = _sumPercent;
    if (p > 100.0001) return Colors.red;
    if (p >= 99.5 && p <= 100.5) return Colors.green;
    return cs.onSurfaceVariant;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final sumP = _sumPercent;
    final percentColor = _percentStatusColor(cs);
    final restP = max(0.0, 100.0 - sumP);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.88,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: _HeaderCard(
                  title: context.t('calculator.title'),
                  subtitle: _mode == _CalcMode.grams
                      ? context.t('calculator.subtitleGrams')
                      : context.t('calculator.subtitlePercent'),
                  icon: Icons.calculate_rounded,
                  trailing: SegmentedButton<_CalcMode>(
                    segments: [
                      ButtonSegment(
                        value: _CalcMode.grams,
                        label: Text(context.t('calculator.gramsMode')),
                        icon: const Icon(Icons.scale_rounded),
                      ),
                      ButtonSegment(
                        value: _CalcMode.percent,
                        label: Text(context.t('calculator.percentMode')),
                        icon: const Icon(Icons.percent_rounded),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) {
                      final m = s.first;
                      setState(() {
                        _mode = m;
                        _valueCtrl.clear();
                        _selected = null;
                        if (_mode == _CalcMode.grams) {
                          _removeRemainder();
                        }
                      });
                    },
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  children: [
                    if (_mode == _CalcMode.percent)
                      _BlockCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.t('calculator.parameters'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _totalWeightCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: context.t('calculator.productWeight'),
                                      filled: true,
                                      fillColor: cs.surface.withOpacity(0.65),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide(color: cs.primary.withOpacity(0.65), width: 1.4),
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: cs.surface.withOpacity(0.55),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.pie_chart_rounded, size: 18, color: percentColor),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${sumP.toStringAsFixed(0)}%',
                                        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: percentColor),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _items.isEmpty
                                        ? null
                                        : () {
                                            _addOrUpdateRemainder();
                                          },
                                    icon: const Icon(Icons.auto_fix_high_rounded),
                                    label: Text(
                                      restP <= 0
                                          ? context.t('calculator.otherZero')
                                          : context.t(
                                              'calculator.addOther',
                                              {'value': restP.toStringAsFixed(0)},
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _items.any((x) => x.isTechnical) ? _removeRemainder : null,
                                    icon: const Icon(Icons.delete_sweep_rounded),
                                    label: Text(context.t('calculator.removeOther')),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              sumP > 100.0001
                                  ? context.t('calculator.percentOver')
                                  : (sumP < 99.5
                                      ? context.t('calculator.percentUnder')
                                      : context.t('calculator.percentOk')),
                              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    if (_mode == _CalcMode.percent) const SizedBox(height: 12),
                    _BlockCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('calculator.addIngredient'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _SelectButton(
                                  text: _selected == null
                                      ? context.t('calculator.chooseProduct')
                                      : '${_selected!.name} • ${_selected!.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}',
                                  onPressed: () async {
                                    final p = await _pickProduct(context);
                                    if (!mounted) return;
                                    if (p != null) {
                                      setState(() => _selected = p);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 120,
                                child: TextField(
                                  controller: _valueCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    hintText: _mode == _CalcMode.grams ? context.t('calculator.gramsHint') : '%',
                                    filled: true,
                                    fillColor: cs.surface.withOpacity(0.65),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(color: cs.primary.withOpacity(0.65), width: 1.4),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              IconButton.filled(
                                onPressed: () {
                                  final p = _selected;
                                  final v = double.tryParse(_valueCtrl.text.trim().replaceAll(',', '.'));
                                  if (p == null || v == null || v <= 0) return;

                                  if (_mode == _CalcMode.percent && (_totalWeight <= 0)) return;

                                  setState(() {
                                    _items.add(_Ingredient(product: p, name: p.name, value: v, isTechnical: false));
                                    _valueCtrl.clear();
                                    _selected = null;
                                    if (_mode == _CalcMode.percent) {
                                      final idxTech = _items.indexWhere((x) => x.isTechnical);
                                      if (idxTech >= 0) {
                                        final tech = _items[idxTech];
                                        final newSum = _items.fold(0.0, (a, b) => a + b.value) - tech.value;
                                        final rest = max(0.0, 100.0 - newSum);
                                        _items[idxTech] = _Ingredient(product: null, name: context.t('category.other'), value: rest, isTechnical: true);
                                      }
                                    }
                                  });
                                },
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _mode == _CalcMode.grams
                                ? context.t('calculator.gramsTip')
                                : context.t('calculator.percentTip'),
                            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _BlockCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(context.t('calculator.composition'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                              ),
                              if (_items.isNotEmpty)
                                TextButton(
                                  onPressed: () => setState(() => _items.clear()),
                                  child: Text(context.t('calculator.clear')),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (_items.isEmpty)
                            Text(
                              context.t('calculator.empty'),
                              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                            )
                          else
                            ..._items.asMap().entries.map((e) {
                              final idx = e.key;
                              final it = e.value;

                              if (_mode == _CalcMode.grams) {
                                final grams = it.value;
                                final kcal = it.kcalForGrams(grams);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _IngredientRow(
                                    name: it.name,
                                    line1: '${it.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}',
                                    line2: '${grams.toStringAsFixed(0)} ${context.t('common.grams')} • ${kcal.toStringAsFixed(0)} ${context.t('common.kcal')}',
                                    badge: null,
                                    onRemove: () => setState(() => _items.removeAt(idx)),
                                    isTechnical: it.isTechnical,
                                  ),
                                );
                              } else {
                                final tw = _totalWeight;
                                final grams = tw <= 0 ? 0.0 : (tw * it.value / 100.0);
                                final kcal = it.kcalForGrams(grams);
                                final badge = it.isTechnical
                                  ? '0 ${context.t('common.kcal')}'
                                  : '${it.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _IngredientRow(
                                    name: it.name,
                                    line1: '${it.value.toStringAsFixed(0)}% • ≈ ${grams.toStringAsFixed(0)} ${context.t('common.grams')}',
                                    line2: it.isTechnical
                                      ? context.t('calculator.technicalIngredient')
                                      : '${kcal.toStringAsFixed(0)} ${context.t('common.kcal')}',
                                    badge: badge,
                                    onRemove: () => setState(() => _items.removeAt(idx)),
                                    isTechnical: it.isTechnical,
                                  ),
                                );
                              }
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SummaryCard(
                      mode: _mode,
                      totalWeight: _mode == _CalcMode.percent ? _totalWeight : _totalGrams,
                      totalGrams: _totalGrams,
                      totalKcal: _totalKcal,
                      kcalPer100g: _kcalPer100g,
                      sumPercent: _mode == _CalcMode.percent ? _sumPercent : null,
                    ),
                    const SizedBox(height: 12),
                    _BlockCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: !_canCalculate
                                  ? null
                                  : () {
                                      final base = _mode == _CalcMode.percent ? _totalWeight : _totalGrams;
                                      final msg = context.t(
                                        'calculator.totalMessage',
                                        {
                                          'kcal': _totalKcal.toStringAsFixed(0),
                                          'grams': base.toStringAsFixed(0),
                                          'kcal100': _kcalPer100g.toStringAsFixed(0),
                                        },
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                                      Navigator.pop(context);
                                    },
                              icon: const Icon(Icons.done_rounded),
                              label: Text(context.t('calculator.calculate')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: !_canCalculate ? null : () async => _saveAsProduct(context),
                              icon: const Icon(Icons.add_box_rounded),
                              label: Text(context.t('calculator.addToDbTitle')),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Product?> _pickProduct(BuildContext context) async {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final res = await showDialog<Product?>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final q = _pickSearchCtrl.text.trim().toLowerCase();
            final list = widget.products.where((p) {
              if (q.isEmpty) return true;
              return p.name.toLowerCase().contains(q);
            }).toList();

            return AlertDialog(
              title: Text(context.t('calculator.chooseProductTitle')),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _pickSearchCtrl,
                      onChanged: (_) => setLocal(() {}),
                      decoration: InputDecoration(
                        hintText: context.t('common.search'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: cs.surface.withOpacity(0.65),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.55)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: cs.primary.withOpacity(0.65), width: 1.4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Flexible(
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (_, __) => Divider(height: 1, color: cs.outlineVariant.withOpacity(0.55)),
                          itemBuilder: (_, i) {
                            final p = list[i];
                            return ListTile(
                              title: Text(p.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                '${p.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}',
                                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
                              onTap: () => Navigator.pop(context, p),
                            );
                          },
                        ),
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
              ],
            );
          },
        );
      },
    );

    _pickSearchCtrl.clear();
    return res;
  }

  Future<void> _saveAsProduct(BuildContext context) async {
    final kcal100 = _kcalPer100g;
    if (kcal100 <= 0) return;

    final nameCtrl = TextEditingController(text: '');
    int? catId = _suggestCategoryId(widget.categories);

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final base = _mode == _CalcMode.percent ? _totalWeight : _totalGrams;

            return AlertDialog(
              title: Text(context.t('calculator.addToDbTitle')),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: context.t('cook.dishName'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: catId,
                      decoration: InputDecoration(
                        labelText: context.t('common.category'),
                        border: OutlineInputBorder(),
                      ),
                      items: widget.categories
                          .map((c) => DropdownMenuItem<int>(
                                value: c.id,
                                child: Text(localizedCategoryName(context, c.name)),
                              ))
                          .toList(),
                      onChanged: (v) => setLocal(() => catId = v),
                    ),
                    const SizedBox(height: 10),
                    _MiniStat(left: context.t('cook.kcalPer100g'), right: kcal100.toStringAsFixed(0)),
                    const SizedBox(height: 6),
                    _MiniStat(left: context.t('cook.weight'), right: base.toStringAsFixed(0)),
                    const SizedBox(height: 6),
                    _MiniStat(left: context.t('cook.totalKcal'), right: _totalKcal.toStringAsFixed(0)),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
                FilledButton(
                  onPressed: () {
                    final n = nameCtrl.text.trim();
                    if (n.isEmpty || catId == null) return;
                    Navigator.pop(context, true);
                  },
                  child: Text(context.t('common.add')),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true) return;

    final name = nameCtrl.text.trim();
    if (name.isEmpty || catId == null) return;

    await Repo.instance.upsertProduct(
      id: null,
      name: name,
      kcalPer100g: kcal100,
      categoryId: catId!,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.t(
            'calculator.addedToDb',
            {'name': name, 'kcal100': kcal100.toStringAsFixed(0)},
          ),
        ),
      ),
    );
    Navigator.pop(context);
  }

  int? _suggestCategoryId(List<Category> categories) {
    if (categories.isEmpty) return null;
    final idx = categories.indexWhere((c) => c.name.toLowerCase().contains('інше'));
    if (idx >= 0) return categories[idx].id;
    return categories.first.id;
  }
}

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;

  const _HeaderCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.surface.withOpacity(0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
            ),
            child: Icon(icon, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _BlockCard extends StatelessWidget {
  final Widget child;
  const _BlockCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.60),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: child,
    );
  }
}

class _SelectButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const _SelectButton({required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.list_alt_rounded),
      label: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        side: BorderSide(color: cs.outlineVariant.withOpacity(0.75)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  final String name;
  final String line1;
  final String line2;
  final String? badge;
  final VoidCallback onRemove;
  final bool isTechnical;

  const _IngredientRow({
    required this.name,
    required this.line1,
    required this.line2,
    required this.badge,
    required this.onRemove,
    required this.isTechnical,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: (isTechnical ? cs.surfaceContainerHighest : cs.surfaceContainerHighest).withOpacity(0.6),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: cs.outlineVariant.withOpacity(0.45)),
                        ),
                        child: Text(
                          badge!,
                          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: cs.onSurfaceVariant),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  line1,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  line2,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final _CalcMode mode;
  final double totalWeight;
  final double totalGrams;
  final double totalKcal;
  final double kcalPer100g;
  final double? sumPercent;

  const _SummaryCard({
    required this.mode,
    required this.totalWeight,
    required this.totalGrams,
    required this.totalKcal,
    required this.kcalPer100g,
    required this.sumPercent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final gramsText = totalWeight <= 0 ? '0' : totalWeight.toStringAsFixed(0);
    final kcalText = totalKcal <= 0 ? '0' : totalKcal.toStringAsFixed(0);
    final kcal100Text = kcalPer100g <= 0 ? '0' : kcalPer100g.toStringAsFixed(0);

    final fill = min(1.0, totalWeight <= 0 ? 0.0 : (kcalPer100g / max(1.0, kcalPer100g)));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.t('calculator.summary'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
              ),
              if (mode == _CalcMode.percent && sumPercent != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.surface.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: cs.outlineVariant.withOpacity(0.45)),
                  ),
                  child: Text(
                    context.t(
                      'calculator.percentSum',
                      {'value': sumPercent!.toStringAsFixed(0)},
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, color: cs.onSurfaceVariant),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatPill(
                  title: mode == _CalcMode.percent
                      ? context.t('calculator.mass')
                      : context.t('calculator.weight'),
                  value: gramsText,
                  suffix: context.t('common.grams'),
                  icon: Icons.scale_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatPill(
                  title: context.t('calculator.totalKcal'),
                  value: kcalText,
                  suffix: context.t('common.kcal'),
                  icon: Icons.local_fire_department_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _StatPill(
            title: context.t('calculator.kcalPer100g'),
            value: kcal100Text,
            suffix: context.t('common.kcal'),
            icon: Icons.bolt_rounded,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: totalWeight <= 0 ? 0 : fill,
              minHeight: 8,
              backgroundColor: cs.surface.withOpacity(0.55),
            ),
          ),
          if (mode == _CalcMode.percent) ...[
            const SizedBox(height: 8),
            Text(
              totalGrams.toStringAsFixed(0) == totalWeight.toStringAsFixed(0)
                  ? context.t('calculator.massMatches')
                  : context.t(
                      'calculator.massMismatch',
                      {'grams': totalGrams.toStringAsFixed(0)},
                    ),
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String title;
  final String value;
  final String suffix;
  final IconData icon;

  const _StatPill({
    required this.title,
    required this.value,
    required this.suffix,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(
                  '$value $suffix',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String left;
  final String right;

  const _MiniStat({required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: Text(left, style: TextStyle(color: cs.onSurfaceVariant))),
        Text(right, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}
