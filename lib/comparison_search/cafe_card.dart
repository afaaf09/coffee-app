import 'package:material_ui/material_ui.dart';
import '../comparison_search/cafe_model.dart';

// Colours taken from the design reference.
const Color kBrewGreen = Color(0xFF1F3A2E);
const Color kBrewCream = Color(0xFFF5F3EC);
const Color kBrewMint = Color(0xFFE3EBE2);
const Color kBrewGrey = Color(0xFF6E7570);

class CafeCard extends StatelessWidget {
  final Cafe cafe;

  /// Optional label on the photo, e.g. 'Neighborhood favorite'.
  /// If null, the card picks one from the cafe's data.
  final String? badgeText;

  /// Is this cafe currently picked for the comparison screen?
  final bool isSelectedForCompare;

  /// Callbacks – leave any of them null to hide/disable that action.
  final VoidCallback? onTap;
  final VoidCallback? onToggleSave;
  final VoidCallback? onSelectForCompare;

  const CafeCard({
    super.key,
    required this.cafe,
    this.badgeText,
    this.isSelectedForCompare = false,
    this.onTap,
    this.onToggleSave,
    this.onSelectForCompare,
  });

  // -------------------------------------------------------------------------
  // Small helpers
  // -------------------------------------------------------------------------

  /// Picks a badge if the parent didn't give one.
  String? _badgeLabel() {
    if (badgeText != null) {
      return badgeText;
    }
    if (cafe.isStudyFriendly) {
      return 'Made for study';
    }
    if (cafe.categoryTags.contains('Specialty V60')) {
      return 'Specialty V60';
    }
    if (cafe.isOpenLate) {
      return 'Open late';
    }
    return null;
  }

  /// '7 am – 12 am'  ->  'Open until 12 am'
  String _openUntilText() {
    String hours = cafe.openingHours;
    if (hours.isEmpty) {
      return 'Hours not set';
    }
    if (hours.contains('–')) {
      List<String> parts = hours.split('–');
      return 'Open until ${parts[parts.length - 1].trim()}';
    }
    return hours;
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE6E4DC)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPhotoSection(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTitleRow(),
                  const SizedBox(height: 4),
                  Text(
                    '${cafe.area} · ${_openUntilText()}',
                    style: const TextStyle(fontSize: 13, color: kBrewGrey),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoStrip(),
                  const SizedBox(height: 14),
                  _buildPriceAndCompareRow(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Photo with badge (top-left) and bookmark (top-right) ----
  Widget _buildPhotoSection() {
    String? badge = _badgeLabel();

    List<Widget> layers = [
      SizedBox(height: 160, width: double.infinity, child: _buildImage()),
    ];

    if (badge != null) {
      layers.add(
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kBrewGreen,
              ),
            ),
          ),
        ),
      );
    }

    if (onToggleSave != null) {
      layers.add(
        Positioned(
          top: 10,
          right: 10,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onToggleSave,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  cafe.isSaved ? Icons.bookmark : Icons.bookmark_border,
                  size: 20,
                  color: kBrewGreen,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(children: layers);
  }

  /// Shows a network image, an asset image, or a placeholder.
  Widget _buildImage() {
    String url = cafe.imageUrl;

    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => _placeholder(),
      );
    }
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFD9CBB6),
      child: const Center(
        child: Icon(Icons.local_cafe, size: 48, color: Colors.white),
      ),
    );
  }

  // ---- Name + star rating ----
  Widget _buildTitleRow() {
    return Row(
      children: [
        Expanded(
          child: Text(
            cafe.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: kBrewGreen,
            ),
          ),
        ),
        const Icon(Icons.star, size: 16, color: kBrewGreen),
        const SizedBox(width: 4),
        Text(
          cafe.overallRating.toStringAsFixed(1),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  // ---- '85 Mbps · Quiet · Plenty of plugs' ----
  Widget _buildInfoStrip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: kBrewCream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${cafe.wifiLabel} · ${cafe.noiseLevel} · ${cafe.outletLabel}',
        style: const TextStyle(fontSize: 12, color: kBrewGreen),
      ),
    );
  }

  // ---- 'Drinks from 1.800 BHD'  +  Compare button ----
  Widget _buildPriceAndCompareRow() {
    return Row(
      children: [
        const Text(
          'Drinks from ',
          style: TextStyle(fontSize: 12, color: kBrewGrey),
        ),
        Text(
          Cafe.formatBhd(cafe.lowestDrinkPrice),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: kBrewGreen,
          ),
        ),
        const Spacer(),
        if (onSelectForCompare != null) _buildCompareButton(),
      ],
    );
  }

  Widget _buildCompareButton() {
    if (isSelectedForCompare) {
      return TextButton.icon(
        onPressed: onSelectForCompare,
        icon: const Icon(Icons.check, size: 16),
        label: const Text('Comparing'),
        style: TextButton.styleFrom(
          backgroundColor: kBrewMint,
          foregroundColor: kBrewGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onSelectForCompare,
      icon: const Icon(Icons.add, size: 16),
      label: const Text('Compare'),
      style: OutlinedButton.styleFrom(
        foregroundColor: kBrewGreen,
        side: const BorderSide(color: kBrewGreen),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}