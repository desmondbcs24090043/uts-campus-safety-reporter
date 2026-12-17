import 'package:flutter/material.dart';

import '../../preview/preview_theme.dart';

/// Small notice shown above a list that comes from the on-device cache
/// because there is no connection (Member 5). Uses the existing palette.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('offline-banner'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AdaptivePalette.pendingBg,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: AdaptivePalette.pending.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 18, color: AdaptivePalette.pending),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Offline – showing saved data',
                style: TextStyle(
                  color: AdaptivePalette.pending,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}
