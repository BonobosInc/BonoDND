import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Compact editable autocomplete field: suggestions are optional and any
/// free-form/custom value is accepted and stored exactly as typed.
class DndAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool enabled;

  /// Maps a displayed suggestion label to the value stored in the controller.
  /// Used to show disambiguating suffixes without persisting them.
  final String Function(String option)? valueSelector;

  const DndAutocompleteField({
    super.key,
    required this.controller,
    required this.label,
    required this.options,
    required this.onChanged,
    this.hintText,
    this.enabled = true,
    this.valueSelector,
  });

  @override
  State<DndAutocompleteField> createState() => _DndAutocompleteFieldState();
}

class _DndAutocompleteFieldState extends State<DndAutocompleteField> {
  final FocusNode _focusNode = FocusNode();
  double _fieldWidth = 320;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Iterable<String> _optionsBuilder(TextEditingValue textEditingValue) {
    final query = textEditingValue.text.trim().toLowerCase();
    if (query.isEmpty) return widget.options;
    return widget.options
        .where((option) => option.toLowerCase().contains(query))
        .toList();
  }

  void _onSelected(String value) {
    final storedValue = widget.valueSelector?.call(value) ?? value;
    if (widget.controller.text != storedValue) {
      widget.controller.value = TextEditingValue(
        text: storedValue,
        selection: TextSelection.collapsed(offset: storedValue.length),
      );
    }
    widget.onChanged(storedValue);
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: _optionsBuilder,
      onSelected: _onSelected,
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
        return LayoutBuilder(
          builder: (context, constraints) {
            _fieldWidth = constraints.maxWidth;
            return TextField(
              controller: textController,
              focusNode: focusNode,
              enabled: widget.enabled,
              onChanged: widget.onChanged,
              onSubmitted: (_) => onFieldSubmitted(),
              decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hintText,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(DndRadius.md),
                ),
              ),
            );
          },
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        final values = options.toList();
        if (values.isEmpty) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: p.cardElevated,
            elevation: 8,
            shadowColor: p.shadowSoft,
            borderRadius: BorderRadius.circular(DndRadius.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: 220,
                maxWidth: _fieldWidth,
              ),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 4),
                shrinkWrap: true,
                itemCount: values.length,
                itemBuilder: (context, index) {
                  final option = values[index];
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        option,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
