// Pick, preview and view journal photos stored privately with their entries.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_device.dart';
import '../../data/garden_repository.dart';
import '../../data/providers.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

final jobPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, int>(
  (ref, id) => ref.watch(repositoryProvider).loadJobPhoto(id),
);

final observationPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, int>(
      (ref, id) => ref.watch(repositoryProvider).loadObservationPhoto(id),
    );

class JobPhotoImage extends ConsumerWidget {
  const JobPhotoImage(
    this.id, {
    this.thumbnail = true,
    this.observation = false,
    super.key,
  });

  final int id;
  final bool thumbnail;
  final bool observation;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(observation ? observationPhotoProvider(id) : jobPhotoProvider(id))
      .when(
        data: (bytes) => bytes == null
            ? const Icon(Icons.broken_image_outlined)
            : journalImage(bytes, thumbnail: thumbnail),
        error: (_, _) => const Icon(Icons.broken_image_outlined),
        loading: () => const Center(child: CircularProgressIndicator()),
      );
}

Widget journalImage(Uint8List jpeg, {bool thumbnail = true}) => Image.memory(
  jpeg,
  cacheWidth: thumbnail ? 240 : null,
  fit: thumbnail ? BoxFit.cover : BoxFit.contain,
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
);

Future<void> showJobPhoto(
  BuildContext context,
  int id, {
  bool observation = false,
}) => showDialog(
  context: context,
  builder: (context) => Dialog(
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonLabel,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Flexible(
          child: InteractiveViewer(
            child: JobPhotoImage(
              id,
              thumbnail: false,
              observation: observation,
            ),
          ),
        ),
      ],
    ),
  ),
);

class JobPhotoInput extends StatefulWidget {
  const JobPhotoInput({
    required this.existing,
    required this.removed,
    required this.added,
    this.observation = false,
    super.key,
  });

  final List<int> existing;
  final Set<int> removed;
  final List<Uint8List> added;
  final bool observation;

  @override
  State<JobPhotoInput> createState() => _JobPhotoInputState();
}

class _JobPhotoInputState extends State<JobPhotoInput> {
  bool _picking = false;

  Future<void> _pick(bool camera) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final image = await pickJournalPhoto(camera: camera);
      if (mounted && image != null) {
        if (validJournalPhoto(image)) {
          setState(() => widget.added.add(image));
        } else {
          showMessage(context, context.t.photoError);
        }
      }
    } catch (_) {
      if (mounted) showMessage(context, context.t.photoError);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing
        .where((id) => !widget.removed.contains(id))
        .toList();
    Widget preview(Widget image, VoidCallback remove) => SizedBox(
      width: 92,
      height: 94,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: image,
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IconButton.filledTonal(
              tooltip: context.t.removePhoto,
              icon: const Icon(Icons.close),
              onPressed: remove,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t.photos, style: Theme.of(context).textTheme.titleMedium),
        if (existing.isNotEmpty || widget.added.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in existing)
                  preview(
                    JobPhotoImage(id, observation: widget.observation),
                    () => setState(() => widget.removed.add(id)),
                  ),
                for (final photo in widget.added)
                  preview(
                    journalImage(photo),
                    () => setState(() => widget.added.remove(photo)),
                  ),
              ],
            ),
          ),
        if (_picking)
          const LinearProgressIndicator()
        else if (existing.length + widget.added.length < maxPhotosPerJob)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pick(true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(context.t.takePhoto),
              ),
              OutlinedButton.icon(
                onPressed: () => _pick(false),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(context.t.pickPhoto),
              ),
            ],
          ),
      ],
    );
  }
}
