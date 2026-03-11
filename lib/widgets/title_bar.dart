import 'package:flutter/material.dart';
import 'package:harbor/theme/app_theme.dart';

class TitleBar extends StatelessWidget {
  const TitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      color: AppColors.surface,
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Text('⚓', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          const Text(
            'Harbor',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const Spacer(),
          _buildWindowControls(),
        ],
      ),
    );
  }

  Widget _buildWindowControls() {
    return Row(
      children: [
        _WindowButton(icon: Icons.remove, onPressed: () {}),
        _WindowButton(icon: Icons.crop_square, size: 14, onPressed: () {}),
        _WindowButton(icon: Icons.close, onPressed: () {}),
      ],
    );
  }
}

class _WindowButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback onPressed;

  const _WindowButton({
    required this.icon,
    required this.onPressed,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 38,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: InkWell(
          onTap: onPressed,
          hoverColor: AppColors.surface2,
          child: Center(
            child: Icon(icon, size: size, color: AppColors.textMuted),
          ),
        ),
      ),
    );
  }
}
