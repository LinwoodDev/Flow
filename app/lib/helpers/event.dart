import 'package:material_ui/material_ui.dart';
import 'package:material_leap/material_leap.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:flow_api/models/event/model.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:flow/src/generated/i18n/app_localizations.dart';

extension EventStatusHelper on EventStatus {
  String getLocalizedName(BuildContext context) {
    switch (this) {
      case EventStatus.confirmed:
        return AppLocalizations.of(context).confirmed;
      case EventStatus.draft:
        return AppLocalizations.of(context).draft;
      case EventStatus.cancelled:
        return AppLocalizations.of(context).cancelled;
    }
  }

  IconGetter get icon {
    switch (this) {
      case EventStatus.confirmed:
        return IconGetter(
          PhosphorIconsLight.checkCircle,
          PhosphorIconsFill.checkCircle,
        );
      case EventStatus.draft:
        return IconGetter(
          PhosphorIconsLight.fileDashed,
          PhosphorIconsFill.fileDashed,
        );
      case EventStatus.cancelled:
        return IconGetter(
          PhosphorIconsLight.xCircle,
          PhosphorIconsFill.xCircle,
        );
    }
  }

  Color getColor() {
    switch (this) {
      case EventStatus.confirmed:
        return Colors.green;
      case EventStatus.draft:
        return Colors.orange;
      case EventStatus.cancelled:
        return Colors.red;
    }
  }
}

/// Entry overrides take precedence over the linked event, then status defaults.
extension CalendarItemColorHelper on CalendarItem {
  Color getColor([Event? event]) {
    final value = color ?? event?.color;
    return value == null ? status.getColor() : Color(value);
  }
}

Color eventColorForeground(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : Colors.black;
