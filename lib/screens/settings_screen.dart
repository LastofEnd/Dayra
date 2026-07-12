import 'package:flutter/material.dart';
import '../i18n/app_controller.dart';
import '../i18n/localized_values.dart';
import '../data/repo.dart';
import '../models/models.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final formKey = GlobalKey<FormState>();

  final calCtrl = TextEditingController();
  final waterCtrl = TextEditingController();
  final calTolCtrl = TextEditingController();
  final calWarnCtrl = TextEditingController();
  final waterTolCtrl = TextEditingController();
  final waterWarnCtrl = TextEditingController();

  final Map<int, TextEditingController> _catCtrls = {};
  bool _seeded = false;

  @override
  void dispose() {
    calCtrl.dispose();
    waterCtrl.dispose();
    calTolCtrl.dispose();
    calWarnCtrl.dispose();
    waterTolCtrl.dispose();
    waterWarnCtrl.dispose();
    for (final c in _catCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([
        Repo.instance.getSettings(),
        Repo.instance.getCategories(),
        Repo.instance.getCategoryTargets(),
      ]),
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(context.t('settings.title'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final settings = snap.data![0] as Settings;
        final categories = snap.data![1] as List<Category>;
        final targets = snap.data![2] as List<CategoryTarget>;
        final targetsMap = {for (final t in targets) t.categoryId: t.targetGrams};

        if (!_seeded) {
          calCtrl.text = settings.targetCalories.toString();
          waterCtrl.text = settings.targetWaterMl.toString();
          calTolCtrl.text = settings.calTolerance.toString();
          calWarnCtrl.text = settings.calWarning.toString();
          waterTolCtrl.text = settings.waterToleranceMl.toString();
          waterWarnCtrl.text = settings.waterWarningMl.toString();

          for (final c in categories) {
            final t = targetsMap[c.id] ?? 0;
            _catCtrls[c.id] = TextEditingController(text: t > 0 ? t.toString() : '');
          }
          _seeded = true;
        } else {
          for (final c in categories) {
            _catCtrls.putIfAbsent(c.id, () {
              final t = targetsMap[c.id] ?? 0;
              return TextEditingController(text: t > 0 ? t.toString() : '');
            });
          }
        }

        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final app = context.app;

        return Scaffold(
          appBar: AppBar(title: Text(context.t('settings.title'))),
          body: Form(
            key: formKey,
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                  children: [
                    _SectionCard(
                      title: context.t('settings.appearance'),
                      subtitle: context.t('settings.appearanceSubtitle'),
                      icon: Icons.color_lens_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String>(
                            value: app.languageCode,
                            decoration: InputDecoration(
                              labelText: context.t('settings.language'),
                              prefixIcon: const Icon(Icons.language_rounded),
                              border: const OutlineInputBorder(),
                            ),
                            items: app.languages
                                .map(
                                  (language) => DropdownMenuItem<String>(
                                    value: language.code,
                                    child: Text(language.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) app.setLanguageCode(value);
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.t('settings.theme'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: [
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.light,
                                  icon: const Icon(Icons.light_mode_rounded),
                                  label: Text(context.t('settings.theme.light')),
                                ),
                                ButtonSegment<ThemeMode>(
                                  value: ThemeMode.dark,
                                  icon: const Icon(Icons.dark_mode_rounded),
                                  label: Text(context.t('settings.theme.dark')),
                                ),
                              ],
                              selected: {app.themeMode},
                              showSelectedIcon: false,
                              onSelectionChanged: (selection) {
                                app.setThemeMode(selection.first);
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.t('settings.accent'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (var i = 0; i < AppController.accentColors.length; i++)
                                Tooltip(
                                  message: context.t(AppController.accentColors[i].labelKey),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => app.setAccentColorIndex(i),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: AppController.accentColors[i].color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: i == app.accentColorIndex
                                              ? cs.onSurface
                                              : cs.outlineVariant,
                                          width: i == app.accentColorIndex ? 3 : 1,
                                        ),
                                      ),
                                      child: i == app.accentColorIndex
                                          ? const Icon(Icons.check_rounded, color: Colors.white)
                                          : null,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: context.t('settings.dailyTargets'),
                      subtitle: context.t('settings.dailyTargetsSubtitle'),
                      icon: Icons.tune_rounded,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.calories'),
                                  controller: calCtrl,
                                  hint: context.t('settings.kcalPerDay'),
                                  icon: Icons.local_fire_department_rounded,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.water'),
                                  controller: waterCtrl,
                                  hint: context.t('settings.mlPerDay'),
                                  icon: Icons.water_drop_rounded,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _Hint(
                            text: context.t('settings.waterTip'),
                            tone: _HintTone.neutral,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: context.t('settings.thresholds'),
                      subtitle: context.t('settings.thresholdsSubtitle'),
                      icon: Icons.palette_rounded,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.calGreen'),
                                  controller: calTolCtrl,
                                  hint: context.t('settings.kcalToleranceHint'),
                                  icon: Icons.circle,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.calYellow'),
                                  controller: calWarnCtrl,
                                  hint: context.t('settings.kcalToleranceHint'),
                                  icon: Icons.circle,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.waterGreen'),
                                  controller: waterTolCtrl,
                                  hint: context.t('settings.mlToleranceHint'),
                                  icon: Icons.circle,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LabeledField(
                                  title: context.t('settings.waterBlue'),
                                  controller: waterWarnCtrl,
                                  hint: context.t('settings.mlToleranceHint'),
                                  icon: Icons.circle,
                                  validator: (v) => _gt0(v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _Hint(
                            text: context.t('settings.thresholdsTip'),
                            tone: _HintTone.neutral,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: context.t('settings.categoryTargets'),
                      subtitle: context.t('settings.categoryTargetsSubtitle'),
                      icon: Icons.category_rounded,
                      child: Column(
                        children: [
                          _Hint(
                            text: context.t('settings.emptyTargetTip'),
                            tone: _HintTone.neutral,
                          ),
                          const SizedBox(height: 10),
                          ...categories.map((c) {
                            final ctrl = _catCtrls[c.id]!;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CategoryRow(
                                name: localizedCategoryName(context, c.name),
                                emoji: categoryEmoji(c.name),
                                controller: ctrl,
                                onChanged: (v) async {
                                  final x = int.tryParse(v.trim());
                                  await Repo.instance.setCategoryTarget(c.id, x ?? 0);
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        context.t('settings.changesAfterSave'),
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: _DockSave(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;

                        final s = settings.copyWith(
                          targetCalories: int.parse(calCtrl.text.trim()),
                          targetWaterMl: int.parse(waterCtrl.text.trim()),
                          calTolerance: int.parse(calTolCtrl.text.trim()),
                          calWarning: int.parse(calWarnCtrl.text.trim()),
                          waterToleranceMl: int.parse(waterTolCtrl.text.trim()),
                          waterWarningMl: int.parse(waterWarnCtrl.text.trim()),
                        );

                        await Repo.instance.saveSettings(s);

                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('common.saved'))));
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _gt0(String? v) {
    final x = int.tryParse((v ?? '').trim());
    if (x == null || x <= 0) return context.t('validation.numberGtZero');
    return null;
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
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
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? Function(String?) validator;

  const _LabeledField({
    required this.title,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w800),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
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
      ],
    );
  }
}

enum _HintTone { neutral }

class _Hint extends StatelessWidget {
  final String text;
  final _HintTone tone;

  const _Hint({required this.text, required this.tone});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(color: cs.onSurfaceVariant, height: 1.25),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String name;
  final String emoji;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _CategoryRow({
    required this.name,
    required this.emoji,
    required this.controller,
    required this.onChanged,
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
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withOpacity(0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.5)),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: context.t('common.gramsPerDay'),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withOpacity(0.6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: cs.primary.withOpacity(0.65), width: 1.3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockSave extends StatelessWidget {
  final VoidCallback onPressed;
  const _DockSave({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.save_rounded),
          label: Text(context.t('common.save')),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
    );
  }
}
