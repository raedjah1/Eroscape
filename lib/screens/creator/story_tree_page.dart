import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:graphview/graphview.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pov/models/story_node.dart';
import 'package:pov/models/story_option.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/draft_vision.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/utils/google_drive_picker.dart';
import 'package:pov/widgets/dialogs/create_interactive_poll_dialog.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pov/screens/creator/vision_upload_form.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/screens/creator/video_editor_screen.dart';

class StoryTreePage extends StatefulWidget {
  final VisionRequest? visionRequest;
  final List<StoryNode>? existingStoryNodes;
  final DraftVision? draftVision;

  const StoryTreePage({
    super.key,
    this.visionRequest,
    this.existingStoryNodes,
    this.draftVision,
  });

  @override
  _StoryTreePageState createState() => _StoryTreePageState();
}

class _StoryTreePageState extends State<StoryTreePage> {
  final Graph graph = Graph()..isTree = true;
  BuchheimWalkerConfiguration builder = BuchheimWalkerConfiguration();
  final ImagePicker _picker = ImagePicker();
  
  // NEW: Use a dedicated counter for generating unique node IDs.
  int _nodeCounter = 1;
  
  Map<int, String> videoThumbnails = {};
  Map<int, String> videoPaths = {};
  Map<int, bool> isVideoNode = {};
  Map<int, String> pollQuestions = {};
  Map<int, List<String>> pollOptions = {};
  String _selectedAspectRatio = '16:9';
  String _selectedStereoMapping = 'Mono';

  @override
  void initState() {
    super.initState();
    final root = Node.Id(0);
    graph.addNode(root);
    
    builder
      ..siblingSeparation = (100)
      ..levelSeparation = (150)
      ..subtreeSeparation = (150)
      ..orientation = BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM;

    // Load existing story nodes if available
    if (widget.existingStoryNodes != null) {
      _loadExistingStoryNodes(widget.existingStoryNodes!);
    } else if (widget.draftVision?.storyNodes != null) {
      _loadExistingStoryNodes(widget.draftVision!.storyNodes!);
    } else {
      // Only set root as non-video if there are no existing nodes
      isVideoNode[0] = false;
    }
  }

