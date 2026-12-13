import 'package:material_ui/material_ui.dart';
import 'package:itcs444_coffee_app/themes/app_colors.dart';

/// Shows a branch photo from a URL (http...) or an asset path,
/// with a coffee-icon placeholder while loading / if it fails.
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
      image = Image.asset(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}
