import 'package:material_ui/material_ui.dart';

/// A right to left text field that never changes what is typed.
///
/// Every keyboard and framework helper that could rewrite text is off.
class FaithfulTextField extends StatelessWidget {
  const FaithfulTextField({
    super.key,
    required this.controller,
    required this.decoration,
    required this.onChanged,
    this.multiline = false,
    this.style,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final ValueChanged<String> onChanged;
  final bool multiline;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    decoration: decoration,
    onChanged: onChanged,
    style: style,
    textDirection: TextDirection.rtl,
    keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
    textInputAction: multiline ? TextInputAction.newline : TextInputAction.next,
    minLines: multiline ? 8 : 1,
    maxLines: multiline ? null : 1,
    autocorrect: false,
    enableSuggestions: false,
    textCapitalization: TextCapitalization.none,
    smartDashesType: SmartDashesType.disabled,
    smartQuotesType: SmartQuotesType.disabled,
    spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
  );
}
