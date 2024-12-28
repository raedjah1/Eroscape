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
    final size = MediaQuery.of(context).size;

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
            fontSize: size.width * 0.05,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(size.width * 0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Phone Number',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontFamily: 'GilroyMedium',
                fontSize: size.width * 0.04,
              ),
            ),
            SizedBox(height: size.height * 0.01),
            Container(
              height: size.height * 0.07,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(size.width * 0.02),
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
                      fontSize: size.width * 0.04,
                    ),
                  ),
                  Expanded(
                    child: GeneralTextFormField(
                      TextController: _phoneNumberController,
                      hintText: 'Your phone number',
                      keyboardType: TextInputType.phone,
                      radius: size.width * 0.02,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: size.height * 0.03),
            SizedBox(
              width: double.infinity,
              height: size.height * 0.06,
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
                  backgroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(size.width * 0.02),
                  ),
                ),
                child: Text(
                  'Send Verification Text',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: size.width * 0.04,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimary,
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
