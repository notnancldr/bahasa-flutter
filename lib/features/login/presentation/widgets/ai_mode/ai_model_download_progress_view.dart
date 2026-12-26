import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:flutter/material.dart';

class AiModelDownloadProgressView extends StatelessWidget {
  const AiModelDownloadProgressView({
    super.key,
    required this.progress,
    required this.onContinueInBackground,
  });

  final ModelDownloadProgress progress;
  final VoidCallback onContinueInBackground;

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
              Text(
                l.ai_download_progress_title,
                textAlign: TextAlign.center,
                style: t.titleLarge,
              ),
              const SizedBox(height: 24),
              Text('${progress.percentage}%', style: t.displayLarge),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                value: progress.progressFraction > 0
                    ? progress.progressFraction
                    : null,
                color: c.onSurface,
                backgroundColor: c.primaryContainer,
              ),
              const SizedBox(height: 12),
              Text(progress.formattedProgress, style: t.labelLarge),
              const SizedBox(height: 32),
              EmbossedButton(
                l.ai_download_continue_in_background,
                onPressed: onContinueInBackground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
