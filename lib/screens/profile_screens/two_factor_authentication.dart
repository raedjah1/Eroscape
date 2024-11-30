import 'package:flutter/material.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:pov/widgets/form/GeneralTextFormField.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/profile_screens/two_factor_verification.dart';

class TwoFactorAuthScreen extends StatefulWidget {
  const TwoFactorAuthScreen({super.key});

  @override
  _TwoFactorAuthScreenState createState() => _TwoFactorAuthScreenState();
}

class _TwoFactorAuthScreenState extends State<TwoFactorAuthScreen> {
  final TextEditingController _phoneNumberController = TextEditingController();
  String _selectedCountryCode = '+1';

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
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '2-Factor Auth',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Phone Number',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontFamily: 'GilroyMedium',
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  CountryCodePicker(
                    onChanged: (CountryCode countryCode) {
                      setState(() {
                        _selectedCountryCode = countryCode.dialCode!;
                      });
                    },
                    initialSelection: 'US',
                    showCountryOnly: false,
                    showOnlyCountryWhenClosed: false,
                    alignLeft: false,
                    showDropDownButton: true,
                    padding: EdgeInsets.zero,
                    textStyle: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'GilroyMedium',
                    ),
                  ),
                  Expanded(
                    child: GeneralTextFormField(
                      TextController: _phoneNumberController,
                      hintText: 'Your phone number',
                      keyboardType: TextInputType.phone,
                      radius: 8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  String fullPhoneNumber =
                      '$_selectedCountryCode${_phoneNumberController.text}';
                  final result = await profileProvider
                      .initiateTwoFactorAuth(fullPhoneNumber);
                  if (result['success']) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => TwoFactorVerificationScreen(
                            phoneNumber: fullPhoneNumber),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result['message'])),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9ADE7B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Send Verification Text',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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
