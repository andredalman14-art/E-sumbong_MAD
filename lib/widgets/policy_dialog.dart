import 'package:material_ui/material_ui.dart';

import '../core/constants/policy_content.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'information_container.dart';
import 'primary_button.dart';

/// Scrollable dialog showing the Terms and Agreement or the Privacy Policy.
/// Content is clearly labelled placeholder text (see [PolicyContent]).
class PolicyDialog extends StatelessWidget {
  const PolicyDialog({super.key, required this.type});

  final PolicyType type;

  static Future<void> show(BuildContext context, PolicyType type) {
    return showDialog<void>(
      context: context,
      builder: (_) => PolicyDialog(type: type),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.of(context).size.height * 0.78;

    return Dialog(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      PolicyContent.title(type),
                      style: AppTextStyles.dialogTitle,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.iconMuted),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const InformationContainer(
                      message: PolicyContent.placeholderNotice,
                    ),
                    for (final section in PolicyContent.sections(type)) ...[
                      const SizedBox(height: 16),
                      Text(section.heading, style: AppTextStyles.policyHeading),
                      const SizedBox(height: 4),
                      Text(section.body, style: AppTextStyles.description),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              child: PrimaryButton(
                label: 'Close',
                height: 48,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
