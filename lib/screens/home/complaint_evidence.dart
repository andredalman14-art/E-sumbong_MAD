part of 'dashboard.dart';

class _EvidencePreviews extends StatelessWidget {
  const _EvidencePreviews({required this.items, this.onRemove});

  final List<_Evidence> items;
  final ValueChanged<_Evidence>? onRemove;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              Stack(
                children: [
                  Material(
                    color: _mint,
                    borderRadius: BorderRadius.circular(9),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: item.type == _EvidenceType.audio
                          ? null
                          : () => showDialog<void>(
                                context: context,
                                builder: (_) => _EvidenceDialog(item: item),
                              ),
                      child: Tooltip(
                        message: item.label,
                        child: SizedBox(
                          width: 88,
                          height: 80,
                          child: item.type == _EvidenceType.image
                              ? Image.file(
                                  File(item.path),
                                  fit: BoxFit.cover,
                                  cacheWidth: 264,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.broken_image_outlined,
                                      color: _green),
                                )
                              : Icon(
                                  item.type == _EvidenceType.video
                                      ? Icons.play_circle_outline
                                      : Icons.mic_none,
                                  color: _green,
                                  size: 32,
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (onRemove != null)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        tooltip: 'Remove evidence',
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => onRemove!(item),
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
}

class _EvidenceDialog extends StatefulWidget {
  const _EvidenceDialog({required this.item});

  final _Evidence item;

  @override
  State<_EvidenceDialog> createState() => _EvidenceDialogState();
}

class _EvidenceDialogState extends State<_EvidenceDialog> {
  VideoPlayerController? _video;
  Future<void>? _initialization;

  @override
  void initState() {
    super.initState();
    if (widget.item.type == _EvidenceType.video) {
      final controller = VideoPlayerController.file(File(widget.item.path));
      _video = controller;
      _initialization = controller.initialize();
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.item.label),
        content: SizedBox(
          width: 440,
          child: _video == null
              ? InteractiveViewer(
                  child: Image.file(
                    File(widget.item.path),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const Text('This photo could not be opened.'),
                  ),
                )
              : _videoPreview(_video!),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );

  Widget _videoPreview(VideoPlayerController controller) => FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('This video could not be opened.');
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              heightFactor: 2,
              child: CircularProgressIndicator(),
            );
          }
          return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.hasError) {
                return const Text('This video could not be played.');
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .45,
                    ),
                    child: AspectRatio(
                      aspectRatio: value.aspectRatio,
                      child: VideoPlayer(controller),
                    ),
                  ),
                  VideoProgressIndicator(controller, allowScrubbing: true),
                  IconButton(
                    tooltip: value.isPlaying ? 'Pause video' : 'Play video',
                    icon:
                        Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                    onPressed: () async {
                      if (value.isPlaying) {
                        await controller.pause();
                      } else {
                        await controller.play();
                      }
                    },
                  ),
                ],
              );
            },
          );
        },
      );
}
