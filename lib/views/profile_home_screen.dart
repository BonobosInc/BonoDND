import 'dart:async';
import 'dart:io';

import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/views/backup/backups_view.dart';
import 'package:dnd/views/character_creator/character_creator.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/views/session/client_view.dart';
import 'package:dnd/views/session/host.dart';
import 'package:dnd/views/session/session_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/appstatus.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/profile_manager.dart';

import 'character_view.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_typography.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'wiki_view.dart';

/// Route observer used to reset Home's double-back exit guard when another
/// route is pushed above or returns to Home.
final RouteObserver<PageRoute<dynamic>> homeRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Finds the character matching a connected client's player name, falling back
/// to the first available profile. Returns null when no profiles exist.
Character? findProfileForClient(List<Character> profiles, String? playerName) {
  if (profiles.isEmpty) return null;
  return profiles.firstWhere(
    (profile) => profile.name == playerName,
    orElse: () => profiles.first,
  );
}

class ProfileHomeScreen extends StatefulWidget {
  final WikiParser wikiParser;
  final ProfileManager? profileManager;
  final RestoreFeedback? restoreFeedback;

  /// Test hooks for Android back-button behavior.
  final bool? isAndroid;
  final VoidCallback? onExitApp;

  const ProfileHomeScreen({
    super.key,
    required this.wikiParser,
    this.profileManager,
    this.restoreFeedback,
    this.isAndroid,
    this.onExitApp,
  });

  @override
  ProfileHomeScreenState createState() => ProfileHomeScreenState();
}

class ProfileHomeScreenState extends State<ProfileHomeScreen> with RouteAware {
  late ProfileManager profileManager;
  bool _isImporting = false;
  bool _isInitializing = true;
  String _searchQuery = '';
  int? _lastPlayedId;
  int? _lastCreatedProfileId;
  static const String _lastProfilePrefKey = 'last_profile_id';
  final TextEditingController _searchController = TextEditingController();
  final SessionManager _sessionManager = SessionManager();
  Timer? _exitResetTimer;
  bool _exitArmed = false;
  PageRoute<dynamic>? _subscribedRoute;
  RestoreFeedback? _restoreFeedback;

  bool get _isAndroid => widget.isAndroid ?? (!kIsWeb && Platform.isAndroid);

  @override
  void initState() {
    super.initState();
    _restoreFeedback = widget.restoreFeedback;
    profileManager = widget.profileManager ?? ProfileManager();
    _initializeProfiles();
    _loadLastPlayed();
  }

  void _dismissRestoreFeedback() {
    if (_restoreFeedback == null) return;
    setState(() => _restoreFeedback = null);
  }

