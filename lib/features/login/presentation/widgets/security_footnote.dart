import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

class SecurityFootnote extends StatelessWidget {
  const SecurityFootnote({super.key});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :t, :c) = WidgetVars.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.devices_outlined, size: 18, color: c.onSurfaceVariant),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            l.securityFootnote,
            textAlign: TextAlign.center,
            style: t.labelMedium,
          ),
        ),
      ],
    );
  }
}
