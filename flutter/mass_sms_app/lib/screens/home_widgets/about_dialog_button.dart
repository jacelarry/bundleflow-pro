import 'package:flutter/material.dart';

class AboutDialogButton extends StatelessWidget {
  final VoidCallback onShowAbout;
  const AboutDialogButton({super.key, required this.onShowAbout});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.info),
      tooltip: 'About',
      onPressed: onShowAbout,
    );
  }
}
