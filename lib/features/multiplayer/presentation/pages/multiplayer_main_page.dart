import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:network_info_plus/network_info_plus.dart';

/// Entry point for local two-player study.
class MultiplayerMainPage extends StatelessWidget {
  const MultiplayerMainPage({super.key});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    void room(bool host) =>
        context.push(AppRoutes.multiplayerRoom, extra: {'isHost': host});
    return Scaffold(
      appBar: AppBar(
        title: Text(l.multiplayer_title),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: l.multiplayer_history_title,
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push(AppRoutes.multiplayerHistory),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                const Center(
                  child: ExcludeSemantics(
                    child: SizedBox(
                      width: 172,
                      height: 112,
                      child: CustomPaint(painter: _StudyTogetherPainter()),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  l.multiplayer_banner_title,
                  textAlign: TextAlign.center,
                  style: t.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  l.multiplayer_banner_desc,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                _ActionCard(
                  icon: Icons.add_rounded,
                  accent: AppColors.streakDark,
                  title: l.multiplayer_create_room,
                  subtitle: l.multiplayer_create_room_desc,
                  onTap: () => room(true),
                ),
                const SizedBox(height: 10),
                _ActionCard(
                  icon: Icons.search_rounded,
                  accent: c.primary,
                  title: l.multiplayer_join_room,
                  subtitle: l.multiplayer_join_room_desc,
                  onTap: () => room(false),
                ),
                const SizedBox(height: 20),
                const _LocalWifiStatus(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports the device's Wi-Fi availability without starting a room or scanning peers.
class _LocalWifiStatus extends StatefulWidget {
  const _LocalWifiStatus();

  @override
  State<_LocalWifiStatus> createState() => _LocalWifiStatusState();
}

class _LocalWifiStatusState extends State<_LocalWifiStatus> {
  late Future<bool?> _status;
  late final AppLifecycleListener _lifecycle;

  Future<bool?> _check() async {
    try {
      final ip = await NetworkInfo().getWifiIP();
      return ip != null && ip.isNotEmpty && ip != '0.0.0.0';
    } on Exception {
      return null;
    } on Error {
      return null;
    }
  }

  void _refresh() {
    if (mounted) {
      setState(() {
        _status = _check();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _status = _check();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        border: Border.all(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_rounded, color: c.primary),
          const SizedBox(width: 12),
          Expanded(
            child: FutureBuilder<bool?>(
              future: _status,
              builder: (context, snapshot) {
                final status =
                    snapshot.connectionState == ConnectionState.waiting
                    ? l.multiplayer_wifiChecking
                    : switch (snapshot.data) {
                        true => l.multiplayer_wifiDetected,
                        false => l.multiplayer_wifiUnavailable,
                        null => l.multiplayer_wifiUnknown,
                      };
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.multiplayer_localStatus, style: t.titleSmall),
                    Text(
                      '$status ${l.multiplayer_localHint}',
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                );
              },
            ),
          ),
          IconButton(
            tooltip: l.tryAgain,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color accent;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t) = WidgetVars.of(context);
    return Material(
      color: c.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.darkOnPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, color: c.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small vector illustration using solid shapes.
class _StudyTogetherPainter extends CustomPainter {
  const _StudyTogetherPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 172, size.height / 112);
    void circle(double x, double y, double r, Color color) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
    void shape(Path path, Color color) =>
        canvas.drawPath(path, Paint()..color = color);
    circle(86, 55, 53, AppColors.darkSurfaceElevated);
    for (final (x, shirt) in [
      (55.0, AppColors.streakDark),
      (116.0, AppColors.primary),
    ]) {
      shape(
        Path()
          ..moveTo(x - 25, 91)
          ..quadraticBezierTo(x - 22, 62, x, 62)
          ..quadraticBezierTo(x + 22, 62, x + 25, 91)
          ..close(),
        shirt,
      );
      circle(x, 42, 17, const Color(0xFF263B4C));
      circle(x, 46, 13, const Color(0xFFF4B77F));
      circle(x - 5, 45, 1.5, AppColors.darkBackground);
      circle(x + 5, 45, 1.5, AppColors.darkBackground);
    }
    shape(
      Path()
        ..moveTo(54, 89)
        ..lineTo(85, 95)
        ..lineTo(116, 89)
        ..lineTo(116, 102)
        ..lineTo(85, 108)
        ..lineTo(54, 102)
        ..close(),
      AppColors.darkOnSurface,
    );
    canvas.drawLine(
      const Offset(85, 95),
      const Offset(85, 107),
      Paint()
        ..color = AppColors.cardBorder
        ..strokeWidth = 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StudyTogetherPainter oldDelegate) => false;
}
