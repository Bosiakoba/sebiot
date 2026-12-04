import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../application/sockets_controller.dart';

/// Opens a tactile bottom sheet to rename an appliance socket.
Future<String?> showRenameSocketSheet(
  BuildContext context, {
  required String initial,
}) => showTactileSheet<String>(
  context: context,
  builder: (_) => _RenameSocketSheet(initial: initial),
);

class _RenameSocketSheet extends StatefulWidget {
  const _RenameSocketSheet({required this.initial});
  final String initial;

  @override
  State<_RenameSocketSheet> createState() => _RenameSocketSheetState();
}

class _RenameSocketSheetState extends State<_RenameSocketSheet> {
  late final _name = TextEditingController(text: widget.initial);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TactileSheetHeader(
          icon: Icons.edit_outlined,
          title: SocketStrings.renameTitle,
          subtitle: SocketStrings.renameSubtitle,
        ),
        const SizedBox(height: Space.lg),
        TextFormField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: SocketStrings.renameField,
            prefixIcon: Icon(Icons.electrical_services_rounded),
          ),
          onFieldSubmitted: (_) => _save(),
          validator: (v) => SocketsController.isValidName(v ?? '')
              ? null
              : SocketStrings.renameError,
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(CommonStrings.cancel),
              ),
            ),
            const SizedBox(width: Space.smd),
            Expanded(
              child: FilledButton(
                onPressed: _save,
                child: const Text(CommonStrings.save),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
