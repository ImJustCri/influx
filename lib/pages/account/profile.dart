import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../../models/profile.dart';
import '../../providers/profile_provider.dart';
import '../../theme.dart';
import '../../widgets/app_container.dart';
import '../../widgets/full_page_loading.dart';
import '../../widgets/page_padding.dart';
import '../../widgets/settings_tile.dart';
import '../../widgets/user_qr_dialog.dart';
import '../account/security_page.dart';
import '../initial_page.dart';
import '../periods/periods_overview_page.dart';
import '../preferences/interface_settings_page.dart';
import 'edit_profile_page.dart';
import '../../widgets/constrained_app_bar.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  String _obscureEmail(String email) {
    if (!email.contains('@')) return '••••••••';

    final parts = email.split('@');
    final name = parts[0];
    final domain = parts[1];

    final maskedName = name.length > 2
        ? '${name[0]}${'•' * (name.length - 2)}${name[name.length - 1]}'
        : '•••';

    final domainParts = domain.split('.');

    if (domainParts.length > 1) {
      final domainName = domainParts[0];
      final tld = domainParts.sublist(1).join('.');
      final maskedDomain = domainName.length > 2
          ? '${domainName[0]}${'•' * (domainName.length - 2)}${domainName[domainName.length - 1]}'
          : '•••';

      return '$maskedName@$maskedDomain.$tld';
    }

    return '$maskedName@$domain';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfileAsyncValue = ref.watch(profileProvider);

    return Scaffold(
      appBar: ConstrainedAppBar(
        appBar: AppBar(
          title: const Text("Il tuo profilo"),
          centerTitle: true,
        ),
      ),
      body: userProfileAsyncValue.when(
        loading: () => _buildLoadingScreen(context),
        error: (error, stackTrace) => _buildErrorScreen(context, error),
        data: (userProfile) {
          if (userProfile == null) {
            return const PagePadding(
              constrainWidth: true,
              child: Center(
                child: Text("Profilo non trovato"),
              ),
            );
          }

          return SingleChildScrollView(
            child: _buildProfileContent(
              context,
              ref,
              userProfile,
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingScreen(BuildContext context) {
    return PagePadding(
      constrainWidth: true,
      child: Center(
        child: FullPageLoading(
          title: "Caricamento profilo...",
        ),
      ),
    );
  }

  Widget _buildErrorScreen(BuildContext context, Object error) {
    return PagePadding(
      constrainWidth: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 24,
        children: [
          const Icon(
            LucideIcons.badge_alert,
            size: 48,
            color: AppColors.white,
          ),
          Text(
            "Errore nel caricamento del profilo",
            style: AppTypography.containerTitle,
            textAlign: TextAlign.center,
          ),
          Text(
            error.toString(),
            style: AppTypography.containerBody,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent(
      BuildContext context,
      WidgetRef ref,
      Profile userProfile,
      ) {
    final hideSensitiveInfo =
        ref.watch(hideSensitiveInfoProvider).value ?? false;

    final rawEmail =
        Supabase.instance.client.auth.currentUser?.email ?? 'Nessuna email';

    final displayedEmail =
    hideSensitiveInfo ? _obscureEmail(rawEmail) : rawEmail;

    final settingsBorderSide = BorderSide(
      color: AppColors.containerBorder,
      width: 1,
    );

    return PagePadding(
      constrainWidth: true,
      child: Column(
        spacing: 48,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.purple,
                    width: 3,
                  ),
                ),
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.backgroundAccent,
                  backgroundImage: NetworkImage(
                    userProfile.avatarUrl ??
                        'https://i.pinimg.com/736x/f9/b6/ee/f9b6ee085996dee0e22ddc52dda03ac2.jpg',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                userProfile.fullName ?? 'Utente',
                style: AppTypography.username,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: AppColors.inputBorder,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.mail,
                      size: 14,
                      color: AppColors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      displayedEmail,
                      style: AppTypography.userEmailSubtitle.copyWith(
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            spacing: 16,
            children: [
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => UserQrDialog(
                      userId: userProfile.id,
                    ),
                    isScrollControlled: true,
                  );
                },
                child: AppContainer(
                  width: double.infinity,
                  child: Row(
                    spacing: 16,
                    children: [
                      const Icon(
                        LucideIcons.fingerprint_pattern,
                        color: AppColors.white,
                      ),
                      Expanded(
                        child: Column(
                          spacing: 2,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "ID utente",
                              style: AppTypography.containerTitle,
                            ),
                            Text(
                              "Mostra QR Code",
                              style: AppTypography.containerBody,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        LucideIcons.chevron_right,
                        color: Colors.white54,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Column(
                spacing: 8,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Azioni",
                    style: AppTypography.containerBody,
                  ),
                  const SizedBox(height: 4),
                  Column(
                    spacing: 0,
                    children: [
                      SettingsTile(
                        icon: LucideIcons.pencil,
                        title: "Modifica profilo",
                        customBorderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(32),
                          topRight: Radius.circular(32),
                        ),
                        border: Border(
                          top: settingsBorderSide,
                          left: settingsBorderSide,
                          right: settingsBorderSide,
                          bottom: BorderSide.none,
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => EditProfilePage(
                                userUuid: userProfile.id,
                                initialName: userProfile.fullName!,
                                initialAvatarUrl: userProfile.avatarUrl,
                              ),
                            ),
                          );

                          ref.invalidate(profileProvider);
                        },
                      ),
                      SettingsTile(
                        icon: LucideIcons.settings_2,
                        title: "Preferenze applicazione",
                        customBorderRadius: BorderRadius.zero,
                        border: Border(
                          top: settingsBorderSide,
                          left: settingsBorderSide,
                          right: settingsBorderSide,
                          bottom: BorderSide.none,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                              const InterfaceSettingsPage(),
                            ),
                          );
                        },
                      ),
                      SettingsTile(
                        icon: LucideIcons.calendar,
                        title: "Periodi precedenti",
                        customBorderRadius: BorderRadius.zero,
                        border: Border(
                          top: settingsBorderSide,
                          left: settingsBorderSide,
                          right: settingsBorderSide,
                          bottom: BorderSide.none,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                              const PeriodsOverviewPage(),
                            ),
                          );
                        },
                      ),
                      SettingsTile(
                        icon: LucideIcons.lock,
                        title: "Sicurezza Account",
                        customBorderRadius: BorderRadius.zero,
                        border: Border(
                          top: settingsBorderSide,
                          left: settingsBorderSide,
                          right: settingsBorderSide,
                          bottom: BorderSide.none,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const SecurityPage(),
                            ),
                          );
                        },
                      ),
                      SettingsTile(
                        icon: LucideIcons.log_out,
                        title: "Logout",
                        customBorderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(32),
                          bottomRight: Radius.circular(32),
                        ),
                        border: Border(
                          top: settingsBorderSide,
                          left: settingsBorderSide,
                          right: settingsBorderSide,
                          bottom: settingsBorderSide,
                        ),
                        onTap: () async {
                          await Supabase.instance.client.auth.signOut();

                          if (!context.mounted) return;

                          RootApp.restartApp(context);

                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (context) => const InitialPage(),
                            ),
                                (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final version = snapshot.data!.version;
                final buildNumber = snapshot.data!.buildNumber;

                return Text(
                  "Versione $version ($buildNumber)",
                  style: AppTypography.containerBody.copyWith(
                    color: AppColors.white.withValues(alpha: 0.4),
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }
}