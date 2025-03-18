import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/user.dart';
import 'package:pov/screens/profile_screens/change_password_screen.dart';
import 'package:pov/screens/profile_screens/privacy_policy_screen.dart';
import 'package:pov/screens/profile_screens/two_factor_authentication.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class SecurityPrivacyScreen extends StatelessWidget {
  const SecurityPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileProvider = Provider.of<ProfileProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: LocalizedText(
          AppStrings.securityAndPrivacy,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOptionTile(context, 'Change Password', () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => ChangePasswordScreen()));
              }),
              // _buildOptionTile(context, '2-Factor Authentication', () {
              //   Navigator.push(
              //       context,
              //       MaterialPageRoute(
              //           builder: (context) => const TwoFactorAuthScreen()));
              // }),
              _buildOptionTile(context, AppStrings.privacyPolicy, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PrivacyPolicyScreen()));
              }),
              const SizedBox(height: 24),
              Text(
                'Blocked Users',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyBold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              _buildBlockedUsersList(context, profileProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile(
      BuildContext context, String title, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: theme.colorScheme.onSurface,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildBlockedUsersList(
      BuildContext context, ProfileProvider profileProvider) {
    final theme = Theme.of(context);
    final blockedUsers = profileProvider.blockedUsers;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: blockedUsers.length,
      itemBuilder: (context, index) {
        final user = blockedUsers[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: CachedNetworkImageProvider(user.profilePicUrl),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Center(
                  child: Text(
                    user.username,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await profileProvider.unblockUser(user.pk);
                    if (result) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('User unblocked successfully')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Failed to unblock user')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: Text(
                    'Unblock',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
