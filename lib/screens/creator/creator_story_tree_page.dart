import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:graphview/graphview.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pov/themes/constants.dart';

class StoryTreePage extends StatefulWidget {
  @override
  _StoryTreePageState createState() => _StoryTreePageState();
}

class _StoryTreePageState extends State<StoryTreePage> {
  final Graph graph = Graph()..isTree = true;
  BuchheimWalkerConfiguration builder = BuchheimWalkerConfiguration();
  final ImagePicker _picker = ImagePicker();
  Map<int, String> videoThumbnails = {};
  Map<int, String> videoPaths = {};
  Map<int, bool> isVideoNode = {};
  Map<int, String> pollQuestions = {};
  Map<int, List<String>> pollOptions = {};

  @override
  void initState() {
    super.initState();
    final root = Node.Id(0);
    graph.addNode(root);
    isVideoNode[0] = false;

    builder
      ..siblingSeparation = (100)
      ..levelSeparation = (150)
      ..subtreeSeparation = (150)
      ..orientation = BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM;
  }

  List<StoryNode> _convertGraphToStoryNodes() {
    List<StoryNode> storyNodes = [];

    void traverseGraph(Node node, List<StoryNode> nodes) {
      if (isVideoNode[node.key!.value] == true) {
        List<StoryOption> options = [];
        List<Node> childNodes = graph.edges
            .where((edge) => edge.source == node)
            .map((e) => e.destination)
            .toList();

        String question =
            pollQuestions[node.key!.value] ?? "What happens next?";

        if (pollOptions.containsKey(node.key!.value)) {
          List<String> pollOptionTexts = pollOptions[node.key!.value]!;
          for (int i = 0; i < pollOptionTexts.length; i++) {
            String optionText = pollOptionTexts[i];
            String videoPath = '';
            if (i < childNodes.length) {
              videoPath = videoPaths[childNodes[i].key!.value] ?? '';
            }
            print("Poll option: $optionText, Video path: $videoPath");
            options.add(StoryOption(
              text: optionText,
              videoUrl: videoPath,
              isLocalVideo: videoPath.isNotEmpty,
            ));
          }
        } else {
          // If no poll options, use the old method
          for (var childNode in childNodes) {
            String videoPath = videoPaths[childNode.key!.value] ?? '';
            print("Option video path: $videoPath");
            options.add(StoryOption(
              text: _getNodeOption(childNode),
              videoUrl: videoPath,
              isLocalVideo: videoPath.isNotEmpty,
            ));
          }
        }

        String mainVideoPath = videoPaths[node.key!.value] ?? '';
        print("Main video path: $mainVideoPath");
        nodes.add(StoryNode(
          videoUrl: mainVideoPath,
          options: options,
          isLocalVideo: mainVideoPath.isNotEmpty,
          question: question, // Add this line
        ));

        for (var childNode in childNodes) {
          if (isVideoNode[childNode.key!.value] == true) {
            traverseGraph(childNode, nodes);
          }
        }
      }
    }

    traverseGraph(graph.nodes.first, storyNodes);
    return storyNodes;
  }

