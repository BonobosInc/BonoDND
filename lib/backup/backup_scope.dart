import 'package:dnd/backup/backup_controller.dart';
import 'package:flutter/widgets.dart';

class BackupScope extends InheritedNotifier<BackupController> {
  const BackupScope({
    super.key,
    required BackupController controller,
    required super.child,
  }) : super(notifier: controller);

  static BackupController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BackupScope>()?.notifier;
  }
}
