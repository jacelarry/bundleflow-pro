import 'package:flutter/material.dart';

class BulkActionsBox extends StatelessWidget {
  final void Function()? onImportExcel;
  final void Function()? onImportContacts;
  final void Function()? onQuickSend;
  final void Function()? onInteractiveSms;

  const BulkActionsBox({
    super.key,
    this.onImportExcel,
    this.onImportContacts,
    this.onQuickSend,
    this.onInteractiveSms,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: Icons.file_upload,
                  label: 'Import Excel',
                  color: Colors.green,
                  onTap: onImportExcel,
                ),
                _ActionButton(
                  icon: Icons.contacts,
                  label: 'Import Contacts',
                  color: Colors.orange,
                  onTap: onImportContacts,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: Icons.send,
                  label: 'Quick Send',
                  color: Colors.blue,
                  onTap: onQuickSend,
                ),
                _ActionButton(
                  icon: Icons.menu_book,
                  label: 'Interactive SMS',
                  color: Colors.indigo,
                  onTap: onInteractiveSms,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final void Function()? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 100,
        height: 90,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
