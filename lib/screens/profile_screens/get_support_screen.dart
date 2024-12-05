import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';

class GetSupportScreen extends StatefulWidget {
  const GetSupportScreen({super.key});

  @override
  _GetSupportScreenState createState() => _GetSupportScreenState();
}

class _GetSupportScreenState extends State<GetSupportScreen> {
  String? _selectedIssueType;
  final TextEditingController _additionalInfoController =
      TextEditingController();
  final List<String> _issueTypes = [
    'Issue with the App (bugs, crashes etc.)',
    'Issue with user (inappropriate content/behaviour)',
    'Billing issue (issue with payments/subscriptions)',
    'Other'
  ];

  @override
  void dispose() {
    _additionalInfoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Contact Support',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: size.width * 0.04,
            vertical: size.height * 0.02,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What type of issue are you experiencing?',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: size.height * 0.01),
              _buildDropdown(theme),
              SizedBox(height: size.height * 0.02),
              Text(
                'Provide additional information about the issue',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: size.height * 0.01),
              _buildTextField(theme),
              SizedBox(height: size.height * 0.03),
              _buildSendButton(theme, size),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.transparent),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          canvasColor: const Color(0xFF343434),
        ),
        child: DropdownButtonFormField<String>(
          value: _selectedIssueType,
          items: _issueTypes.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                value,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                ),
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedIssueType = newValue;
            });
          },
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
          ),
          dropdownColor: const Color(0xFF343434),
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            border: InputBorder.none,
            hintText: 'Select issue type',
            hintStyle: TextStyle(
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
              color: theme.colorScheme.onSurface.withOpacity(0.45),
            ),
          ),
          isExpanded: true,
        ),
      ),
    );
  }

  Widget _buildTextField(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: _additionalInfoController,
        style: TextStyle(
          color: theme.colorScheme.onSurface,
          fontFamily: AppFonts.gilroyMedium,
        ),
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: 'Type here',
          hintStyle: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
            color: theme.colorScheme.onSurface.withOpacity(0.45),
          ),
        ),
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
      ),
    );
  }

  Widget _buildSendButton(ThemeData theme, Size size) {
    return SizedBox(
      width: double.infinity,
      height: size.height * 0.06,
      child: ElevatedButton(
        onPressed: _sendSupportRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 0,
        ),
        child: Text(
          'Send',
          style: TextStyle(
            fontFamily: AppFonts.gilroyBold,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }

  void _sendSupportRequest() async {
    if (_selectedIssueType == null || _additionalInfoController.text.isEmpty) {
      _showErrorDialog(
          'Please select an issue type and provide additional information.');
      return;
    }

    try {
      final result = await Provider.of<ProfileProvider>(context, listen: false)
          .sendSupportRequest(
        _selectedIssueType!,
        _additionalInfoController.text,
      );

      if (result['success']) {
        _showSuccessDialog();
      } else {
        _showErrorDialog(result['message']);
      }
    } catch (e) {
      _showErrorDialog('An error occurred. Please try again later.');
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).dialogBackgroundColor,
          title: Text(
            'Support Request Sent',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          content: Text(
            'Thank you for contacting support. We will get back to you soon.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'OK',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
                Navigator.of(context).pop(); // Go back to the previous screen
              },
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).dialogBackgroundColor,
          title: Text(
            'Error',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'OK',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}
