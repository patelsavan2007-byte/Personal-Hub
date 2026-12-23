import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';

/// Round colored icon badge for categories and accounts.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
    this.iconSize = 18,
  });

  factory CategoryBadge.fromKey({
    Key? key,
    required String? iconKey,
    required int colorValue,
    double size = 36,
    double iconSize = 18,
  }) {
    return CategoryBadge(
      key: key,
      icon: IconRegistry.fromKey(iconKey),
      color: Color(colorValue),
      size: size,
      iconSize: iconSize,
    );
  }

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// Small rectangular badge showing an account icon and name.
class AccountBadge extends StatelessWidget {
  const AccountBadge({
    super.key,
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  final String name;
  final String? iconKey;
  final int colorValue;

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(IconRegistry.fromKey(iconKey, fallback: Icons.account_balance_wallet_rounded), size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          name,
          style: Theme.of(context).textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