  void _loadExistingStoryNodes(List<StoryNode> nodes) async {
    // Set _nodeCounter to (max existing story node id + 1)
    if (nodes.isNotEmpty) {
      int maxId = 0;
      for (var storyNode in nodes) {
        int nodeId = int.tryParse(storyNode.id) ?? 0;
        if (nodeId > maxId) maxId = nodeId;
      }
      _nodeCounter = maxId + 1;
    }
    
    // Clear existing graph
    final nodesToRemove = graph.nodes.where((node) => node.key!.value != 0).toList();
    for (var node in nodesToRemove) {
      graph.removeNode(node);
    }
    
    // Clear all maps
    isVideoNode.clear();
    videoThumbnails.clear();
    videoPaths.clear();
    pollQuestions.clear();
    pollOptions.clear();

    // Debug log
    print('Loading ${nodes.length} story nodes');
    
    // Create a map to store nodes by their IDs
    Map<String, Node> graphNodes = {
      '0': graph.nodes.first,
    };

    // First pass: Create all nodes and set their properties
    for (var storyNode in nodes) {
      final nodeId = int.parse(storyNode.id);
      print('Processing node $nodeId with ${storyNode.options.length} options');
      print('Video URL: ${storyNode.videoUrl}');
      
      // Special handling for root node (id: 0)
      if (nodeId == 0 && storyNode.videoUrl != null && storyNode.videoUrl!.isNotEmpty) {
        isVideoNode[0] = true;
        videoPaths[0] = storyNode.videoUrl!;
        pollQuestions[0] = storyNode.question;
        
        // Generate thumbnail for root node if it's a local video
        if (storyNode.isLocalVideo == true) {
          try {
            final thumbnailPath = await VideoThumbnail.thumbnailFile(
              video: storyNode.videoUrl!,
              thumbnailPath: (await getTemporaryDirectory()).path,
              imageFormat: ImageFormat.PNG,
              quality: 75,
            );
            if (thumbnailPath != null && mounted) {
              setState(() {
                videoThumbnails[0] = thumbnailPath;
                print('Generated thumbnail for root node');
              });
            }
          } catch (e) {
            print('Error generating thumbnail for root node: $e');
          }
        }
        
        // Add poll options for root node if they exist
        if (storyNode.options.length > 1) {
          pollOptions[0] = storyNode.options.map((opt) => opt.text).toList();
          print('Added ${storyNode.options.length} poll options for root node');
        }
        
        continue; // Skip the rest of the loop for root node
      }
      
      // Create the node if it doesn't exist
      if (!graphNodes.containsKey(storyNode.id)) {
        final node = Node.Id(nodeId);
        graph.addNode(node);
        graphNodes[storyNode.id] = node;

        // Set node properties
        isVideoNode[nodeId] = true;
        pollQuestions[nodeId] = storyNode.question;
        
        // Set the main video path from the node itself
        if (storyNode.videoUrl != null && storyNode.videoUrl!.isNotEmpty) {
          videoPaths[nodeId] = storyNode.videoUrl!;
          print('Set video path for node $nodeId: ${storyNode.videoUrl}');
          
          // Generate thumbnail if it's a local video
          if (storyNode.isLocalVideo == true) {
            try {
              final thumbnailPath = await VideoThumbnail.thumbnailFile(
                video: storyNode.videoUrl!,
                thumbnailPath: (await getTemporaryDirectory()).path,
                imageFormat: ImageFormat.PNG,
                quality: 75,
              );
              if (thumbnailPath != null && mounted) {
                setState(() {
                  videoThumbnails[nodeId] = thumbnailPath;
                  print('Generated thumbnail for node $nodeId');
                });
                }
            } catch (e) {
              print('Error generating thumbnail for node $nodeId: $e');
            }
          }
        }

        // Add poll options if there are multiple options
        if (storyNode.options.length > 1) {
          pollOptions[nodeId] = storyNode.options.map((opt) => opt.text).toList();
          print('Added ${storyNode.options.length} poll options for node $nodeId');
        }
      }
    }

    // Second pass: Create edges based on nextNodeId
    for (var storyNode in nodes) {
      final currentNode = graphNodes[storyNode.id]!;
      
      print('Creating edges for node ${storyNode.id}');
      for (var option in storyNode.options) {
        print('Processing option: ${option.text} -> ${option.nextNodeId}');
        if (option.nextNodeId != null && option.nextNodeId!.isNotEmpty) {
          final nextNode = graphNodes[option.nextNodeId];
          if (nextNode != null) {
            // Check if edge already exists to prevent duplicates
            if (!graph.edges.any((edge) => 
              edge.source == currentNode && edge.destination == nextNode)) {
              graph.addEdge(currentNode, nextNode);
              print('Added edge: ${storyNode.id} -> ${option.nextNodeId}');
            }
          }
        }
      }
    }

    // Add plus nodes where needed
    final existingNodes = graph.nodes.toList();
    for (var node in existingNodes) {
      if (!graph.edges.any((edge) => edge.source == node) &&
          isVideoNode[node.key!.value] == true) {
        final newPlusNodeId = _nodeCounter++;
        final newPlusNode = Node.Id(newPlusNodeId);
        graph.addEdge(node, newPlusNode);
        isVideoNode[newPlusNodeId] = false;
        print('Added plus node $newPlusNodeId to node ${node.key!.value}');
      }
    }

    // Set initial node as video node if it has no properties yet
    if (!isVideoNode.containsKey(0)) {
      isVideoNode[0] = true;
      if (!graph.edges.any((edge) => edge.source == graph.nodes.first)) {
        final newPlusNodeId = _nodeCounter++;
        final newPlusNode = Node.Id(newPlusNodeId);
        graph.addEdge(graph.nodes.first, newPlusNode);
        isVideoNode[newPlusNodeId] = false;
        print('Added initial plus node $newPlusNodeId');
      }
    }

    // Final debug log of the graph state
    print('\nFinal graph state:');
    print('Nodes: ${graph.nodes.length}');
    print('Edges: ${graph.edges.length}');
    print('Video nodes: ${isVideoNode.entries.where((e) => e.value).length}');
    print('Video paths: ${videoPaths.length}');
    print('Poll questions: ${pollQuestions.length}');
    print('Poll options: ${pollOptions.length}\n');

    if (mounted) {
      setState(() {});
    }
  }

