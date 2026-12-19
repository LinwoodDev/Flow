import 'package:flow/src/generated/i18n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ReminderField extends StatelessWidget {
  final String label;
  final List<int> minutes;
  final ValueChanged<List<int>>? onChanged;

  const ReminderField({
    super.key,
    required this.label,
    required this.minutes,
    this.onChanged,
  });

  String _format(AppLocalizations loc, int value) {
    if (value == 0) return loc.atStart;
    if (value % 1440 == 0) return loc.daysBefore(value ~/ 1440);
    if (value % 60 == 0) return loc.hoursBefore(value ~/ 60);
    return loc.minutesBefore(value);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final options = {
      if (onChanged != null) ...[0, 5, 10, 15, 30, 60, 1440],
      ...minutes,
    }.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          spacing: 8,
          children: [
            for (final value in options)
              FilterChip(
                label: Text(_format(loc, value)),
                selected: minutes.contains(value),
                onSelected: onChanged == null
                    ? null
                    : (selected) {
                        final values = minutes.toSet();
                        if (selected) {
                          values.add(value);
                        } else {
                          values.remove(value);
                        }
                        onChanged!(values.toList()..sort());
                      },
              ),
          ],
        ),
      ],
    );
  }
}
