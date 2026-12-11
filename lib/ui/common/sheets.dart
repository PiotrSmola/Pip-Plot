// Shared building blocks for bottom sheets, dialogs, snack bars and the form
// fields used by every editing flow.
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import 'localized.dart';

typedef FieldBuilder = List<Widget> Function(
  BuildContext context,
  StateSetter setState,
);

Future<void> showSheet(BuildContext context, String title, Widget child) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
              ),
              const Divider(height: 30),
              child,
            ],
          ),
        ),
      ),
    );

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(
  BuildContext context,
  String title,
  String action, {
  String? body,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<void> showFormSheet(
  BuildContext context,
  String title,
  FieldBuilder fields,
  Future<void> Function() save,
) {
  final formKey = GlobalKey<FormState>();
  var busy = false;
  String? error;
  return showSheet(
    context,
    title,
    StatefulBuilder(
      builder: (sheetContext, setState) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in fields(sheetContext, setState))
              Padding(padding: const EdgeInsets.only(bottom: 16), child: field),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  error!,
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                ),
              ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => busy = true);
                      try {
                        await save();
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      } catch (e) {
                        if (sheetContext.mounted) {
                          setState(() {
                            busy = false;
                            error = problemMessage(e, sheetContext.t);
                          });
                        }
                      }
                    },
              child: Text(sheetContext.t.save),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget textInput(
  BuildContext context,
  String label,
  ValueChanged<String> onChanged, {
  String value = '',
  bool required = false,
  bool numeric = false,
}) => TextFormField(
  initialValue: value,
  onChanged: onChanged,
  maxLength: numeric ? null : 250,
  decoration: InputDecoration(labelText: label, counterText: ''),
  keyboardType: numeric
      ? const TextInputType.numberWithOptions(decimal: true)
      : TextInputType.text,
  validator: (text) =>
      required && (text ?? '').trim().isEmpty ? context.t.requiredField : null,
);

Widget choiceInput<T extends Object>(
  String label,
  T selected,
  Map<T, String> options,
  ValueChanged<T> onChanged, {
  Widget? Function(T value)? iconFor,
  bool compact = false,
}) => Builder(
  builder: (context) {
    final wrap = MediaQuery.textScalerOf(context).scale(16) >= 26;
    return DropdownButtonFormField<T>(
      key: ValueKey((label, selected)),
      isExpanded: true,
      isDense: !wrap,
      initialValue: selected,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: compact && !wrap
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 16)
            : null,
      ),
      style: Theme.of(context).textTheme.bodyLarge
          ?.copyWith(fontSize: compact && !wrap ? 14 : 16),
      items: [
        for (final MapEntry(:key, :value) in options.entries)
          DropdownMenuItem(
            value: key,
            child: Row(
              children: [
                if (iconFor?.call(key) case final icon?) ...[
                  icon,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    value,
                    maxLines: wrap ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  },
);

Widget dayInput(
  BuildContext context,
  String day,
  ValueChanged<String> onChanged, {
  String? label,
}) => OutlinedButton.icon(
  icon: const Icon(Icons.calendar_today_outlined),
  label: Text('${label ?? context.t.date} · ${context.dayLabel(day)}'),
  onPressed: () async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseDay(day),
      firstDate: DateTime(1800),
      lastDate: DateTime(2250, 12, 31),
    );
    if (picked != null) onChanged(dayKey(picked));
  },
);

class ControlPair extends StatelessWidget {
  const ControlPair({
    super.key,
    required this.first,
    required this.second,
    this.minWidth = 352,
  });
  final Widget first;
  final Widget second;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      return constraints.maxWidth >= minWidth * scale
          ? Row(
              spacing: 10,
              children: [
                Expanded(child: first),
                Expanded(child: second),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [first, second],
            );
    },
  );
}

class QuietState extends StatelessWidget {
  const QuietState(this.icon, this.label, {super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
}