  void _openBackupsFromFeedback() {
    setState(() => _restoreFeedback = null);
    DndNavigator.push(context, (_) => const BackupsPage());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        homeRouteObserver.unsubscribe(this);
      }
      homeRouteObserver.subscribe(this, route);
      _subscribedRoute = route;
    }
  }

  @override
  void didPushNext() {
    _resetExitArmed();
  }

  @override
  void didPopNext() {
    _resetExitArmed();
  }

  void _resetExitArmed({bool hideSnackBar = true}) {
    _exitArmed = false;
    _exitResetTimer?.cancel();
    _exitResetTimer = null;
    if (hideSnackBar && mounted) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
  }

  void _handleSystemBack() {
    if (_exitArmed) {
      _exitArmed = false;
      _exitResetTimer?.cancel();
      _exitResetTimer = null;
      final onExit = widget.onExitApp;
      if (onExit != null) {
        onExit();
      } else {
        SystemNavigator.pop();
      }
      return;
    }
    _exitArmed = true;
    _exitResetTimer?.cancel();
    _exitResetTimer = Timer(
      const Duration(seconds: 2),
      () => _resetExitArmed(hideSnackBar: false),
    );
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(loc.pressBackAgainToExit, textAlign: TextAlign.center),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _loadLastPlayed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt(_lastProfilePrefKey);
      if (!mounted) return;
      if (id != _lastPlayedId) {
        setState(() => _lastPlayedId = id);
      }
    } catch (_) {
      // Preference failures are non-fatal; the home screen still works.
    }
  }

  Future<void> _rememberLastPlayed(Character profile) async {
    if (_lastPlayedId != profile.id) {
      if (mounted) setState(() => _lastPlayedId = profile.id);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastProfilePrefKey, profile.id);
    } catch (_) {
      // Non-fatal: the current-session ordering still works.
    }
  }

  Future<void> _forgetLastPlayedIfNeeded(Character profile) async {
    if (_lastPlayedId != profile.id) return;
    if (mounted) setState(() => _lastPlayedId = null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastProfilePrefKey);
    } catch (_) {}
  }

  @override
  void dispose() {
    _exitResetTimer?.cancel();
    if (_subscribedRoute != null) {
      homeRouteObserver.unsubscribe(this);
      _subscribedRoute = null;
    }
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeProfiles() async {
    await profileManager.initialize();
    if (!mounted) return;
    setState(() {
      _isInitializing = false;
    });
  }

  Future<bool> _prepareCharacter(Character profile) async {
    if (_lastCreatedProfileId != null) {
      setState(() => _lastCreatedProfileId = null);
    }
    try {
      await profileManager.selectProfile(profile);
    } catch (_) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          AppLocalizations.of(context)!.operationFailed,
        );
      }
      return false;
    }
    await _rememberLastPlayed(profile);
    return mounted;
  }

  void _showSavedFeedback(String name) {
    if (!mounted) return;
    showDndSnackBar(context, AppLocalizations.of(context)!.saved);
  }

  void _showCreatedFeedback(String name) {
    if (!mounted) return;
    showDndSnackBar(context, AppLocalizations.of(context)!.characterCreated);
  }

  Future<void> _deleteProfile(Character profile) async {
    final loc = AppLocalizations.of(context)!;
    final confirmDelete = await showDndConfirmDialog(
      context,
      title: loc.deletechar,
      message: loc.deletecharconfirm(profile.name),
      confirmLabel: loc.yes,
      cancelLabel: loc.no,
      iconAsset: DndIcons.close,
      destructive: true,
    );
    if (!confirmDelete || !mounted) return;
    try {
      await profileManager.deleteProfile(profile);
      await _forgetLastPlayedIfNeeded(profile);
      if (!mounted) return;
      setState(() {});
      showDndSnackBar(context, loc.characterDeleted);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  void _openSettings() {
    DndNavigator.push(context, (context) => const SettingsPage());
  }

  void _openWiki({bool promptImportOnOpen = false}) {
    DndNavigator.push(
      context,
      (context) => WikiPage(
        wikiParser: widget.wikiParser,
        promptImportOnOpen: promptImportOnOpen,
      ),
    );
  }

  Future<void> _openSession() async {
    if (_sessionManager.isHosting) {
      if (!mounted) return;
      await DndNavigator.push<void>(
        context,
        (context) => HostPage(
          server: _sessionManager.server!,
          sessionName: _sessionManager.server!.name,
          wikiParser: widget.wikiParser,
          profileManager: profileManager,
        ),
      );
      if (mounted) setState(() {});
      return;
    }
    if (_sessionManager.isConnected) {
      if (!mounted) return;
      final matchingProfile = findProfileForClient(
        profileManager.profiles,
        _sessionManager.client!.playerName,
      );
      if (matchingProfile == null) {
        showDndErrorSnackBar(
          context,
          AppLocalizations.of(context)!.noCharactersFound,
        );
        return;
      }
      await profileManager.selectProfile(matchingProfile);
      if (!mounted) return;
      await DndNavigator.push<void>(
        context,
        (context) => ClientPage(
          client: _sessionManager.client!,
          playerName:
              _sessionManager.client!.playerName ??
              AppLocalizations.of(context)!.unknownPlayer,
          isFromLobby: false,
          profileManager: profileManager,
        ),
      );
      if (mounted) setState(() {});
      return;
    }
    if (!mounted) return;
    await DndNavigator.push<void>(
      context,
      (context) => LobbyPage(
        server: _sessionManager.getOrCreateServer(),
        client: _sessionManager.getOrCreateClient(),
        profiles: profileManager.profiles,
        profileManager: profileManager,
        wikiParser: widget.wikiParser,
        onCreateCharacter: _addNewProfile,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _addNewProfile() async {
    final isEmpty = await widget.wikiParser.isEmpty();
    if (!mounted) return;
    final String? creationChoice = await _askCreationMethod(
      creatorAvailable: !isEmpty,
    );
    if (creationChoice == 'creator') {
      await _navigateToCharacterCreator();
    } else if (creationChoice == 'blank') {
      await _showBlankCharacterDialog();
    } else if (creationChoice == 'import') {
      _openWiki(promptImportOnOpen: true);
    }
  }

  Future<String?> _askCreationMethod({required bool creatorAvailable}) async {
    final loc = AppLocalizations.of(context)!;

    return showDndSheet<String>(
      context,
      builder: (sheetContext, isWide) {
        return DndSheetFrame(
          isWide: isWide,
          title: loc.newchar,
          subtitle: loc.chooseCreationMethod,
          iconAsset: DndIcons.character,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DndActionTile(
                title: loc.characterCreator,
                subtitle: creatorAvailable
                    ? loc.creationCreatorHint
                    : loc.creatorNeedsCompendium,
                iconAsset: DndIcons.spellbook,
                onTap: creatorAvailable
                    ? () => Navigator.of(sheetContext).pop('creator')
                    : null,
                trailing: creatorAvailable
                    ? null
                    : Icon(
                        Icons.lock_outline_rounded,
                        size: 20,
                        color: DndPalette.of(sheetContext).textMuted,
                      ),
              ),
              if (!creatorAvailable) ...[
                const SizedBox(height: 10),
                DndActionTile(
                  title: loc.importwiki,
                  subtitle: loc.compendiumEmptyMessage,
                  iconAsset: DndIcons.book,
                  accentColor: DndPalette.of(sheetContext).accentTeal,
                  onTap: () => Navigator.of(sheetContext).pop('import'),
                ),
              ],
              const SizedBox(height: 10),
              DndActionTile(
                title: loc.blankCharacter,
                subtitle: loc.creationBlankHint,
                iconAsset: DndIcons.scroll,
                onTap: () => Navigator.of(sheetContext).pop('blank'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: Text(loc.abort),
            ),
          ],
        );
      },
    );
  }

  Future<void> _navigateToCharacterCreator() async {
    setState(() => _lastCreatedProfileId = null);
    final createdId = await DndNavigator.push<int>(
      context,
      (context) => CharacterCreatorPage(
        wikiParser: widget.wikiParser,
        profileManager: profileManager,
      ),
    );

    // Refresh the profile list if a character was created and surface it
    // clearly at the top of the list with success feedback.
    if (createdId != null) {
      await _initializeProfiles();
      if (!mounted) return;
      setState(() => _lastCreatedProfileId = createdId);
      showDndSnackBar(context, AppLocalizations.of(context)!.characterCreated);
    }
  }

  Future<void> _showBlankCharacterDialog() async {
    final loc = AppLocalizations.of(context)!;
    String profileName = '';

    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) {
        bool isCreatingProfile = false;
        String? nameError;

        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            Future<void> submit() async {
              final name = profileName.trim();
              if (name.isEmpty) {
                setDialogState(() => nameError = loc.nameRequired);
                return;
              }
              if (nameError != null) {
                setDialogState(() => nameError = null);
              }

              bool exists = profileManager.profiles
                  .map((p) => p.name.toLowerCase())
                  .contains(name.toLowerCase());

              if (exists) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(loc.characterExists(name))),
                );
                return;
              }

              setDialogState(() => isCreatingProfile = true);
              try {
                await profileManager.createProfile(name);
              } catch (_) {
                if (!mounted) return;
                setDialogState(() {
                  isCreatingProfile = false;
                  nameError = loc.operationFailed;
                });
                return;
              }
              if (!mounted) return;
              setDialogState(() => isCreatingProfile = false);

              await _initializeProfiles();
              if (!mounted) return;
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
                _showCreatedFeedback(name);
              }
            }

            return DndSheetFrame(
              isWide: isWide,
              title: loc.newchar,
              subtitle: loc.creationBlankHint,
              iconAsset: DndIcons.scroll,
              body: TextFormField(
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (value) {
                  profileName = value;
                  if (nameError != null) {
                    setDialogState(() => nameError = null);
                  }
                },
                onFieldSubmitted: (_) {
                  if (!isCreatingProfile) submit();
                },
                decoration: InputDecoration(
                  hintText: loc.entercharactername,
                  errorText: nameError,
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(14),
                    child: DndIcon(
                      DndIcons.person,
                      size: 18,
                      color: DndPalette.of(dialogContext).textMuted,
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isCreatingProfile
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: isCreatingProfile ? null : submit,
                  child: isCreatingProfile
                      ? DndCircularProgressIndicator(
                          size: DndSpinnerSize.compact,
                          color: DndPalette.of(dialogContext).onGold,
                        )
                      : Text(loc.create),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _clearDatabase() async {
    final loc = AppLocalizations.of(context)!;
    final count = profileManager.profiles.length;
    final confirmDelete = await showDndConfirmDialog(
      context,
      title: loc.cleardatabase,
      message: loc.clearDatabaseConfirmCount(count),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.hazard,
      destructive: true,
    );

    if (confirmDelete) {
      try {
        await profileManager.clearDatabase();
        profileManager.profiles.clear();
        if (_lastPlayedId != null) {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(_lastProfilePrefKey);
          } catch (_) {}
        }
        if (!mounted) return;
        setState(() => _lastPlayedId = null);
        await _initializeProfiles();
        if (mounted) showDndSnackBar(context, loc.deleted);
      } catch (_) {
        if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
      }
    }
  }

  void showTestBar(BuildContext context) {
    const snackBar = SnackBar(
      content: Text('Diese Funktion existiert aktuell noch nicht'),
      duration: Duration(seconds: 2),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  Future<void> _renameProfile(Character oldProfile) async {
    final loc = AppLocalizations.of(context)!;
    String newName = '';

    await showDndDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        String? nameError;
        bool isSaving = false;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> submit() async {
              final trimmed = newName.trim();
              if (trimmed.isEmpty) {
                setDialogState(() => nameError = loc.nameRequired);
                return;
              }
              setDialogState(() {
                nameError = null;
                isSaving = true;
              });
              try {
                await profileManager.renameProfile(oldProfile.name, trimmed);
                if (!mounted) return;
                await _initializeProfiles();
                if (!mounted) return;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                  _showSavedFeedback(trimmed);
                }
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  isSaving = false;
                  nameError = loc.characterExists(trimmed);
                });
              }
            }

            return DndDialog(
              title: loc.changeName,
              subtitle: oldProfile.name,
              iconAsset: DndIcons.build,
              content: TextFormField(
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (value) {
                  newName = value;
                  if (nameError != null) {
                    setDialogState(() => nameError = null);
                  }
                },
                onFieldSubmitted: (_) {
                  if (!isSaving) submit();
                },
                decoration: InputDecoration(
                  hintText: loc.enternewname,
                  errorText: nameError,
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(14),
                    child: DndIcon(
                      DndIcons.person,
                      size: 18,
                      color: DndPalette.of(dialogContext).textMuted,
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: isSaving ? null : submit,
                  child: isSaving
                      ? DndCircularProgressIndicator(
                          size: DndSpinnerSize.compact,
                          color: DndPalette.of(dialogContext).onGold,
                        )
                      : Text(loc.rename),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _exportFeatsToXml(Character profile) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final archiveBytes = await profileManager.exportProfileArchive(profile);
      final archiveName = '${profile.name}.bdnd.zip';

      if (kIsWeb || Platform.isWindows) {
        final savedUri = await FilePicker.saveFile(
          dialogTitle: loc.saveto,
          fileName: archiveName,
          bytes: archiveBytes,
        );

        if (savedUri != null) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(loc.exportgood)));
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(loc.nosavelocation)));
          }
        }
      } else if (Platform.isAndroid) {
        final directory = await getExternalStorageDirectory();
        final file = File('${directory!.path}/$archiveName');
        await file.writeAsBytes(archiveBytes, flush: true);

        final shareFile = XFile(file.path);

        await SharePlus.instance.share(
          ShareParams(
            files: [shareFile],
            text: '${loc.exportedto}: $archiveName',
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(loc.exportgood)));
        }
      }
    } catch (e) {
      if (mounted) {
        showDndErrorSnackBar(context, loc.exportbad);
      }
      if (kDebugMode) {
        print('Export error: $e');
      }
    } finally {
      await profileManager.closeDB();
    }
  }

  Future<void> showExportDialog(BuildContext context, Character profile) async {
    final loc = AppLocalizations.of(context)!;
    await showDndDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        bool isLoading = false;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return DndDialog(
              title: loc.exportformat,
              subtitle: profile.name,
              iconAsset: DndIcons.trade,
              content: isLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: DndCircularProgressIndicator(
                          size: DndSpinnerSize.medium,
                        ),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DndActionTile(
                          title: 'PDF',
                          subtitle: loc.export,
                          iconAsset: DndIcons.book,
                          onTap: () async {
                            setDialogState(() => isLoading = true);
                            bool success = await profileManager.exportToPDF(
                              profile,
                            );
                            if (!context.mounted) return;
                            setDialogState(() => isLoading = false);
                            if (success) {
                              Navigator.of(context).pop();
                              if (mounted) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(content: Text(loc.exportgood)),
                                );
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(loc.exportbad)),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        DndActionTile(
                          title: loc.archiveFormatTitle,
                          subtitle: loc.archiveFormatSubtitle,
                          iconAsset: DndIcons.trade,
                          onTap: () {
                            Navigator.of(context).pop();
                            _exportFeatsToXml(profile);
                          },
                        ),
                      ],
                    ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _importProfileFromXmlFile() async {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _isImporting = true;
    });

    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['xml', 'zip'],
      );
      // Cancelling the picker is a no-op, not an error.
      if (pickedFile == null || pickedFile.path == null) return;
      final filePath = pickedFile.path!;

      final lowerPath = filePath.toLowerCase();
      if (!lowerPath.endsWith('.xml') &&
          !lowerPath.endsWith('.zip') &&
          !lowerPath.endsWith('.bdnd.zip')) {
        if (mounted) {
          showDndErrorSnackBar(context, loc.onlyxmlallowed);
        }
        return;
      }

      File file = File(filePath);
      await profileManager.createProfileFromXmlFile(file);

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(loc.importgood)));
      }
    } catch (e) {
      if (mounted) {
        showDndErrorSnackBar(context, loc.importbad);
      }
      if (kDebugMode) {
        print('Import error: $e');
      }
    } finally {
      setState(() {
        _isImporting = false;
      });
    }
  }

  PopupMenuItem<String> _menuItem(
    BuildContext context,
    String label,
    String iconAsset,
    String value, {
    Color? color,
  }) {
    final p = DndPalette.of(context);
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          DndIcon(iconAsset, size: 18, color: color ?? p.textSecondary),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: color ?? p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestoreFeedbackBanner(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final failed = _restoreFeedback!.status == RestoreFeedbackStatus.failure;
    final color = failed ? p.error : p.success;
    final message = failed
        ? loc.restoreStartupFailedSnackbar
        : loc.restoreCompletedSnackbar;
    return DndCard(
      key: const ValueKey('restore-feedback-banner'),
      accentColor: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              failed
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: DndTypography.titleCompact.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 0,
                  children: [
                    if (failed)
                      TextButton(
                        key: const ValueKey('restore-feedback-open-backups'),
                        onPressed: _openBackupsFromFeedback,
                        child: Text(loc.openBackups),
                      ),
                    TextButton(
                      key: const ValueKey('restore-feedback-dismiss'),
                      onPressed: _dismissRestoreFeedback,
                      child: Text(loc.dismiss),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
    bool isWide,
  ) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          loc.homeHeroTitle,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: isWide ? 30 : 24, color: p.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          loc.homeHeroSubtitle,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            height: 1.45,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 170,
          child: DndOrnament(color: p.gold.withValues(alpha: 0.85)),
        ),
      ],
    );

    final crest = Container(
      width: isWide ? 68 : 56,
      height: isWide ? 68 : 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            p.gold.withValues(alpha: p.isDark ? 0.26 : 0.22),
            p.surface.withValues(alpha: 0.8),
          ],
        ),
        border: Border.all(color: p.gold.withValues(alpha: 0.55), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.12),
            blurRadius: 22,
            spreadRadius: 2,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: DndIcon(DndIcons.character, size: isWide ? 36 : 30, color: p.gold),
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DndPrimaryButton(
          label: loc.newchar,
          iconAsset: DndIcons.character,
          onPressed: _addNewProfile,
        ),
        const SizedBox(height: 10),
        DndSecondaryButton(
          label: loc.importchar,
          iconAsset: DndIcons.scroll,
          onPressed: _importProfileFromXmlFile,
          expand: true,
        ),
      ],
    );

    return DndCard(
      accentColor: p.gold,
      padding: EdgeInsets.all(isWide ? 26 : 18),
      child: isWide
          ? Row(
              children: [
                crest,
                const SizedBox(width: 20),
                Expanded(child: heading),
                const SizedBox(width: 24),
                SizedBox(width: 268, child: actions),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    crest,
                    const SizedBox(width: 14),
                    Expanded(child: heading),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(width: double.infinity, child: actions),
              ],
            ),
    );
  }

  String _sessionSubtitle(AppLocalizations loc) {
    if (_sessionManager.isHosting) {
      return loc.sessionHostingStatus(
        _sessionManager.server?.name ?? loc.unnamedSession,
      );
    }
    if (_sessionManager.isConnected) {
      return loc.sessionConnectedStatus(
        _sessionManager.client?.sessionName ??
            _sessionManager.client?.playerName ??
            loc.unknownSession,
      );
    }
    return loc.quickSessionSubtitle;
  }

  Widget _buildQuickActions(
    BuildContext context,
    AppLocalizations loc,
    bool isWide,
  ) {
    final p = DndPalette.of(context);
    final tiles = [
      DndActionTile(
        title: loc.compendium,
        subtitle: loc.quickWikiSubtitle,
        iconAsset: DndIcons.book,
        accentColor: p.accentTeal,
        onTap: _openWiki,
      ),
      DndActionTile(
        title: loc.session,
        subtitle: _sessionSubtitle(loc),
        iconAsset: DndIcons.party,
        accentColor: p.accentPurple,
        onTap: _openSession,
      ),
      DndActionTile(
        title: loc.settings,
        subtitle: loc.quickSettingsSubtitle,
        iconAsset: DndIcons.settings,
        accentColor: p.accentCyan,
        onTap: _openSettings,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            Expanded(child: tiles[i]),
            if (i != tiles.length - 1) const SizedBox(width: 14),
          ],
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          tiles[i],
          if (i != tiles.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
    Character profile,
  ) {
    final isLastPlayed = profile.id == _lastPlayedId;
    final isNewlyCreated = profile.id == _lastCreatedProfileId;
    return DndOpenContainer<void>(
      radius: DndRadius.lg,
      onBeforeOpen: () => _prepareCharacter(profile),
      openBuilder: (context) => CharacterView(
        profileManager: profileManager,
        wikiParser: widget.wikiParser,
        profile: profile,
        server: _sessionManager.server,
        client: _sessionManager.client,
      ),
      closedChild: DndCard(
        key: ValueKey('profile-card-${profile.id}'),
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        accentColor: isNewlyCreated
            ? p.accentTeal
            : (isLastPlayed ? p.gold : null),
        child: Row(
          children: [
            DndIconBadge(asset: DndIcons.character, size: 50, iconSize: 27),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontSize: 17.5, color: p.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      DndIcon(
                        isNewlyCreated
                            ? DndIcons.star
                            : (isLastPlayed ? DndIcons.star : DndIcons.person),
                        size: 12,
                        color: isNewlyCreated
                            ? p.accentTeal
                            : (isLastPlayed ? p.gold : p.textMuted),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          isNewlyCreated
                              ? loc.characterCreated
                              : (isLastPlayed
                                    ? loc.lastPlayed
                                    : loc.openCharacter),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: (isNewlyCreated || isLastPlayed)
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isNewlyCreated
                                ? p.accentTeal
                                : (isLastPlayed ? p.gold : p.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Builder(
              builder: (menuContext) => PopupMenuButton<String>(
                popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                tooltip: loc.moreActions,
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: p.textSecondary,
                  size: 20,
                ),
                onSelected: (value) async {
                  if (value == 'delete') {
                    await _deleteProfile(profile);
                  } else if (value == 'dump') {
                    await showExportDialog(context, profile);
                  } else if (value == 'rename') {
                    await _renameProfile(profile);
                  }
                },
                itemBuilder: (BuildContext context) {
                  return [
                    _menuItem(context, loc.rename, DndIcons.build, 'rename'),
                    _menuItem(context, loc.export, DndIcons.trade, 'dump'),
                    const PopupMenuDivider(),
                    _menuItem(
                      context,
                      loc.deletechar,
                      DndIcons.close,
                      'delete',
                      color: p.error,
                    ),
                  ];
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final profiles = profileManager.getProfiles();
    final query = _searchQuery.trim().toLowerCase();
    final visibleProfiles =
        (query.isEmpty
                ? profiles
                : profiles
                      .where(
                        (profile) => profile.name.toLowerCase().contains(query),
                      )
                      .toList())
            .toList();
    if (_lastPlayedId != null) {
      final lastIndex = visibleProfiles.indexWhere(
        (profile) => profile.id == _lastPlayedId,
      );
      if (lastIndex > 0) {
        final lastPlayed = visibleProfiles.removeAt(lastIndex);
        visibleProfiles.insert(0, lastPlayed);
      }
    }
    if (_lastCreatedProfileId != null) {
      final createdIndex = visibleProfiles.indexWhere(
        (profile) => profile.id == _lastCreatedProfileId,
      );
      if (createdIndex > 0) {
        final created = visibleProfiles.removeAt(createdIndex);
        visibleProfiles.insert(0, created);
      }
    }

    return PopScope(
      canPop: !_isAndroid,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_isAndroid) return;
        _handleSystemBack();
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: 'BonoDND',
          subtitle: loc.appTagline,
          iconAsset: DndIcons.logoDnd,
          actions: [
            Builder(
              builder: (menuContext) => PopupMenuButton<String>(
                popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                tooltip: loc.moreActions,
                icon: Icon(Icons.more_vert_rounded, color: p.gold),
                onSelected: (value) async {
                  switch (value) {
                    case 'clear':
                      await _clearDatabase();
                      break;
                    case 'info':
                      showAppStatusDialog(context);
                      break;
                  }
                },
                itemBuilder: (BuildContext context) {
                  return [
                    _menuItem(
                      context,
                      loc.appStatus,
                      DndIcons.inspiration,
                      'info',
                    ),
                    _menuItem(
                      context,
                      loc.cleardatabase,
                      DndIcons.hazard,
                      'clear',
                      color: p.error,
                    ),
                  ];
                },
              ),
            ),
          ],
        ),
        body: DndBackdrop(
          child: DndStateSwitcher(
            child: _isImporting || _isInitializing
                ? const DndLoadingState(key: ValueKey('home-loading'))
                : KeyedSubtree(
                    key: const ValueKey('home-content'),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final isCompact = width < DndBreakpoints.compact;
                        final isWide = width >= 900;
                        final horizontalPadding = isCompact
                            ? 16.0
                            : (width < 1200 ? 24.0 : 32.0);

                        return DndSafeScrollView(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            isCompact ? 16 : 24,
                            horizontalPadding,
                            36,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1160),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_restoreFeedback != null) ...[
                                    _buildRestoreFeedbackBanner(
                                      context,
                                      loc,
                                      p,
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                  _buildHero(context, loc, p, isWide),
                                  const SizedBox(height: 26),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DndSectionHeader(
                                          title: loc.characters,
                                          iconAsset: DndIcons.party,
                                        ),
                                      ),
                                      if (profiles.isNotEmpty)
                                        DndBadge(
                                          label: '${profiles.length}',
                                          iconAsset: DndIcons.person,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  if (profiles.isEmpty)
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: isCompact ? 10 : 30,
                                      ),
                                      child: DndEmptyState(
                                        iconAsset: DndIcons.adventureBook,
                                        title: loc.nocharfound,
                                        message: loc.noCharactersMessage,
                                        actionLabel: loc.createnewchar,
                                        onAction: _addNewProfile,
                                        secondaryActionLabel: loc.importchar,
                                        onSecondaryAction:
                                            _importProfileFromXmlFile,
                                      ),
                                    )
                                  else ...[
                                    if (profiles.length > 3) ...[
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 380,
                                        ),
                                        child: TextField(
                                          controller: _searchController,
                                          onChanged: (value) => setState(
                                            () => _searchQuery = value,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: loc.searchCharacters,
                                            prefixIcon: Padding(
                                              padding: const EdgeInsets.all(13),
                                              child: DndIcon(
                                                DndIcons.search,
                                                size: 19,
                                                color: p.textMuted,
                                              ),
                                            ),
                                            suffixIcon: _searchQuery.isEmpty
                                                ? null
                                                : IconButton(
                                                    tooltip: loc.abort,
                                                    icon: Icon(
                                                      Icons.close_rounded,
                                                      size: 18,
                                                    ),
                                                    onPressed: () {
                                                      _searchController.clear();
                                                      setState(
                                                        () => _searchQuery = '',
                                                      );
                                                    },
                                                  ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    if (visibleProfiles.isEmpty)
                                      DndEmptyState(
                                        iconAsset: DndIcons.search,
                                        title: loc.nocharfound,
                                        message: loc.noSearchResultsHint,
                                        actionLabel: loc.clearSearch,
                                        onAction: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    else
                                      LayoutBuilder(
                                        builder: (context, gridConstraints) {
                                          final gridWidth =
                                              gridConstraints.maxWidth;
                                          final columns = gridWidth >= 980
                                              ? 3
                                              : (gridWidth >= 620 ? 2 : 1);
                                          const spacing = 14.0;
                                          final cardWidth =
                                              (gridWidth -
                                                  spacing * (columns - 1)) /
                                              columns;
                                          return Wrap(
                                            spacing: spacing,
                                            runSpacing: spacing,
                                            children: visibleProfiles
                                                .map(
                                                  (profile) => SizedBox(
                                                    width: cardWidth,
                                                    child: _buildProfileCard(
                                                      context,
                                                      loc,
                                                      p,
                                                      profile,
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          );
                                        },
                                      ),
                                  ],
                                  const SizedBox(height: 30),
                                  DndSectionHeader(
                                    title: loc.quickActions,
                                    iconAsset: DndIcons.explore,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildQuickActions(context, loc, isWide),
                                  const SizedBox(height: 30),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
