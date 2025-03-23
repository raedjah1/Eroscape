import 'package:flutter/material.dart';
import 'package:pov/widgets/bottomsheets/create_bottomsheet.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/widgets/visions/vision_request_chat_bottomsheet.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pov/screens/creator/upload_vision.dart';
import 'package:pov/screens/creator/story_tree_page.dart';

class VisionRequestListBottomSheet extends StatefulWidget {
  final int creatorId;
  final bool isCreator;

  const VisionRequestListBottomSheet({
    Key? key,
    required this.creatorId,
    this.isCreator = false,
  }) : super(key: key);

  @override
  _VisionRequestListBottomSheetState createState() => _VisionRequestListBottomSheetState();
}

class _VisionRequestListBottomSheetState extends State<VisionRequestListBottomSheet> {
  List<VisionRequest> _requests = [];
  bool _isLoading = false;
  bool _isCancelling = false;
  bool _isResponding = false;
  String? _error;
  int _currentPage = 1;
  final ScrollController _scrollController = ScrollController();
  String? _selectedStatus;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_isLoading &&
        _scrollController.position.pixels ==
            _scrollController.position.maxScrollExtent) {
      _fetchRequests(page: _currentPage + 1);
    }
  }

  Future<void> _fetchRequests({int page = 1}) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final requests = await visionProvider.getCreatorVisionRequests(
        widget.creatorId,
        status: _selectedStatus,
        page: page,
      );

      setState(() {
        if (page == 1) {
          _requests = requests;
        } else {
          _requests.addAll(requests);
        }
        _currentPage = page;
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _error = 'Failed to load requests: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _cleanupChatData(int requestId) async {
    try {
      // Delete the entire chat collection for this request
      final chatRef = _firestore
          .collection('vision_requests')
          .doc(requestId.toString())
          .collection('chat');
          
      final chatDocs = await chatRef.get();
      final batch = _firestore.batch();
      
      for (var doc in chatDocs.docs) {
        batch.delete(doc.reference);
      }
      
      await batch.commit();
      
      // Delete the request document itself
      await _firestore
          .collection('vision_requests')
          .doc(requestId.toString())
          .delete();
    } catch (e) {
      print('Error cleaning up chat data: $e');
    }
  }

  Future<void> _cancelRequest(VisionRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF343434),
        title: const Text(
          'Cancel Request',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'GilroyBold',
          ),
        ),
        content: Text(
          'Are you sure you want to cancel this request?\nThis action cannot be undone.',
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontFamily: 'GilroyMedium',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'No, Keep It',
              style: TextStyle(
                color: Colors.white70,
                fontFamily: 'GilroyMedium',
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              backgroundColor: Colors.red.withOpacity(0.1),
            ),
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(
                color: Colors.red,
                fontFamily: 'GilroyBold',
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isCancelling = true;
      });

      try {
        final visionProvider = Provider.of<VisionProvider>(context, listen: false);
        final result = await visionProvider.cancelVisionRequest(request.id);

        if (mounted) {
          if (result['success']) {
            // Clean up chat data after successful cancellation
            await _cleanupChatData(request.id);
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Request cancelled successfully'),
                backgroundColor: Colors.green,
              ),
            );
            // Refresh the requests list
            _fetchRequests(page: 1);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error cancelling request: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isCancelling = false;
          });
        }
      }
    }
  }

  Future<void> _openChat(VisionRequest request) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: VisionRequestChatBottomSheet(
          request: request,
        ),
      ),
    );
  }

  Future<void> _respondToRequest(VisionRequest request, String response) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF343434),
        title: Text(
          '${response == 'accept' ? 'Accept' : 'Reject'} Request',
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'GilroyBold',
          ),
        ),
        content: Text(
          'Are you sure you want to ${response} this request?',
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontFamily: 'GilroyMedium',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white70,
                fontFamily: 'GilroyMedium',
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              backgroundColor: response == 'accept' 
                  ? Colors.green.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1),
            ),
            child: Text(
              response == 'accept' ? 'Accept' : 'Reject',
              style: TextStyle(
                color: response == 'accept' ? Colors.green : Colors.red,
                fontFamily: 'GilroyBold',
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isResponding = true;
      });

      try {
        final visionProvider = Provider.of<VisionProvider>(context, listen: false);
        final result = await visionProvider.respondToVisionRequest(request.id, response);

        if (mounted) {
          if (result['success']) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Request ${response}ed successfully'),
                backgroundColor: Colors.green,
              ),
            );

            // Clear the requests list first
            setState(() {
              _requests = [];
              _currentPage = 1;
            });
            
            // Refresh the requests list
            _fetchRequests(page: 1);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error responding to request: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isResponding = false;
          });
        }
      }
    }
  }

  Future<void> _openCreateBottomSheet(VisionRequest request) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CreateBottomSheet(
        onCreateVision: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreatorUploadVisionScreen(
                visionRequest: request,
              ),
            ),
          );
        },
        onCreateEvent: () {
          Navigator.pop(context);
          // Add navigation to create event screen
        },
        onCreateInteractiveVision: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StoryTreePage(
                visionRequest: request,
              ),
            ),
          );
        },
        onCreateLive: () {
          Navigator.pop(context);
          // Add navigation to create live screen
        },
        showAllOptions: false,
      ),
    );
  }

  Widget _buildRequestCard(VisionRequest request) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF343434),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontFamily: 'GilroyBold',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: request.statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      request.statusDisplay,
                      style: TextStyle(
                        color: request.statusColor,
                        fontSize: 12,
                        fontFamily: 'GilroyMedium',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (request.status != 'rejected' && request.status != 'cancelled')
                  IconButton(
                    onPressed: () => _openChat(request),
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: primaryColorLight,
                    ),
                    tooltip: 'Chat',
                  ),
                if (widget.isCreator && request.status == 'accepted')
                  IconButton(
                    onPressed: () => _openCreateBottomSheet(request),
                    icon: const Icon(
                      Icons.upload,
                      color: Colors.green,
                    ),
                    tooltip: 'Upload Vision',
                  ),
                if (!widget.isCreator && request.status == 'pending')
                  _isCancelling
                      ? const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                              ),
                            ),
                          ),
                        )
                      : IconButton(
                          onPressed: () => _cancelRequest(request),
                          icon: const Icon(
                            Icons.cancel_outlined,
                            color: Colors.red,
                          ),
                          tooltip: 'Cancel Request',
                        ),
                if (widget.isCreator && request.status == 'pending')
                  _isResponding
                      ? const SizedBox(
                          width: 96,
                          height: 48,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            IconButton(
                              onPressed: () => _respondToRequest(request, 'reject'),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.red,
                              ),
                              tooltip: 'Reject',
                            ),
                            IconButton(
                              onPressed: () => _respondToRequest(request, 'accept'),
                              icon: const Icon(
                                Icons.check,
                                color: Colors.green,
                              ),
                              tooltip: 'Accept',
                            ),
                          ],
                        ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No Side Quests',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontFamily: 'GilroyBold',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isCreator 
              ? 'You haven\'t received any side quests yet'
              : 'You haven\'t made any side quests yet',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
              fontFamily: 'GilroyMedium',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Side Quests',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontFamily: 'GilroyBold',
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF343434),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'GilroyMedium',
              ),
              dropdownColor: const Color(0xFF343434),
              hint: const Text(
                'Filter by status',
                style: TextStyle(
                  color: Colors.white54,
                  fontFamily: 'GilroyMedium',
                ),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
                DropdownMenuItem(value: 'accepted', child: Text('Accepted')),
                DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                DropdownMenuItem(value: 'completed', child: Text('Completed')),
                DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value;
                });
                _fetchRequests(page: 1);
              },
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Colors.red,
                  fontFamily: 'GilroyMedium',
                ),
              ),
            ),
          Expanded(
            child: !_isLoading && _requests.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _requests.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _requests.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      return _buildRequestCard(_requests[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
