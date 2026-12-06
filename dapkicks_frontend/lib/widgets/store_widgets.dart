import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../models/models.dart';

String formatPrice(double value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(value);

String formatDate(DateTime? value) {
  if (value == null) return 'Tanggal tidak tersedia';
  final date = value.toLocal();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

void showMessage(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.primary,
      ),
    );
}

class DapkicksLogo extends StatelessWidget {
  const DapkicksLogo({super.key, this.compact = false, this.light = false});

  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final foreground = light ? AppColors.white : AppColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 34 : 40,
          height: compact ? 34 : 40,
          decoration: BoxDecoration(
            color: foreground,
            borderRadius: BorderRadius.circular(13),
          ),
          alignment: Alignment.center,
          child: Text(
            'D',
            style: TextStyle(
              color: light ? AppColors.primary : AppColors.white,
              fontSize: compact ? 20 : 24,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 10),
          Text(
            'DAPKICKS',
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w900,
              fontSize: 17,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: AppColors.accent),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    this.url,
    this.productName,
    this.background = const Color(0xFFEDEAF7),
    this.padding = 12,
  });

  final String? url;
  final String? productName;
  final Color background;
  final double padding;

  static const _localProductImages = <String, String>{
    'Nike Air Max Red': 'assets/sneakers/nike_air_max_red.png',
    'Adidas Ultraboost White': 'assets/sneakers/adidas_ultraboost_white.png',
    'Nike Revolution Black': 'assets/sneakers/nike_revolution_black.png',
    'Puma Velocity Gray': 'assets/sneakers/puma_velocity_gray.png',
    'New Balance Fresh Foam': 'assets/sneakers/new_balance_fresh_foam.png',
    'Converse Chuck Classic': 'assets/sneakers/converse_chuck_classic.png',
    'Nike Dunk Low White': 'assets/sneakers/nike_dunk_low_white.png',
    'Vans Old Skool Navy': 'assets/sneakers/vans_old_skool_navy.png',
    'Adidas Samba Beige': 'assets/sneakers/adidas_samba_beige.png',
    'Reebok Club C White': 'assets/sneakers/reebok_club_c_white.png',
    'Nike Jordan Basketball': 'assets/sneakers/nike_jordan_basketball.png',
    'Adidas Harden Vol': 'assets/sneakers/adidas_harden_vol.png',
    'Under Armour Curry': 'assets/sneakers/under_armour_curry.png',
    'Puma Triple Mid': 'assets/sneakers/puma_triple_mid.png',
    'All Star Canvas Black': 'assets/sneakers/all_star_canvas_black.png',
    'Nike Air Force 1': 'assets/sneakers/nike_air_force_1.png',
    'Adidas Stan Smith': 'assets/sneakers/adidas_stan_smith.png',
    'Nike Metcon Training': 'assets/sneakers/nike_metcon_training.png',
    'Adidas Dropset Gym': 'assets/sneakers/adidas_dropset_gym.png',
    'Puma Fuse Training': 'assets/sneakers/puma_fuse_training.png',
  };

  @override
  Widget build(BuildContext context) {
    final imageUrl = _localProductImages[productName] ?? url?.trim();
    return ColoredBox(
      color: background,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: imageUrl == null || imageUrl.isEmpty
            ? const SneakerPlaceholder()
            : imageUrl.startsWith('assets/')
                ? Image.asset(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SneakerPlaceholder(),
                  )
                : Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        const SneakerPlaceholder(),
                  ),
      ),
    );
  }
}

class SneakerPlaceholder extends StatelessWidget {
  const SneakerPlaceholder({super.key, this.color = const Color(0xFF202127)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: SneakerPainter(color),
      child: const SizedBox.expand(),
    );
  }
}

class SneakerPainter extends CustomPainter {
  const SneakerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width < size.height ? size.width : size.height;
    final offsetX = (size.width - scale) / 2;
    final offsetY = (size.height - scale) / 2;
    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, scale);

    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.018
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = const Color(0xFFFAFAFC);
    final accent = Paint()
      ..color = const Color(0xFFB8B8C2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.012
      ..strokeCap = StrokeCap.round;

    final shoe = Path()
      ..moveTo(0.10, 0.60)
      ..quadraticBezierTo(0.14, 0.49, 0.25, 0.44)
      ..lineTo(0.39, 0.48)
      ..lineTo(0.53, 0.54)
      ..quadraticBezierTo(0.67, 0.54, 0.77, 0.63)
      ..lineTo(0.92, 0.68)
      ..quadraticBezierTo(0.97, 0.70, 0.96, 0.76)
      ..lineTo(0.94, 0.80)
      ..quadraticBezierTo(0.88, 0.84, 0.74, 0.82)
      ..lineTo(0.24, 0.82)
      ..quadraticBezierTo(0.12, 0.82, 0.09, 0.76)
      ..close();
    canvas.drawPath(shoe, fill);
    canvas.drawPath(shoe, outline);
    canvas.drawLine(const Offset(0.12, 0.75), const Offset(0.94, 0.75), accent);
    canvas.drawLine(
      const Offset(0.28, 0.48),
      const Offset(0.43, 0.59),
      outline,
    );
    canvas.drawLine(
      const Offset(0.38, 0.49),
      const Offset(0.50, 0.60),
      outline,
    );
    canvas.drawLine(
      const Offset(0.48, 0.53),
      const Offset(0.57, 0.61),
      outline,
    );
    canvas.drawLine(const Offset(0.30, 0.55), const Offset(0.43, 0.55), accent);
    canvas.drawLine(const Offset(0.33, 0.59), const Offset(0.47, 0.59), accent);
    canvas.drawLine(const Offset(0.36, 0.63), const Offset(0.51, 0.63), accent);
    canvas.drawPath(
      Path()
        ..moveTo(0.59, 0.62)
        ..quadraticBezierTo(0.68, 0.58, 0.75, 0.66)
        ..quadraticBezierTo(0.66, 0.65, 0.60, 0.70),
      outline,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SneakerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onAdd,
    this.imageBackground = const Color(0xFFEDEAF7),
  });

  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  final Color imageBackground;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImage(
                        url: product.imageUrl,
                        productName: product.name,
                        background: imageBackground,
                        padding: 8,
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          Icons.north_east_rounded,
                          size: 15,
                          color: AppColors.primary.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                product.categoryName ?? 'Sneakers',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatPrice(product.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (onAdd != null)
                    InkWell(
                      onTap: product.stock > 0 ? onAdd : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: product.stock > 0
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          product.stock > 0
                              ? Icons.add_rounded
                              : Icons.remove_rounded,
                          size: 19,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inventory_2_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.secondaryText),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'completed' => AppColors.success,
      'cancelled' => AppColors.danger,
      'shipped' => AppColors.accent,
      'processing' => const Color(0xFFB7791F),
      _ => AppColors.secondaryText,
    };
    final label = switch (normalized) {
      'pending' => 'Menunggu',
      'processing' => 'Diproses',
      'shipped' => 'Dikirim',
      'completed' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      _ => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Memuat data...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(color: AppColors.secondaryText)),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppColors.secondaryText,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
