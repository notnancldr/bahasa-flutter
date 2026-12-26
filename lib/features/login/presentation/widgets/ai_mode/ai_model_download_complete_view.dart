import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:flutter/material.dart';

class AiModelDownloadCompleteView extends StatelessWidget {
  const AiModelDownloadCompleteView({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: c.primaryContainer,
                foregroundColor: c.onPrimaryContainer,
                child: const Icon(Icons.check_rounded, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                l.ai_download_complete_title,
                textAlign: TextAlign.center,
                style: t.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                l.ai_download_complete_subtitle,
                textAlign: TextAlign.center,
                style: t.bodyLarge,
              ),
              const SizedBox(height: 32),
              EmbossedButton(l.ai_download_complete_button, onPressed: onDone),
            ],
          ),
        ),
      ),
    );
  }
}
