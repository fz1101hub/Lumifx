import 'package:flutter/material.dart';

import 'app_text.dart';

/// Asks before the back button or gesture leaves [child] with something
/// written and not saved. [state] says what is written now: whatever can be
/// compared to what it was when the page opened.
class UnsavedGuard extends StatefulWidget {
  const UnsavedGuard({required this.state, required this.child, super.key});

  final Object? state;
  final Widget child;

  @override
  State<UnsavedGuard> createState() => _UnsavedGuardState();
}

class _UnsavedGuardState extends State<UnsavedGuard> {
  late final Object? _before = widget.state;

  @override
  void initState() {
    super.initState();
    _before;
  }

  Future<void> _ask() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.leaveUnsaved),
        content: Text(l10n.leaveUnsavedText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.leave),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.keepEditing),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: widget.state == _before,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) {
            _ask();
          }
        },
        child: widget.child,
      );
}
