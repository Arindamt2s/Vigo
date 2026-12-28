import 'package:flutter/material.dart';

import 'package:vigo/Constants/inspectionColors.dart';
import 'package:vigo/Inspections/Food/Model/foodFormat.dart';

// Small widgets shared by every tab of the food inspection.

InputDecoration foodInputDecoration({
  String? hint,
  String? errorText,
  IconData? prefixIcon,
  IconData? suffixIcon,
  bool locked = false,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
    errorText: errorText,
    isDense: true,
    filled: true,
    fillColor: locked ? AppColors.readOnlyFill : Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    prefixIcon: prefixIcon == null
        ? null
        : Icon(prefixIcon, size: 20, color: AppColors.primaryLight),
    suffixIcon: suffixIcon == null
        ? null
        : Icon(suffixIcon, size: 22, color: AppColors.textMuted),
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary, 1.6),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error, 1.6),
  );
}

/// White card with an icon and a title.
class FoodCard extends StatelessWidget {
  const FoodCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}

/// Fields side by side on a tablet, one below the other on a phone.
class FoodFieldRow extends StatelessWidget {
  const FoodFieldRow({super.key, required this.children, this.flex = const []});

  final List<Widget> children;
  final List<int> flex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: child,
                ),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(width: 14),
                Expanded(
                  flex: index < flex.length ? flex[index] : 1,
                  child: child,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A label above any field. Adds a red * when it is required.
class FoodLabeled extends StatelessWidget {
  const FoodLabeled({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final bool required;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Text the user types.
class FoodTextField extends StatelessWidget {
  const FoodTextField({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint,
    this.errorText,
    this.lines = 1,
    this.maxLength = 100,
    this.words = false,
  });

  /// Only the starting text. After that the field keeps its own text.
  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? errorText;
  final int lines;
  final int maxLength;

  /// Capital letter on each word, for names.
  final bool words;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 4,
      maxLength: maxLength,
      // The counter shows only on long texts.
      buildCounter: maxLength < 1000
          ? (context,
                  {required currentLength,
                  required isFocused,
                  required maxLength}) =>
              null
          : null,
      textCapitalization:
          words ? TextCapitalization.words : TextCapitalization.sentences,
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      decoration: foodInputDecoration(hint: hint, errorText: errorText),
    );
  }
}

/// Grey box with text that can't be changed.
class FoodReadOnlyField extends StatelessWidget {
  const FoodReadOnlyField({super.key, required this.text, this.hint = 'Not set'});

  final String text;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.readOnlyFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text.isEmpty ? hint : text,
        style: TextStyle(
          fontSize: 14,
          color: text.isEmpty
              ? AppColors.textMuted
              : AppColors.textDark,
        ),
      ),
    );
  }
}

/// Looks like a text field but opens something when tapped.
class FoodTapField extends StatelessWidget {
  const FoodTapField({
    super.key,
    required this.text,
    required this.hint,
    required this.onTap,
    this.icon,
    this.errorText,
  });

  final String text;
  final String hint;
  final IconData? icon;
  final String? errorText;

  /// Null while the field can't be used.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap == null
            ? null
            : () {
                FocusManager.instance.primaryFocus?.unfocus();
                onTap!();
              },
        child: InputDecorator(
          isEmpty: text.isEmpty,
          decoration: foodInputDecoration(
            hint: hint,
            errorText: errorText,
            prefixIcon: icon,
            suffixIcon: Icons.keyboard_arrow_down,
          ),
          child: text.isEmpty
              ? null
              : Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Date field. [value] and the result are yyyy-MM-dd.
class FoodDateField extends StatelessWidget {
  const FoodDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final first = DateTime(now.year - 2);
    final last = DateTime(now.year + 5);
    var initial = DateTime.tryParse(value) ?? now;
    if (initial.isBefore(first) || initial.isAfter(last)) initial = now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) onChanged(FoodFormat.dbDate(picked));
  }

  @override
  Widget build(BuildContext context) {
    return FoodTapField(
      text: FoodFormat.date(value),
      hint: 'MM/DD/YYYY',
      icon: Icons.calendar_month_outlined,
      errorText: errorText,
      onTap: () => _pick(context),
    );
  }
}

/// Time field. [value] and the result are HH:mm.
class FoodTimeField extends StatelessWidget {
  const FoodTimeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final minutes = FoodFormat.minutes(value);
    final picked = await showTimePicker(
      context: context,
      initialTime: minutes == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked != null) {
      onChanged(FoodFormat.dbTime(picked.hour, picked.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FoodTapField(
      text: FoodFormat.time(value),
      hint: '--:-- --',
      icon: Icons.schedule,
      errorText: errorText,
      onTap: () => _pick(context),
    );
  }
}

// ---------------- Choice list ----------------

class FoodOption<T> {
  const FoodOption({required this.value, required this.title, this.subtitle});

  final T value;
  final String title;
  final String? subtitle;
}

/// What the user did in the list. [value] is null when "Clear" was tapped.
class FoodChoice<T> {
  const FoodChoice(this.value);
  final T? value;
}

/// Opens a list from the bottom of the screen, with a search box when it is
/// long. Gives null when the user closes it without choosing.
Future<FoodChoice<T>?> showFoodOptions<T>(
  BuildContext context, {
  required String title,
  required List<FoodOption<T>> options,
  T? selected,
}) {
  return showModalBottomSheet<FoodChoice<T>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    builder: (_) => _OptionsSheet<T>(
      title: title,
      options: options,
      selected: selected,
    ),
  );
}

class _OptionsSheet<T> extends StatefulWidget {
  const _OptionsSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<FoodOption<T>> options;
  final T? selected;

  @override
  State<_OptionsSheet<T>> createState() => _OptionsSheetState<T>();
}

class _OptionsSheetState<T> extends State<_OptionsSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final options = widget.options
        .where((option) => '${option.title} ${option.subtitle ?? ''}'
            .toLowerCase()
            .contains(query))
        .toList();

    return Padding(
      // Keeps the list above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  if (widget.selected != null)
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(context, FoodChoice<T>(null)),
                      child: const Text('Clear'),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (widget.options.length > 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (text) => setState(() => _query = text),
                  autocorrect: false,
                  decoration: foodInputDecoration(
                    hint: 'Search',
                    prefixIcon: Icons.search,
                  ),
                ),
              ),
            Flexible(
              child: options.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('Nothing found'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options[index];
                        final subtitle = option.subtitle;
                        return ListTile(
                          title: Text(option.title),
                          subtitle: subtitle == null ? null : Text(subtitle),
                          trailing: option.value == widget.selected
                              ? const Icon(
                                  Icons.check,
                                  color: AppColors.primary,
                                )
                              : null,
                          onTap: () => Navigator.pop(
                            context,
                            FoodChoice<T>(option.value),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
