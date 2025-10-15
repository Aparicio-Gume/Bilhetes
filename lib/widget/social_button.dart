import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:bilhetes/pallete.dart';

class SocialButton extends StatelessWidget {
  final String iconName;
  final String label;
  final double horizontalPadding;
  final VoidCallback onPressed;

  const SocialButton({
    super.key,
    required this.iconName,
    required this.label,
    this.horizontalPadding = 70,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: SizedBox(
        width: 250, height: 50,
        child: TextButton.icon(
          onPressed: onPressed,
          icon: SvgPicture.asset(
            'assets/svgs/$iconName.svg',
            width: 25,
            height: 25,
            colorFilter: const ColorFilter.mode(Pallete.whiteColor, BlendMode.srcIn),
          ),
          label: Text(
            label,
            style: const TextStyle(
              color: Pallete.whiteColor,
              fontSize: 17,
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Pallete.borderColor, width: 3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }
}