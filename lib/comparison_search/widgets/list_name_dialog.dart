import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Asks for a list name (used for saving and renaming comparison lists).
/// Returns the trimmed name, or null if cancelled.
Future<String?> askListName(
  BuildContext context, {
  String title = 'Save comparison',
  String initial = '',
  String action = 'Save',
}) async {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController(text: initial);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.background,
      title: Text(title),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. Exam Study Spots'),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, controller.text.trim());
            }
          },
          child: Text(action),
        ),
      ],
    ),
  );
  // Not disposed here: the dialog may still be animating closed.
  return name;
}
