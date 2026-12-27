import 'package:flutter/material.dart';

Future<bool> showDestructiveConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  String deleteLabel = 'Delete',
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(deleteLabel),
            ),
          ],
        ),
      ) ??
      false;
}
