import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../image_helper.dart';
import '../../themes/app_colors.dart';

// Asks camera or gallery, then returns the photo as Base64 (null if cancelled).
Future<String?> pickPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    return await ImageHelper.pickAsBase64(source: source);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the camera or gallery')),
      );
    }
    return null;
  }
}

// Round profile picture, with an initial when there is no photo.
class ProfileAvatar extends StatelessWidget {
  final String photo;
  final String name;
  final double size;

  const ProfileAvatar({super.key, required this.photo, required this.name, this.size = 88});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.lightAccent, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: photo.isNotEmpty
          ? ImageHelper.show(photo, width: size, height: size)
          : Text(
              name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
              style: TextStyle(
                fontSize: size * 0.4,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
    );
  }
}

// Horizontal list of photos. In edit mode it has remove buttons and an "Add" tile.
class PhotoStrip extends StatelessWidget {
  final List<String> photos;
  final int max;
  final ValueChanged<List<String>>? onChanged; // null = read-only
  final double size;
  final String emptyText;

  const PhotoStrip({
    super.key,
    required this.photos,
    this.max = 4,
    this.onChanged,
    this.size = 96,
    this.emptyText = 'No photos yet',
  });

  bool get _editable => onChanged != null;

  Future<void> _add(BuildContext context) async {
    final photo = await pickPhoto(context);
    if (photo != null) onChanged!([...photos, photo]);
  }

  void _remove(int index) => onChanged!([...photos]..removeAt(index));

  @override
  Widget build(BuildContext context) {
    if (!_editable && photos.isEmpty) {
      return Text(emptyText, style: const TextStyle(fontSize: 12, color: AppColors.secondaryText));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: size,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length + (_editable && photos.length < max ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              if (i == photos.length) return _addTile(context);
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ImageHelper.show(photos[i], width: size, height: size),
                  ),
                  if (_editable)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _remove(i),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (_editable) ...[
          const SizedBox(height: 6),
          Text(
            '${photos.length} of $max photos',
            style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ],
      ],
    );
  }

  Widget _addTile(BuildContext context) {
    return InkWell(
      onTap: () => _add(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.lightAccent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: AppColors.secondary),
            SizedBox(height: 4),
            Text('Add', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        ),
      ),
    );
  }
}
