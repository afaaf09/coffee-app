import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/image_helper.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';


class BranchPhoto extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final double radius;

  const BranchPhoto(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.lightAccent,
      child: const Icon(Icons.local_cafe_outlined, color: AppColors.secondary),
    );

    Widget image;
    if (url.isEmpty) {
      image = placeholder;
    } else if (url.startsWith('http')) {
      image = Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : placeholder,
      );
    } else {
      // Base64 photo saved in Firestore.
      try {
        image = ImageHelper.show(url, width: width, height: height);
      } catch (_) {
        image = placeholder;
      }
    }

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}