  void _playInteractiveStory() {
    List<StoryNode> storyNodes = _convertGraphToStoryNodes();
    if (storyNodes.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InteractiveStoryPage(storyNodes: storyNodes),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one video to your story.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Interactive Vision'),
        actions: [
          IconButton(
            icon: const Icon(Icons.play_arrow),
            onPressed: _playInteractiveStory,
          ),
        ],
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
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
            ..color = Theme.of(context).colorScheme.primary
            ..strokeWidth = 1
            ..style = PaintingStyle.stroke,
          builder: (Node node) {
            return nodeWidget(node);
          },
        ),
      ),
    );
  }

  Widget nodeWidget(Node node) {
    bool isVideo = isVideoNode[node.key!.value] ?? false;
    String optionText = _getNodeOption(node);
    bool hasChildren = graph.edges.any((edge) => edge.source == node);

    return Bounceable(
      scaleFactor: 0.7,
      onTap: () => _handleNodeTap(node),
      child: Container(
        width: 132,
        height: 96,
        decoration: BoxDecoration(
          color: isVideo ? Colors.transparent : Colors.grey[800],
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
                color: Colors.black26, blurRadius: 3, offset: Offset(0, 2)),
          ],
        ),
        child: Stack(
          children: [
            if (isVideo)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(videoThumbnails[node.key!.value]!),
                  fit: BoxFit.cover,
                  width: 132,
                  height: 96,
                ),
              )
            else
              const Center(child: Icon(Icons.add, color: Colors.white)),
            if (optionText != '')
              Positioned(
                bottom: 5,
                left: 5,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    optionText,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFamily: 'GilroyMedium'),
                  ),
                ),
              ),
            if (isVideo && !hasChildren)
              Positioned(
                top: 5,
                right: 5,
                child: GestureDetector(
                  onTap: () => _deleteNode(node),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.delete, color: Colors.white, size: 16),
                  ),
                ),
              ),
          ],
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
      return 'Option ${siblingEdges.toList().indexWhere((edge) => edge.destination == node) + 1}';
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
        _showOptions(
            node); // Show "Create Branch" for video nodes without children
      } else if (childNodes.length == 1) {
        _showOptions(
            node); // Show "Create Branch" for video nodes with one child
      } else {
        _showPollOptions(
            node); // Show options for video nodes with multiple children
      }
    } else if (pollQuestions.containsKey(node.key!.value)) {
      _showPollOptions(node); // Show poll options for poll nodes
    } else {
      _showVideoSourceDialog(node); // Show video source dialog for empty nodes
    }
  }

  void _showPollOptions(Node node) {
    final question = pollQuestions[node.key!.value];
    final options = pollOptions[node.key!.value];
    final childNodes = graph.edges
        .where((edge) => edge.source == node)
        .map((e) => e.destination)
        .toList();

    if (childNodes.length == 1) {
      _showOptions(node); // This will show "Create Branch"
      return;
    }

    if (question == null || options == null) {
      // This is a branched video node, show its child options
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Choose an option'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: childNodes.asMap().entries.map((entry) {
                return ListTile(
                  title: Text(_getNodeOption(entry.value)),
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
      // This is a poll node, show its options
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(question),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: options.asMap().entries.map((entry) {
                return ListTile(
                  title: Text(entry.value),
                  leading: CircleAvatar(
                    child: Text('${entry.key + 1}'),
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
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Choose Video Source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _addVideo(node, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _addVideo(node, ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addVideo(Node node,
      [ImageSource source = ImageSource.gallery]) async {
    final XFile? video = await _picker.pickVideo(source: source);
    if (video != null) {
      try {
        final thumbnailPath = await _generateThumbnail(video.path);
        if (thumbnailPath != null) {
          setState(() {
            videoThumbnails[node.key!.value] = thumbnailPath;
            videoPaths[node.key!.value] = video.path;
            isVideoNode[node.key!.value] = true;

            // Remove any existing poll options for this node
            pollOptions.remove(node.key!.value);
            pollQuestions.remove(node.key!.value);

            final newPlusNodeId = graph.nodeCount();
            final newPlusNode = Node.Id(newPlusNodeId);
            graph.addEdge(node, newPlusNode);
            isVideoNode[newPlusNodeId] = false;
          });
        } else {
          print("Failed to generate thumbnail");
        }
      } catch (e) {
        print("Error adding video: $e");
        // Optionally show an error message to the user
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
        return CreatePollDialog(
          onCreatePoll: (question, options) {
            setState(() {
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
                final newNodeId = graph.nodeCount();
                final newNode = Node.Id(newNodeId);
                graph.addEdge(parentNode, newNode);
                isVideoNode[newNodeId] = false;
              }
            });
          },
        );
      },
    );
  }
}

class CreatePollDialog extends StatefulWidget {
  final Function(String question, List<String> options) onCreatePoll;

  const CreatePollDialog({Key? key, required this.onCreatePoll})
      : super(key: key);

  @override
  _CreatePollDialogState createState() => _CreatePollDialogState();
}

class _CreatePollDialogState extends State<CreatePollDialog> {
  final TextEditingController _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Story Prompt:',
                  style: textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            TextField(
              controller: _questionController,
              style: textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Type your Prompt',
                hintStyle: textTheme.bodyLarge?.copyWith(color: Colors.grey),
                filled: true,
                fillColor:
                    Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Options:',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...List.generate(3, (index) => _buildOptionField(index, textTheme)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _createPoll,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColorLight,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Create Branch',
                style: textTheme.labelLarge?.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionField(int index, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: _optionControllers[index],
        style: textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: index > 1
              ? 'Option ${index + 1} (Optional)'
              : 'Option ${index + 1}',
          hintStyle: textTheme.bodyLarge?.copyWith(color: Colors.grey),
          filled: true,
          fillColor: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  void _createPoll() {
    final question = _questionController.text.trim();
    final options = _optionControllers
        .map((controller) => controller.text.trim())
        .where((option) => option.isNotEmpty)
        .toList();

    if (question.isNotEmpty && options.length >= 2) {
      widget.onCreatePoll(question, options);
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          showCloseIcon: true,
          closeIconColor: Colors.white,
          content: Text(
            'Please enter a question and at least 2 options.',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }
}
