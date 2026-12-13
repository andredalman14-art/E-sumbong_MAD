import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Checkbox with a custom label. The whole row is tappable (comfortable touch
/// target); links inside [label] keep their own tap handlers.
class LabeledCheckbox extends StatelessWidget {
  const LabeledCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.alignTop = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget label;

  /// Aligns the box with the first line of a multi-line label.
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: alignTop ? 1 : 0),
                child: _Box(checked: value),
              ),
              const SizedBox(width: 10),
              Flexible(child: label),
            ],
          ),
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: checked ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: checked ? AppColors.primary : AppColors.checkboxBorder,
          width: 1.5,
        ),
      ),
      child: checked
          ? const Icon(Icons.check, size: 15, color: AppColors.white)
          : null,
    );
  }
}