  List<StoryNode> _convertGraphToStoryNodes() {
    List<StoryNode> storyNodes = [];
    Set<String> processedNodeIds = {};

    void traverseGraph(Node node, List<StoryNode> nodes) {
      // Skip if we've already processed this node
      if (processedNodeIds.contains(node.key!.value.toString())) {
        return;
      }

      if (isVideoNode[node.key!.value] == true) {
        processedNodeIds.add(node.key!.value.toString());
        
        List<StoryOption> options = [];
        // Only consider child nodes that are actual video nodes (filtering out plus nodes)
        List<Node> childNodes = graph.edges
            .where((edge) =>
                edge.source == node &&
                (isVideoNode[edge.destination.key!.value] ?? false))
            .map((e) => e.destination)
            .toList();

        String question = pollQuestions[node.key!.value] ?? "What happens next?";
        // Use the video path directly, without adding a 'file://' prefix
        String mainVideoPath = videoPaths[node.key!.value] ?? '';

        // Add the branching options if they exist
        if (pollOptions.containsKey(node.key!.value)) {
          List<String> pollOptionTexts = pollOptions[node.key!.value]!;
          for (int i = 0; i < pollOptionTexts.length; i++) {
            String optionText = pollOptionTexts[i];
            if (i < childNodes.length) {
              int childNodeKey = childNodes[i].key!.value;
              String nextNodeId = isVideoNode[childNodeKey] == true
                  ? childNodeKey.toString()
                  : '';

              options.add(StoryOption(
                text: optionText,
                nextNodeId: nextNodeId,
                pk: i + 1, // Set pk to option index
              ));
            }
          }
        } else if (mainVideoPath.isNotEmpty) {
          // If no branching options, add a single "Continue" option.
          String nextNodeId = '';

          if (childNodes.isNotEmpty) {
            int childNodeKey = childNodes.first.key!.value;
            if (isVideoNode[childNodeKey] == true) {
              nextNodeId = childNodeKey.toString();
            }
          }

          options.add(StoryOption(
            text: "Continue",
            nextNodeId: nextNodeId,
            pk: 1, // Single option gets pk 0
          ));
        }

        // Debug logging
        print('Node ${node.key!.value}:');
        print('- Video path: $mainVideoPath');
        print('- Has poll: ${pollOptions.containsKey(node.key!.value)}');
        print('- Child nodes: ${childNodes.map((n) => n.key!.value).join(', ')}');
        print('- Options: ${options.length}');
        for (var opt in options) {
          print('  * ${opt.text} -> ${opt.nextNodeId} (pk: ${opt.pk})');
        }

        nodes.add(StoryNode(
          id: node.key!.value.toString(),
          options: options,
          isLocalVideo: true,
          question: question,
          videoUrl: mainVideoPath,
        ));

        // Process child nodes
        for (var childNode in childNodes) {
          if (isVideoNode[childNode.key!.value] == true) {
            traverseGraph(childNode, nodes);
          }
        }
      }
    }

    traverseGraph(graph.nodes.first, storyNodes);
    
    // Final debug log
    print('\nFinal Story Nodes:');
    for (var node in storyNodes) {
      print('Node ${node.id}:');
      print('- Question: ${node.question}');
      print('- Video URL: ${node.videoUrl}');
      print('- Options: ${node.options.length}');
      for (var opt in node.options) {
        print('  * ${opt.text} -> ${opt.nextNodeId} (pk: ${opt.pk})');
      }
    }
    
    return storyNodes;
  }

