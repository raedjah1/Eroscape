import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/constants.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';

class VisionRequestBottomSheet extends StatefulWidget {
  final int creatorId;
  final String creatorUsername;

  const VisionRequestBottomSheet({
    Key? key,
    required this.creatorId,
    required this.creatorUsername,
  }) : super(key: key);

  @override
  _VisionRequestBottomSheetState createState() => _VisionRequestBottomSheetState();
}

class _VisionRequestBottomSheetState extends State<VisionRequestBottomSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();
  DateTime? _deadline;
  bool _isLoading = false;
  String? _titleError;
  String? _descriptionError;
  String? _budgetError;
  String? _submitError;

  String? _validateTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'Title is required';
    }
    if (value.length < 3) {
      return 'Title must be at least 3 characters';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    if (value == null || value.isEmpty) {
      return 'Description is required';
    }
    if (value.length < 10) {
      return 'Description must be at least 10 characters';
    }
    return null;
  }

  String? _validateBudget(String? value) {
    if (value == null || value.isEmpty) {
      return 'Budget is required';
    }
    if (double.tryParse(value) == null) {
      return 'Please enter a valid amount';
    }
    return null;
  }

  Future<void> _selectDeadline(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (time != null) {
        setState(() {
          _deadline = DateTime(
            picked.year,
            picked.month,
            picked.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _submitRequest() async {
    print('Submit request called'); // Debug print
    final title = _titleController.text;
    final description = _descriptionController.text;
    final budget = _budgetController.text;

    // Reset previous errors
    setState(() {
      _titleError = null;
      _descriptionError = null;
      _budgetError = null;
      _submitError = null;
    });

    // Validate inputs
    bool hasError = false;
    
    final titleError = _validateTitle(title);
    if (titleError != null) {
      setState(() => _titleError = titleError);
      hasError = true;
    }

    final descriptionError = _validateDescription(description);
    if (descriptionError != null) {
      setState(() => _descriptionError = descriptionError);
      hasError = true;
    }

    final budgetError = _validateBudget(budget);
    if (budgetError != null) {
      setState(() => _budgetError = budgetError);
      hasError = true;
    }

    if (hasError) return;

    setState(() => _isLoading = true);

    try {
      print('Creating vision request'); // Debug print
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final result = await visionProvider.createVisionRequest(
        creatorId: widget.creatorId,
        title: title,
        description: description,
        budget: budget.isNotEmpty ? double.parse(budget) : null,
        deadline: _deadline,
      );

      if (!mounted) return;

      if (result['success']) {
        // Show success dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surface,
              title: Text(
                'Request Sent',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'GilroyBold',
                ),
              ),
              content: Text(
                'Your vision request has been sent to ${widget.creatorUsername}. You will be notified when they respond.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'GilroyMedium',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.of(context).pop(); // Close bottom sheet
                  },
                  child: const Text(
                    'OK',
                    style: TextStyle(
                      color: primaryColorLight,
                      fontFamily: 'GilroyBold',
                    ),
                  ),
                ),
              ],
            );
          },
        );
      } else {
        setState(() => _submitError = result['message'] ?? 'Failed to send request');
      }
    } catch (error) {
      setState(() => _submitError = 'Error: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Request Private Vision',
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontFamily: 'GilroyBold',
                      fontSize: 20,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colorScheme.onSurface),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Title',
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 16,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF343434),
                  borderRadius: BorderRadius.circular(8),
                  border: _titleError != null
                      ? Border.all(color: Colors.red, width: 1)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        border: InputBorder.none,
                        hintText: 'Enter vision title',
                        hintStyle: TextStyle(
                          fontFamily: 'GilroyMedium',
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.45),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (_titleError != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 8,
                        ),
                        child: Text(
                          _titleError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontFamily: 'GilroyMedium',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Description',
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 16,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF343434),
                  borderRadius: BorderRadius.circular(8),
                  border: _descriptionError != null
                      ? Border.all(color: Colors.red, width: 1)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        border: InputBorder.none,
                        hintText: 'Describe what you want in the vision',
                        hintStyle: TextStyle(
                          fontFamily: 'GilroyMedium',
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.45),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (_descriptionError != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 8,
                        ),
                        child: Text(
                          _descriptionError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontFamily: 'GilroyMedium',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Budget',
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 16,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF343434),
                  borderRadius: BorderRadius.circular(8),
                  border: _budgetError != null
                      ? Border.all(color: Colors.red, width: 1)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _budgetController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        border: InputBorder.none,
                        hintText: 'Enter your budget',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
                          child: SvgPicture.asset(
                            'assets/icons/pov_coin.svg',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        hintStyle: TextStyle(
                          fontFamily: 'GilroyMedium',
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.45),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (_budgetError != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 8,
                        ),
                        child: Text(
                          _budgetError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontFamily: 'GilroyMedium',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Funds are only transferred when the creator accepts the request.',
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              // Text(
              //   'Deadline (Optional)',
              //   style: TextStyle(
              //     fontFamily: 'GilroyMedium',
              //     fontSize: 16,
              //     color: colorScheme.onSurface,
              //   ),
              // ),
              // const SizedBox(height: 8),
              // InkWell(
              //   onTap: () => _selectDeadline(context),
              //   child: Container(
              //     decoration: BoxDecoration(
              //       color: const Color(0xFF343434),
              //       borderRadius: BorderRadius.circular(8),
              //     ),
              //     padding: const EdgeInsets.symmetric(
              //       horizontal: 16,
              //       vertical: 20,
              //     ),
              //     child: Row(
              //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //       children: [
              //         Text(
              //           _deadline != null
              //               ? DateFormat('MMM dd, yyyy HH:mm').format(_deadline!)
              //               : 'Select deadline',
              //           style: TextStyle(
              //             fontFamily: 'GilroyMedium',
              //             fontSize: 16,
              //             color: _deadline != null
              //                 ? Colors.white
              //                 : Colors.white.withOpacity(0.45),
              //           ),
              //         ),
              //         Icon(
              //           Icons.calendar_today,
              //           color: Colors.white.withOpacity(0.45),
              //         ),
              //       ],
              //     ),
              //   ),
              // ),
              const SizedBox(height: 32),
              if (_submitError != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red, width: 1),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontFamily: 'GilroyMedium',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 62,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColorLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : const Text(
                          'Send Request',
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
      ),
    );
  }
}
