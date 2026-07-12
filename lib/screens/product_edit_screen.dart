import 'package:flutter/material.dart';

import '../i18n/app_controller.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';

class ProductEditScreen extends StatefulWidget {
  final Product? product;

  const ProductEditScreen({super.key, this.product});

  @override
  State<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends State<ProductEditScreen> {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final kcalCtrl = TextEditingController();
  int? categoryId;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      nameCtrl.text = product.name;
      kcalCtrl.text = product.kcalPer100g.toStringAsFixed(0);
      categoryId = product.categoryId;
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    kcalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Category>>(
      future: Repo.instance.getCategories(),
      builder: (context, snap) {
        final loading = !snap.hasData;
        final categories = loading ? <Category>[] : snap.data!;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.product == null
                  ? context.t('products.addTitle')
                  : context.t('products.editTitle'),
            ),
          ),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: Form(
                    key: formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: nameCtrl,
                          decoration: InputDecoration(
                            labelText: context.t('common.name'),
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return context.t('validation.nameRequired');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: kcalCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: context.t('products.kcalPer100gLabel'),
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final number = double.tryParse(
                              (value ?? '').replaceAll(',', '.'),
                            );
                            if (number == null || number <= 0) {
                              return context.t('validation.numberGtZero');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          value: categoryId,
                          decoration: InputDecoration(
                            labelText: context.t('common.category'),
                            border: const OutlineInputBorder(),
                          ),
                          items: categories
                              .map(
                                (category) => DropdownMenuItem<int>(
                                  value: category.id,
                                  child: Text(
                                    localizedCategoryName(context, category.name),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() => categoryId = value),
                          validator: (value) => value == null
                              ? context.t('validation.categoryRequired')
                              : null,
                        ),
                        const Spacer(),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              final kcal = double.parse(
                                kcalCtrl.text.replaceAll(',', '.'),
                              );
                              await Repo.instance.upsertProduct(
                                id: widget.product?.id,
                                name: nameCtrl.text.trim(),
                                kcalPer100g: kcal,
                                categoryId: categoryId!,
                              );
                              if (!mounted) return;
                              Navigator.pop(context);
                            },
                            child: Text(context.t('common.save')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
