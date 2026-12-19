import 'package:dnd/configs/version.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class AppStatusDialog extends StatelessWidget {
  final String title;
  final String content;
  final VoidCallback onImageTap;

  const AppStatusDialog({
    super.key,
    required this.title,
    required this.content,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndDialog(
      title: title,
      subtitle: 'v$appVersion',
      iconAsset: DndIcons.inspiration,
      content: GestureDetector(
        onTap: onImageTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(DndRadius.md),
                border: Border.all(color: p.border),
              ),
              child: Text(
                content.trim(),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.55,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                DndIconBadge(asset: DndIcons.logoDnd, size: 38, iconSize: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.appDescription,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          child: Text(loc.close),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

void showAppStatusDialog(BuildContext context, {DndDialogOrigin? origin}) {
  final loc = AppLocalizations.of(context)!;
  String version = appVersion;

  String content = "${loc.bonodnd}\nVersion: $version\n";

  showDndDialog(
    context: context,
    origin: origin,
    builder: (BuildContext context) {
      return AppStatusDialog(
        title: 'BonoDND',
        content: content,
        onImageTap: () {
          _showImageDialog(context);
        },
      );
    },
  );
}

void _showImageDialog(BuildContext context) {
  showDndDialog(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) {
      final p = DndPalette.of(context);
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.gold.withValues(alpha: 0.65),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.shadowSoft,
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/bonobo.png',
                  width: 280,
                  height: 280,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'BonoDND',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: p.textPrimary),
            ),
          ],
        ),
      );
    },
  );
}
