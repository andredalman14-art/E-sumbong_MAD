import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// Light violet-tinted notice with an info icon. Text wraps on small screens.
class InformationContainer extends StatelessWidget {
  const InformationContainer({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.infoBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.infoBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.iconMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTextStyles.info)),
        ],
      ),
    );
  }
}
