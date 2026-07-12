import 'package:flutter/material.dart';
import '../i18n/app_controller.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';
import '../widgets/product_calculator.dart';
import 'cook_mode_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchCtrl = TextEditingController();
  int? _categoryFilterId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([
        Repo.instance.getCategories(),
        Repo.instance.getProducts(includeArchived: false),
      ]),
      builder: (context, snap) {
        final loading = !snap.hasData;
        if (loading) {
          return Scaffold(
            appBar: AppBar(
              title: Text(context.t('products.title')),
              actions: const [SizedBox(width: 6)],
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final categories = snap.data![0] as List<Category>;
        final products = snap.data![1] as List<Product>;
        final catsMap = {for (final c in categories) c.id: c};

        final q = _searchCtrl.text.trim().toLowerCase();
        final filtered = products.where((p) {
          final matchesQuery = q.isEmpty || p.name.toLowerCase().contains(q);
          final matchesCat = _categoryFilterId == null || p.categoryId == _categoryFilterId;
          return matchesQuery && matchesCat;
        }).toList();

        final theme = Theme.of(context);
        final cs = theme.colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: Text(context.t('products.title')),
            actions: [
              PopupMenuButton<String>(
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'cook', child: Text(context.t('products.cookMode'))),
                  PopupMenuDivider(),
                  PopupMenuItem(value: 'reset', child: Text(context.t('products.resetFilters'))),
                ],
                onSelected: (v) async {
                  if (v == 'reset') {
                    setState(() {
                      _searchCtrl.clear();
                      _categoryFilterId = null;
                    });
                  } else if (v == 'cook') {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CookModeScreen()));
                    if (!mounted) return;
                    setState(() {});
                  }
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
                children: [
                  _HeroPanel(
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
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
                        DropdownButtonFormField<int?>(
                          value: _categoryFilterId,
                          decoration: InputDecoration(
                            labelText: context.t('products.categoryFilter'),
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
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(context.t('products.allCategories')),
                            ),
                            ...categories.map((c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(localizedCategoryName(context, c.name)),
                                )),
                          ],
                          onChanged: (v) => setState(() => _categoryFilterId = v),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _Pill(
                              icon: Icons.inventory_2_rounded,
                              text: context.t('products.total', {'count': products.length}),
                            ),
                            const SizedBox(width: 10),
                            _Pill(
                              icon: Icons.filter_alt_rounded,
                              text: context.t('products.shown', {'count': filtered.length}),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    _SoftCard(
                      child: Text(
                        context.t('products.emptySearch'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  else
                    ...filtered.map((p) {
                      final sourceCatName = catsMap[p.categoryId]?.name ?? context.t('common.category');
                      final catName = localizedCategoryName(context, sourceCatName);
                      final emoji = categoryEmoji(sourceCatName);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ProductTile(
                          emoji: emoji,
                          name: p.name,
                          meta: '$catName • ${p.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}',
                          onMenu: () => _openProductMenu(p, catName, categories),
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
                  child: _Dock3(
                    onCalc: () async {
                      await openProductCalculator(context);
                      if (!mounted) return;
                      setState(() {});
                    },
                    onCook: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CookModeScreen()));
                      if (!mounted) return;
                      setState(() {});
                    },
                    onAdd: () async {
                      await _openEditProductDialog(categories: categories);
                      if (!mounted) return;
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

  Future<void> _openProductMenu(Product p, String catName, List<Category> categories) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetHeader(
                  title: p.name,
                  subtitle: '$catName • ${p.kcalPer100g.toStringAsFixed(0)} ${context.t('common.kcalPer100g')}',
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: Text(context.t('products.edit')),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_rounded, color: Colors.red),
                  title: Text(context.t('products.delete'), style: const TextStyle(color: Colors.red)),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (v == 'edit') {
      await _openEditProductDialog(categories: categories, product: p);
      if (!mounted) return;
      setState(() {});
    } else if (v == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(context.t('products.deleteTitle')),
          content: Text(context.t('products.deleteBody', {'name': p.name})),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('common.delete'))),
          ],
        ),
      );
      if (ok == true) {
        await Repo.instance.archiveProduct(p.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('products.deleted'))),
        );
        setState(() {});
      }
    }
  }

  Future<void> _openEditProductDialog({required List<Category> categories, Product? product}) async {
    final result = await showDialog<_ProductDialogResult>(
      context: context,
      builder: (_) => _ProductEditDialog(
        categories: categories,
        product: product,
      ),
    );

    if (result == null) return;

    await Repo.instance.upsertProduct(
      id: product?.id,
      name: result.name,
      kcalPer100g: result.kcalPer100g,
      categoryId: result.categoryId,
    );
  }
}

class _ProductDialogResult {
  final String name;
  final double kcalPer100g;
  final int categoryId;

  const _ProductDialogResult({
    required this.name,
    required this.kcalPer100g,
    required this.categoryId,
  });
}

class _ProductEditDialog extends StatefulWidget {
  final List<Category> categories;
  final Product? product;

  const _ProductEditDialog({
    required this.categories,
    required this.product,
  });

  @override
  State<_ProductEditDialog> createState() => _ProductEditDialogState();
}

class _ProductEditDialogState extends State<_ProductEditDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _kcalCtrl;
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.product?.name ?? '');
    _kcalCtrl = TextEditingController(
      text: widget.product == null ? '' : widget.product!.kcalPer100g.toStringAsFixed(0),
    );
    _categoryId = widget.product?.categoryId ??
        (widget.categories.isEmpty ? null : widget.categories.first.id);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final kcal = double.tryParse(_kcalCtrl.text.trim().replaceAll(',', '.'));
    final categoryId = _categoryId;

    if (name.isEmpty || kcal == null || kcal < 0 || categoryId == null) return;

    Navigator.of(context).pop(
      _ProductDialogResult(
        name: name,
        kcalPer100g: kcal,
        categoryId: categoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.product == null
            ? context.t('products.addTitle')
            : context.t('products.editTitle'),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.t('common.name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _kcalCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: context.t('products.kcalPer100gLabel'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: InputDecoration(
                labelText: context.t('common.category'),
                border: const OutlineInputBorder(),
              ),
              items: widget.categories
                  .map(
                    (category) => DropdownMenuItem<int>(
                      value: category.id,
                      child: Text(localizedCategoryName(context, category.name)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _categoryId = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            widget.product == null ? context.t('common.add') : context.t('common.save'),
          ),
        ),
      ],
    );
  }
}

class _Dock3 extends StatelessWidget {
  final VoidCallback onCalc;
  final VoidCallback onCook;
  final VoidCallback onAdd;

  const _Dock3({
    required this.onCalc,
    required this.onCook,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    ButtonStyle base({bool tonal = false}) {
      return FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      );
    }

    Widget label(String t) => Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false);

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
              child: FilledButton.icon(
                onPressed: onCalc,
                icon: const Icon(Icons.calculate_rounded),
                label: label(context.t('products.calculator')),
                style: base(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: onCook,
                icon: const Icon(Icons.restaurant_rounded),
                label: label(context.t('products.cooking')),
                style: base(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: label(context.t('common.add')),
                style: base(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final Widget child;
  const _HeroPanel({required this.child});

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

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.65),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final String emoji;
  final String name;
  final String meta;
  final VoidCallback onMenu;

  const _ProductTile({
    required this.emoji,
    required this.name,
    required this.meta,
    required this.onMenu,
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
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.surface.withOpacity(0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMenu,
            icon: Icon(Icons.more_vert_rounded, color: cs.onSurfaceVariant.withOpacity(0.85)),
          ),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SheetHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
