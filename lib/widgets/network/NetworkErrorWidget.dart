import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/themes/constants.dart';

class NetworkErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  final String? message;
  final String? title;
  final IconData? icon;

  const NetworkErrorWidget({
    Key? key,
    required this.onRetry,
    this.message,
    this.title,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon ?? Icons.wifi_off_rounded,
              size: 64,
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
            const SizedBox(height: 24),
            Text(
              title ?? 'Connection Error',
              style: TextStyle(
                fontFamily: AppFonts.gilroyBold,
                fontSize: 24,
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message ?? 'Please check your internet connection and try again',
              style: TextStyle(
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColorLight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 2,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white,
                ),
                label: const Text(
                  'Try Again',
                  style: TextStyle(
                    fontFamily: AppFonts.gilroyBold,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Example usage in _handleAuthSuccess:
/*
Future<void> _handleAuthSuccess(dynamic response) async {
  try {
    final result = await InternetAddress.lookup('google.com');
    if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
      _showLoadingDialog();
      final String token = response['token'];
      final String? username = response['username'];
      final apiService = Provider.of<APIIntegrationService>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('auth_token', token);
      if (username != null) {
        await prefs.setString('username', username);
      }
      apiService.token = token;

      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      await profileProvider.loadInterests();

      if (!mounted) return;
      _hideLoadingDialog();

      // Rest of your navigation logic...
    }
  } catch (e) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => NetworkErrorWidget(
        onRetry: () {
          Navigator.pop(context);
          _handleAuthSuccess(response);
        },
        message: 'Unable to connect to our servers. Please check your connection.',
      ),
    );
  }
}
*/
