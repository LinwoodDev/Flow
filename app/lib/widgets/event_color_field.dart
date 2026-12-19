import 'package:flow/src/generated/i18n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// An optional opaque color, with presets and validated RGB hexadecimal input.
class EventColorField extends StatefulWidget {
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool readOnly;

  const EventColorField({
    super.key,
    this.value,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  State<EventColorField> createState() => _EventColorFieldState();
}

class _EventColorFieldState extends State<EventColorField> {
  static const _presets = [
    Colors.green,
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.blue,
    Colors.pink,
    Colors.purple,
    Colors.teal,
  ];
  late final TextEditingController _controller;

  String _hex(int? value) => value == null
      ? ''
      : (value & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase();

  int? _parse(String value) {
    final hex = value.trim().replaceFirst(RegExp(r'^#'), '');
    return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)
        ? 0xff000000 | int.parse(hex, radix: 16)
        : null;
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _hex(widget.value));
  }

  @override
  void didUpdateWidget(covariant EventColorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        _parse(_controller.text) != widget.value) {
      _controller.text = _hex(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int? value) {
    _controller.text = _hex(value);
    widget.onChanged(value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = _parse(_controller.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(l10n.color, style: Theme.of(context).textTheme.titleSmall),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(l10n.defaultColor),
              selected: _controller.text.trim().isEmpty,
              onSelected: widget.readOnly ? null : (_) => _select(null),
            ),
            for (final color in _presets)
              Tooltip(
                message: '#${_hex(color.toARGB32())}',
                child: Semantics(
                  label: '${l10n.color} #${_hex(color.toARGB32())}',
                  selected: selected == color.toARGB32(),
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor:
                          ThemeData.estimateBrightnessForColor(color) ==
                              Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                    onPressed: widget.readOnly
                        ? null
                        : () => _select(color.toARGB32()),
                    icon: Icon(
                      selected == color.toARGB32()
                          ? Icons.check
                          : Icons.circle_outlined,
                      size: 18,
                    ),
                  ),
                ),
              ),
          ],
        ),
        TextFormField(
          controller: _controller,
          readOnly: widget.readOnly,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            labelText: l10n.colorHex,
            hintText: '4CAF50',
            prefixText: '#',
            filled: true,
            suffixIcon: selected == null
                ? null
                : Icon(Icons.circle, color: Color(selected)),
          ),
          validator: (value) =>
              value == null || value.trim().isEmpty || _parse(value) != null
              ? null
              : l10n.invalidColorHex,
          onChanged: (value) {
            final color = _parse(value);
            if (color != null || value.trim().isEmpty) {
              widget.onChanged(color);
            }
            setState(() {});
          },
        ),
      ],
    );
  }
}
