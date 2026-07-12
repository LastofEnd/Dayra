import 'package:flutter/material.dart';
import '../i18n/app_controller.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';

class CookModeScreen extends StatefulWidget {
  const CookModeScreen({super.key});

  @override
  State<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends State<CookModeScreen> {
  final _dishNameCtrl = TextEditingController();
  int? _dishCategoryId;

  final List<_CookLine> _lines = [];

  List<Product> _products = [];
  List<Category> _categories = [];
  Map<int, Product> _productsMap = {};

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await Future.wait([
      Repo.instance.getCategories(),
      Repo.instance.getProducts(includeArchived: false),
    ]);

    _categories = (data[0] as List<Category>);
    _products = (data[1] as List<Product>);
    _productsMap = {for (final p in _products) p.id: p};

    if (_categories.isNotEmpty) {
      _dishCategoryId ??= _categories.first.id;
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.gramsCtrl.dispose();
    }
    _dishNameCtrl.dispose();
    super.dispose();
  }

  double get _totalGrams {
    double s = 0;
    for (final l in _lines) {
      final g = double.tryParse(l.gramsCtrl.text.trim().replaceAll(',', '.')) ?? 0;
      if (g > 0) s += g;
    }
    return s;
  }

  double get _totalKcal {
    double s = 0;
    for (final l in _lines) {
      final g = double.tryParse(l.gramsCtrl.text.trim().replaceAll(',', '.')) ?? 0;
      if (g <= 0) continue;
      final p = _productsMap[l.productId];
      if (p == null) continue;
      s += (p.kcalPer100g * g) / 100.0;
    }
    return s;
  }

  double get _kcalPer100g {
    final g = _totalGrams;
    if (g <= 0) return 0;
    return (_totalKcal / g) * 100.0;
  }

  bool _canAddToDb() {
    final name = _dishNameCtrl.text.trim();
    if (name.isEmpty) return false;
    if (_dishCategoryId == null) return false;
    if (_totalGrams <= 0) return false;
    if (_totalKcal <= 0) return false;
    if (!_kcalPer100g.isFinite || _kcalPer100g <= 0) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t('cook.title'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('cook.title')),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              children: [
                _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _dishNameCtrl,
                        decoration: InputDecoration(
                          labelText: context.t('cook.dishName'),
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
                      DropdownButtonFormField<int>(
                        value: _dishCategoryId,
                        decoration: InputDecoration(
                          labelText: context.t('common.category'),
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
                        items: _categories
                            .map((c) => DropdownMenuItem<int>(
                                  value: c.id,
                                  child: Text(localizedCategoryName(context, c.name)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _dishCategoryId = v),
                      ),
                      const SizedBox(height: 12),
                      _SummaryCard(
                        totalGrams: _totalGrams,
                        totalKcal: _totalKcal,
                        kcalPer100g: _kcalPer100g,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _HeaderRow(
                  title: context.t('cook.ingredients'),
                  right: '${_lines.length}',
                ),
                const SizedBox(height: 10),
                if (_lines.isEmpty)
                  _SoftCard(
                    child: Text(
                      context.t('cook.emptyIngredients'),
                      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  )
                else
                  ..._lines.map((l) {
                    final p = _productsMap[l.productId];
                    final g = double.tryParse(l.gramsCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    final kcal = (p == null || g <= 0) ? 0.0 : (p.kcalPer100g * g) / 100.0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LineTile(
                        products: _products,
                        line: l,
                        kcalText: '${kcal <= 0 ? '0' : kcal.toStringAsFixed(0)} ${context.t('common.kcal')}',
                        onChanged: () => setState(() {}),
                        onRemove: () {
                          setState(() {
                            l.gramsCtrl.dispose();
                            _lines.remove(l);
                          });
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _BottomBar(
                onAddLine: _products.isEmpty
                    ? null
                    : () {
                        setState(() {
                          _lines.add(_CookLine(productId: _products.first.id));
                        });
                      },
                onAddToDb: _canAddToDb()
                    ? () async {
                        final name = _dishNameCtrl.text.trim();
                        final catId = _dishCategoryId;
                        if (name.isEmpty || catId == null) return;

                        final kcal100 = _kcalPer100g;
                        if (!kcal100.isFinite || kcal100 <= 0) return;

                        await Repo.instance.upsertProduct(
                          name: name,
                          kcalPer100g: kcal100,
                          categoryId: catId,
                        );

                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.t('cook.addedToDb'))),
                        );
                        Navigator.pop(context);
                      }
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CookLine {
  int productId;
  final TextEditingController gramsCtrl;

  _CookLine({
    required this.productId,
    TextEditingController? gramsCtrl,
  }) : gramsCtrl = gramsCtrl ?? TextEditingController(text: '0');
}

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});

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

class _HeaderRow extends StatelessWidget {
  final String title;
  final String right;
  const _HeaderRow({required this.title, required this.right});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Row(
      children: [
        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withOpacity(0.65),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
          ),
          child: Text(right, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double totalGrams;
  final double totalKcal;
  final double kcalPer100g;

  const _SummaryCard({
    required this.totalGrams,
    required this.totalKcal,
    required this.kcalPer100g,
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
              Text(context.t('cook.kcalPer100g'), style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
              const Spacer(),
              Text(kcalPer100g.isFinite ? kcalPer100g.toStringAsFixed(0) : '0', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(context.t('cook.weight'), style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
              const Spacer(),
              Text(totalGrams.toStringAsFixed(0), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(context.t('cook.totalKcal'), style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
              const Spacer(),
              Text(totalKcal.toStringAsFixed(0), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineTile extends StatelessWidget {
  final List<Product> products;
  final _CookLine line;
  final String kcalText;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _LineTile({
    required this.products,
    required this.line,
    required this.kcalText,
    required this.onChanged,
    required this.onRemove,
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
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: line.productId,
                  decoration: InputDecoration(
                    labelText: context.t('cook.product'),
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
                  items: products
                      .map((p) => DropdownMenuItem<int>(
                            value: p.id,
                            child: Text(
                              '${p.name} (${p.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')})',
                            ),
                          ))
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    line.productId = id;
                    onChanged();
                  },
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_rounded, color: Colors.red),
                tooltip: context.t('cook.remove'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: line.gramsCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => onChanged(),
                  decoration: InputDecoration(
                    labelText: context.t('today.grams'),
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
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                ),
                child: Text(kcalText, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final VoidCallback? onAddLine;
  final VoidCallback? onAddToDb;

  const _BottomBar({
    required this.onAddLine,
    required this.onAddToDb,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget label(String t) => Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false);

    final btnStyle = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    );

    return Material(
      elevation: 10,
      borderRadius: BorderRadius.circular(22),
      color: cs.surfaceContainerHighest.withOpacity(0.9),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: onAddLine,
                icon: const Icon(Icons.add_rounded),
                label: label(context.t('cook.ingredient')),
                style: btnStyle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: onAddToDb,
                icon: const Icon(Icons.save_rounded),
                label: label(context.t('cook.addToDb')),
                style: btnStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