  Widget _buildAspectRatioSelector() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aspect Ratio',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: ['16:9', 'VR180', 'VR360']
              .map((ratio) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedAspectRatio = ratio),
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: _selectedAspectRatio == ratio
                                ? theme.colorScheme.primary
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _selectedAspectRatio == ratio
                                  ? Colors.transparent
                                  : theme.colorScheme.onSurface.withOpacity(0.1),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              ratio == '16:9' ? 'Flat' : ratio,
                              style: TextStyle(
                                color: _selectedAspectRatio == ratio
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurface,
                                fontFamily: AppFonts.gilroyMedium,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildStereoMappingSelector() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stereo Mapping',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: ['Mono', 'Side By Side', 'Top Bottom']
              .map((mapping) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedStereoMapping = mapping),
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: _selectedStereoMapping == mapping
                                ? theme.colorScheme.primary
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _selectedStereoMapping == mapping
                                  ? Colors.transparent
                                  : theme.colorScheme.onSurface.withOpacity(0.1),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              mapping,
                              style: TextStyle(
                                color: _selectedStereoMapping == mapping
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurface,
                                fontFamily: AppFonts.gilroyMedium,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  void _playInteractiveStory() {
    List<StoryNode> storyNodes = _convertGraphToStoryNodes();
    if (storyNodes.isNotEmpty) {
      storyNodes = storyNodes.where((node) => node.videoUrl != null && node.videoUrl!.isNotEmpty).toList();
      showDialog(
        context: context,
        builder: (BuildContext context) {
          final theme = Theme.of(context);
          String tempAspectRatio = _selectedAspectRatio;
          String tempStereoMapping = _selectedStereoMapping;

          return StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                backgroundColor: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                titlePadding: const EdgeInsets.only(top: 16, left: 16, right: 8),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Playback Options',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                        fontSize: 20,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aspect Ratio',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontFamily: AppFonts.gilroyMedium,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: ['16:9', 'VR180', 'VR360']
                              .map((ratio) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: GestureDetector(
                                        onTap: () => setState(() => tempAspectRatio = ratio),
                                        child: Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: tempAspectRatio == ratio
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.surface,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: tempAspectRatio == ratio
                                                  ? Colors.transparent
                                                  : theme.colorScheme.onSurface.withOpacity(0.1),
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              ratio == '16:9' ? 'Flat' : ratio,
                                              style: TextStyle(
                                                color: tempAspectRatio == ratio
                                                    ? theme.colorScheme.onPrimary
                                                    : theme.colorScheme.onSurface,
                                                fontFamily: AppFonts.gilroyMedium,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stereo Mapping',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontFamily: AppFonts.gilroyMedium,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: ['Mono', 'Side By Side', 'Top Bottom']
                              .map((mapping) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: GestureDetector(
                                        onTap: () => setState(() => tempStereoMapping = mapping),
                                        child: Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: tempStereoMapping == mapping
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.surface,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: tempStereoMapping == mapping
                                                  ? Colors.transparent
                                                  : theme.colorScheme.onSurface.withOpacity(0.1),
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              mapping,
                                              style: TextStyle(
                                                color: tempStereoMapping == mapping
                                                    ? theme.colorScheme.onPrimary
                                                    : theme.colorScheme.onSurface,
                                                fontFamily: AppFonts.gilroyMedium,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ],
                ),
                actions: <Widget>[
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Play',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      
                      // Create a dummy vision with the story nodes
                      final dummyVision = Vision(
                        pk: 1,
                        title: 'Interactive Story Preview',
                        thumbnail: 'assets/images/placeholder.png',
                        url: storyNodes.first.videoUrl ?? '',
                        description: 'Interactive Story Preview',
                        views: 0,
                        createdAt: DateTime.now(),
                        aspectRatio: tempAspectRatio,
                        stereoMapping: tempStereoMapping,
                        likes: 0,
                        live: false,
                        isInteractive: true,
                        status: '',
                        isLocked: false,
                        isLiked: false,
                        storyNodes: storyNodes,
                      );

                      print('Dummy Vision: ${dummyVision.aspectRatio}');
                      print('Dummy Vision: ${dummyVision.stereoMapping}');

                      // Create a list with the dummy vision
                      final visionsList = [dummyVision];

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => WatchVisionScreen(
                            visions: visionsList,
                            enableRecommendations: false,
                            isTesting: true,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Please add at least one video to your story.',
            style: TextStyle(
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Text(
          widget.existingStoryNodes != null || widget.draftVision?.storyNodes != null
              ? 'Edit Interactive Vision'
              : 'Interactive Vision',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.play_arrow,
              color: theme.colorScheme.primary,
            ),
            onPressed: _playInteractiveStory,
          ),
          if (widget.existingStoryNodes != null || widget.draftVision?.storyNodes != null)
            IconButton(
              icon: Icon(
                Icons.edit,
                color: theme.colorScheme.primary,
              ),
              onPressed: () {
                // The page is already in edit mode, so we just show a helpful message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'You can edit the story by tapping on any node.',
                      style: TextStyle(
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                    backgroundColor: theme.colorScheme.primary,
                  ),
                );
              },
            ),
        ],
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: () {
            if(widget.existingStoryNodes == null && widget.draftVision?.storyNodes == null) {
            showDialog(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  backgroundColor: theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  title: Text(
                    'Confirm Exit',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  content: Text(
                    'Are you sure you want to exit? Your progress will not be saved.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                    ),
                  ),
                  actionsAlignment: MainAxisAlignment.center,
                  actions: <Widget>[
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Exit',
                        style: TextStyle(
                          color: theme.colorScheme.onError,
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                );
              },
              );
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      backgroundColor: theme.colorScheme.surface,
      body: InteractiveViewer(
        constrained: false,
        interactionEndFrictionCoefficient: 0.06,
        boundaryMargin: const EdgeInsets.all(100),
        minScale: 0.01,
        maxScale: 5.6,
        child: GraphView(
          graph: graph,
          algorithm:
              BuchheimWalkerAlgorithm(builder, TreeEdgeRenderer(builder)),
          paint: Paint()
            ..color = theme.colorScheme.primary
            ..strokeWidth = 1
            ..style = PaintingStyle.stroke,
          builder: (Node node) {
            return nodeWidget(node);
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (graph.nodeCount() < 3) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Please add at least 3 nodes and a branch to your story.',
                  style: TextStyle(
                    fontFamily: AppFonts.gilroyMedium,
                  ),
                ),
                backgroundColor: theme.colorScheme.error,
              ),
            );
          } else {
            List<StoryNode> storyNodes = _convertGraphToStoryNodes();

            if (storyNodes.isEmpty ||
                !storyNodes.any((node) => node.options.isNotEmpty)) {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    backgroundColor: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(
                      'No Story Options',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                      ),
                    ),
                    content: Text(
                      'Your story tree has no branching story options. Interactive visions require at least one video node with a branch.',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                    actions: <Widget>[
                      TextButton(
                        child: Text(
                          'OK',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  );
                },
              );
            } else {
              if (widget.existingStoryNodes != null || widget.draftVision?.storyNodes != null) {
                // If editing an existing story, return to previous screen with updated nodes
                Navigator.pop(context, storyNodes);
              } else {
                // If creating a new story, proceed to upload form
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          VisionUploadForm(storyNodes: storyNodes, visionRequest: widget.visionRequest)),
                );
              }
            }
          }
        },
        backgroundColor: theme.colorScheme.primary,
        shape: const CircleBorder(),
        child: Icon(
          widget.existingStoryNodes != null || widget.draftVision?.storyNodes != null
              ? Icons.save
              : Icons.upload,
          color: theme.colorScheme.onPrimary,
          size: 28,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget nodeWidget(Node node) {
    final theme = Theme.of(context);
    bool isVideo = isVideoNode[node.key!.value] ?? false;
    String optionText = _getNodeOption(node);
    bool hasChildren = graph.edges.any((edge) => edge.source == node);
    
    // Check if this is a video node without branches (no children or just one "plus node" child)
    List<Node> childNodes = graph.edges
        .where((edge) => edge.source == node)
        .map((e) => e.destination)
        .toList();
        
    bool shouldShowBranchButton = isVideo && 
        (childNodes.isEmpty || 
        (childNodes.length == 1 && !(isVideoNode[childNodes[0].key!.value] ?? false)));

    return GestureDetector(
      onLongPress: () {
        if (node.key!.value != 0) {
          _confirmDeleteNode(node);
        }
      },
      child: Bounceable(
        scaleFactor: 0.7,
        onTap: () => _handleNodeTap(node),
        child: Container(
          width: 132,
          height: 96,
          decoration: BoxDecoration(
            color: isVideo ? Colors.transparent : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.onSurface.withOpacity(0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              if (isVideo)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: videoThumbnails[node.key!.value] != null
                      ? Image.file(
                          File(videoThumbnails[node.key!.value]!),
                          fit: BoxFit.cover,
                          width: 132,
                          height: 96,
                        )
                      : Container(
                          width: 132,
                          height: 96,
                          color: theme.colorScheme.surface,
                          child: Center(
                            child: Icon(
                              Icons.video_library,
                              color: theme.colorScheme.onSurface,
                              size: 32,
                            ),
                          ),
                        ),
                ),
              if (!isVideo)
                Center(
                  child: Icon(
                    Icons.add,
                    color: theme.colorScheme.onSurface,
                    size: 32,
                  ),
                ),
              if (optionText != '')
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      optionText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                  ),
                ),
              if (node.key!.value != 0 && isVideo)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _confirmDeleteNode(node),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete,
                        color: theme.colorScheme.error,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              // Add a branch button indicator for video nodes without branches
              if (shouldShowBranchButton)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _createBranch(node),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.call_split,
                            color: theme.colorScheme.onPrimary,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Make Branch',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimary,
                              fontSize: 12,
                              fontFamily: AppFonts.gilroyMedium,
                            ),
                          ),
                        ],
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

  void _deleteNode(Node node) {
    setState(() {
      graph.removeNode(node);
      isVideoNode.remove(node.key!.value);
      videoThumbnails.remove(node.key!.value);
      pollQuestions.remove(node.key!.value);
      pollOptions.remove(node.key!.value);
    });
  }

  String _getNodeOption(Node node) {
    final parentEdges = graph.edges.where((edge) => edge.destination == node);
    if (parentEdges.isNotEmpty) {
      final parentNode = parentEdges.first.source;
      final siblingEdges =
          graph.edges.where((edge) => edge.source == parentNode);
      return '${siblingEdges.toList().indexWhere((edge) => edge.destination == node) + 1}';
    }
    return '';
  }

  void _handleNodeTap(Node node) {
    bool isVideo = isVideoNode[node.key!.value] ?? false;
    List<Node> childNodes = graph.edges
        .where((edge) => edge.source == node)
        .map((e) => e.destination)
        .toList();

    if (isVideo) {
      if (childNodes.isEmpty) {
        _showOptions(node);
      } else if (childNodes.length == 1) {
        _showOptions(node);
      } else {
        _showPollOptions(node);
      }
    } else if (pollQuestions.containsKey(node.key!.value)) {
      _showPollOptions(node);
    } else {
      _showVideoSourceDialog(node);
    }
  }

  void _showPollOptions(Node node) {
    final theme = Theme.of(context);
    final question = pollQuestions[node.key!.value];
    final options = pollOptions[node.key!.value];
    final childNodes = graph.edges
        .where((edge) => edge.source == node)
        .map((e) => e.destination)
        .toList();

    if (childNodes.length == 1) {
      _showOptions(node);
      return;
    }

    if (question == null || options == null) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Choose an option',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: childNodes.asMap().entries.map((entry) {
                return ListTile(
                  title: Text(
                    _getNodeOption(entry.value),
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _handleNodeTap(entry.value);
                  },
                );
              }).toList(),
            ),
          );
        },
      );
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              question,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: options.asMap().entries.map((entry) {
                return ListTile(
                  title: Text(
                    entry.value,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    child: Text(
                      '${entry.key + 1}',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _handleNodeTap(node);
                  },
                );
              }).toList(),
            ),
          );
        },
      );
    }
  }

