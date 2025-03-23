import 'package:flutter/material.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_error_text.dart';

/// Example widget that demonstrates how to use the LocalizedErrorText widget
/// with variables for dynamic error messages.
class ExampleErrorWidget extends StatelessWidget {
  final String errorMessage;
  final String? reason;
  final DateTime? banEndDate;

  const ExampleErrorWidget({
    super.key,
    required this.errorMessage,
    this.reason,
    this.banEndDate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Example 1: Simple error message
            LocalizedErrorText(
              textKey: AppStrings.errorWithMessage,
              variables: {'error': errorMessage},
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Example 2: Error with reason (if provided)
            if (reason != null)
              LocalizedErrorText(
                textKey: AppStrings.reasonWithValue,
                variables: {'reason': reason!},
                style: const TextStyle(
                  fontSize: 14,
                ),
              ),
            
            const SizedBox(height: 8),
            
            // Example 3: Ban end date (if provided)
            if (banEndDate != null)
              LocalizedErrorText(
                textKey: AppStrings.bannedUntilWithDate,
                variables: {
                  'date': '${banEndDate!.day}/${banEndDate!.month}/${banEndDate!.year}',
                },
                style: const TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Example of how to use the ExampleErrorWidget:
/// 
/// ```dart
/// ExampleErrorWidget(
///   errorMessage: 'Network connection failed',
///   reason: 'Server is currently unavailable',
///   banEndDate: DateTime.now().add(const Duration(days: 3)),
/// )
/// ```
///
/// This will display:
/// - "Error: Network connection failed" in red bold text
/// - "Reason: Server is currently unavailable" in normal text
/// - "Banned until: DD/MM/YYYY" in italic text 