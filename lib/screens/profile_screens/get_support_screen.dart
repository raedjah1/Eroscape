import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';

class GetSupportScreen extends StatefulWidget {
  const GetSupportScreen({Key? key}) : super(key: key);

  @override
  _GetSupportScreenState createState() => _GetSupportScreenState();
}

class _GetSupportScreenState extends State<GetSupportScreen> {
  String? _selectedIssueType;
  final TextEditingController _additionalInfoController = TextEditingController();
  final List<String> _issueTypes = [
    'Issue with the App (bugs, crashes etc.)',
    'Issue with user (inappropriate content/behaviour)',
    'Billing issue (issue with payments/subscriptions)',
    'Other'
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onBackground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Contact Support',
          style: TextStyle(
            color: theme.colorScheme.onBackground,
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What type of issue are you experiencing?',
              style: TextStyle(
                color: theme.colorScheme.onBackground,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            _buildDropdown(theme),
            const SizedBox(height: 16),
            Text(
              'Provide additional information about the issue',
              style: TextStyle(
                color: theme.colorScheme.onBackground,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            _buildTextField(theme),
            const SizedBox(height: 24),
            _buildSendButton(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedIssueType,
        items: _issueTypes.map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: (String? newValue) {
          setState(() {
            _selectedIssueType = newValue;
          });
        },
        style: TextStyle(color: theme.colorScheme.onBackground),
        dropdownColor: const Color(0xFF343434),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: 'Select issue type',
          hintStyle: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
            color: theme.colorScheme.onBackground.withOpacity(0.45),
          ),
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
        style: TextStyle(color: theme.colorScheme.onBackground),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: 'Type here',
          hintStyle: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
            color: theme.colorScheme.onBackground.withOpacity(0.45),
          ),
        ),
        maxLines: 5,
      ),
    );
  }

  Widget _buildSendButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _sendSupportRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'Send',
          style: TextStyle(
            fontFamily: AppFonts.gilroyBold,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _sendSupportRequest() async {
    if (_selectedIssueType == null || _additionalInfoController.text.isEmpty) {
      _showErrorDialog('Please select an issue type and provide additional information.');
      return;
    }

    final result = await Provider.of<ProfileProvider>(context, listen: false).sendSupportRequest(
      _selectedIssueType!,
      _additionalInfoController.text,
    );

    if (result['success']) {
      _showSuccessDialog();
    } else {
      _showErrorDialog(result['message']);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Support Request Sent'),
          content: const Text('Thank you for contacting support. We will get back to you soon.'),
          actions: [
            TextButton(
              child: const Text('OK'),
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
          title: const Text('Error'),
          content: Text(message),
          actions: [
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
            ),
          ],
        );
      },
    );
  }
}
