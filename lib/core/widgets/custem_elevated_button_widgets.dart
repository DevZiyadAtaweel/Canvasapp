import 'package:flutter/material.dart';
import 'package:moftahak/core/constants/app_text_styles.dart';

import '../../core/constants/app_colors.dart';

class CustemElevatedbuttonWidgets extends StatefulWidget {
  const CustemElevatedbuttonWidgets({
    super.key,
    required this.textButton,
    required this.width,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.styly,
  });
  final VoidCallback? onPressed;
  final String textButton;
  final double width;
  final Widget? icon;
  final bool isLoading;
  final Widget? styly;
  @override
  State<CustemElevatedbuttonWidgets> createState() =>
      _CustemElevatedbuttonWidgetsState();
}

class _CustemElevatedbuttonWidgetsState
    extends State<CustemElevatedbuttonWidgets> {
  // ⬅ أيقونة اختيارية

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 55,
      width: widget.width,
      child: ElevatedButton(
        onPressed: widget.isLoading ? null : widget.onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.kPrimaryPurple,
          foregroundColor: Colors.white,
          elevation: 5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),

        // 👇 هنا المنطق الجديد
        child: widget.isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : widget.icon == null
            ? Text(
                widget.textButton,
                style: AppTextStyles.almarai700style20.copyWith(
                  fontSize: 19,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  widget.icon!,
                  const SizedBox(width: 8),
                  Text(
                    widget.textButton,
                    style: AppTextStyles.almarai700style20.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