  void _showVideoSourceDialog(Node node) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Choose Video Source',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  Icons.photo_library,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Gallery',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyMedium,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _addVideo(node, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Camera',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyMedium,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _addVideo(node, ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.add_to_drive,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Google Drive',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyMedium,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _addDriveVideo(node);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addDriveVideo(Node node) async {
    final fileInfo = await GoogleDrivePicker.pickFileAndGetDownloadUrl(context);
    print("File info: $fileInfo");

    if (fileInfo != null) {
      try {
        final String videoUrl = fileInfo['downloadUrl']!;
        final thumbnailPath = await _generateThumbnail(videoUrl);

        if (thumbnailPath != null) {
          setState(() {
            videoThumbnails[node.key!.value] = thumbnailPath;
            videoPaths[node.key!.value] = videoUrl;
            isVideoNode[node.key!.value] = true;

            pollOptions.remove(node.key!.value);
            pollQuestions.remove(node.key!.value);

            final newPlusNodeId = _nodeCounter++;
            final newPlusNode = Node.Id(newPlusNodeId);
            graph.addEdge(node, newPlusNode);
            isVideoNode[newPlusNodeId] = false;
          });
        } else {
          print("Failed to generate thumbnail");
        }
      } catch (e) {
        print("Error adding video from Google Drive: $e");
      }
    } else {
      print("No video selected from Google Drive");
    }
  }

  Future<void> _addVideo(Node node,
      [ImageSource source = ImageSource.gallery]) async {
    final XFile? video = await _picker.pickVideo(source: source);
    if (video != null) {
      try {
        final thumbnailPath = await VideoThumbnail.thumbnailFile(
          video: video.path,
          thumbnailPath: (await getTemporaryDirectory()).path,
          imageFormat: ImageFormat.PNG,
          quality: 75,
        );

        if (thumbnailPath != null) {
          setState(() {
            videoThumbnails[node.key!.value] = thumbnailPath;
            videoPaths[node.key!.value] = video.path;
            isVideoNode[node.key!.value] = true;

            pollOptions.remove(node.key!.value);
            pollQuestions.remove(node.key!.value);

            final newPlusNodeId = _nodeCounter++;
            final newPlusNode = Node.Id(newPlusNodeId);
            graph.addEdge(node, newPlusNode);
            isVideoNode[newPlusNodeId] = false;
          });
        }
      } catch (e) {
        print("Error adding video: $e");
      }
    } else {
      print("No video selected");
    }
  }

  Future<String?> _generateThumbnail(String videoPath) async {
    final thumbnailPath = await VideoThumbnail.thumbnailFile(
      video: videoPath,
      thumbnailPath: (await getTemporaryDirectory()).path,
      imageFormat: ImageFormat.PNG,
      quality: 75,
    );
    return thumbnailPath;
  }

  void _showOptions(Node node) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.call_split),
                title: const Text('Create Branch'),
                onTap: () {
                  Navigator.pop(context);
                  _createBranch(node);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _createBranch(Node parentNode) async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return CreateInteractivePollDialog(
          onCreatePoll: (question, options) {
            setState(() {
              // Store the parent node's video path before removing children
              final parentVideoPath = videoPaths[parentNode.key!.value];
              final parentThumbnail = videoThumbnails[parentNode.key!.value];

              // Remove existing child nodes
              List<Node> childrenToRemove = [];
              graph.edges
                  .where((edge) => edge.source == parentNode)
                  .forEach((edge) {
                childrenToRemove.add(edge.destination);
              });

              for (var child in childrenToRemove) {
                graph.removeNode(child);
                isVideoNode.remove(child.key!.value);
                videoThumbnails.remove(child.key!.value);
              }

              pollQuestions[parentNode.key!.value] = question;
              pollOptions[parentNode.key!.value] = options;

              // Create new nodes for each option
              for (int i = 0; i < options.length; i++) {
                final newNodeId = _nodeCounter++;
                final newNode = Node.Id(newNodeId);
                graph.addEdge(parentNode, newNode);
                isVideoNode[newNodeId] = false;

                if (parentVideoPath != null) {
                  videoPaths[newNodeId] = parentVideoPath;
                }
                if (parentThumbnail != null) {
                  videoThumbnails[newNodeId] = parentThumbnail;
                }
              }
            });
          },
        );
      },
    );
  }

  // NEW: Recursively delete node and its children
  void _deleteNodeRecursively(Node node) {
    // First remove all child nodes recursively
    List<Node> children = graph.edges
        .where((edge) => edge.source == node)
        .map((edge) => edge.destination)
        .toList();
    for (var child in children) {
      _deleteNodeRecursively(child);
    }
    graph.removeNode(node);
    isVideoNode.remove(node.key!.value);
    videoThumbnails.remove(node.key!.value);
    pollQuestions.remove(node.key!.value);
    pollOptions.remove(node.key!.value);
  }

  // NEW: Prompt the user to confirm deletion of a node (and its branches)
  void _confirmDeleteNode(Node node) {
    if (node.key!.value == 0) return; // Do not allow deletion of root
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.only(top: 16, left: 16, right: 8),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Delete Node',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete this node and all its branches?',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          actions: <Widget>[
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                'Delete',
                style: TextStyle(color: theme.colorScheme.onError, fontFamily: AppFonts.gilroyMedium),
              ),
              onPressed: () {
                setState(() {
                  _deleteNodeRecursively(node);
                });
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
