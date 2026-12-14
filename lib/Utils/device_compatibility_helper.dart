import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_silent/constants.dart';
import 'package:sound_mode/permission_handler.dart';

class DeviceCompatibilityHelper {
  static const MethodChannel _channel =
      MethodChannel('com.kawiish.smartsilent/device_compatibility');

  /// Open Do Not Disturb settings directly to Smart Silent's toggle page (Android 10+),
  /// falling back to the DND app list if unavailable.
  static Future<void> openDndSettings() async {
    if (!Platform.isAndroid) return;
    try {
      final bool? opened = await _channel.invokeMethod<bool>('openDndSettings');
      if (opened == true) return;
    } catch (_) {}
    try {
      await PermissionHandler.openDoNotDisturbSetting();
    } catch (_) {}
  }

  /// Check whether app is allowed to schedule exact alarms (Android 12/13/14/15)
  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? result = await _channel.invokeMethod<bool>('canScheduleExactAlarms');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Check whether DND (Do Not Disturb) access is granted natively on Android 11+
  static Future<bool> hasDndPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? result = await _channel.invokeMethod<bool>('hasDndPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Request exact alarm permission in system settings (Android 12+)
  static Future<void> requestScheduleExactAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestScheduleExactAlarm');
    } catch (_) {}
  }

  /// Check if app is on the battery optimization whitelist (unrestricted background)
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? result =
          await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Request user to disable battery optimizations for reliable silent timing
  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  /// Open manufacturer background/autostart settings (Xiaomi, Oppo, Vivo, Samsung, etc.)
  static Future<bool> openAutoStartSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>('openAutoStartSettings');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Check whether notification permission is granted (Android 13+)
  static Future<bool> hasNotificationPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? result =
          await _channel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Request notification permission on Android 13+; opens app notification settings if denied
  static Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      if (granted == true) return true;
    } catch (_) {}
    await openNotificationSettings();
    return await hasNotificationPermission();
  }

  /// Open app notification settings (Android 13+)
  static Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  /// Schedule daily pre-prayer notifications (2 minutes before each prayer)
  static Future<void> schedulePrayerNotifications(
    List<Map<String, dynamic>> prayers,
  ) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('schedulePrayerNotifications', {
        'prayers': prayers,
      });
    } catch (_) {}
  }

  /// Cancel all scheduled pre-prayer notifications
  static Future<void> cancelPrayerNotifications() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('cancelPrayerNotifications');
    } catch (_) {}
  }

  /// Get device brand/manufacturer (e.g. "samsung", "xiaomi", "vivo")
  static Future<String> getDeviceManufacturer() async {
    if (!Platform.isAndroid) return 'Unknown';
    try {
      final String? result = await _channel.invokeMethod<String>('getDeviceManufacturer');
      return (result ?? 'Unknown').trim();
    } catch (_) {
      return 'Unknown';
    }
  }

  /// Get precise GPS/Network location directly from Android LocationManager
  static Future<Map<String, double>?> getDeviceLocation() async {
    if (!Platform.isAndroid) return null;
    try {
      final dynamic raw = await _channel.invokeMethod('getDeviceLocation');
      if (raw is Map) {
        final lat = (raw['latitude'] as num?)?.toDouble();
        final lng = (raw['longitude'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          return {'latitude': lat, 'longitude': lng};
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Request runtime location permission on Android
  static Future<bool> requestLocationPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final bool? result = await _channel.invokeMethod<bool>('requestLocationPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Show clean popup to guide user for battery optimization
  static void showBatteryOptimizationDialog({
    required BuildContext context,
    VoidCallback? onDone,
    VoidCallback? onAllowStarted,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.kPrimary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.battery_charging_full_rounded,
                color: AppColors.kPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Background Reliability',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'To ensure Smart Silent triggers accurately during prayer times and meetings when your screen is locked, please allow unrestricted background activity.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF475569), height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              'Select "Don\'t optimize" or "Allow" in the next screen.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.kPrimary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              onDone?.call();
            },
            child: const Text('Later', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.kPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              onAllowStarted?.call();
              await requestIgnoreBatteryOptimizations();
              if (onAllowStarted == null) {
                onDone?.call();
              }
            },
            child: const Text('Allow Unrestricted', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Checks DND, Exact Alarms, and Notification permissions when saving schedules.
  /// If any is missing, shows a concise one-tap prompt so silent & reminders work reliably.
  static Future<void> ensureRequiredPermissionsOrPrompt(
    BuildContext context, {
    bool includeNotification = true,
  }) async {
    if (!Platform.isAndroid) return;

    bool dnd = (await PermissionHandler.permissionsGranted) ?? false;
    if (!dnd) dnd = await hasDndPermission();
    final bool exact = await canScheduleExactAlarms();
    final bool notif = includeNotification ? await hasNotificationPermission() : true;

    if (dnd && exact && notif) return;
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.kSecondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.kPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Permissions Needed',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.kTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Schedule is saved, but allow these so auto-silent & reminders trigger on time:',
                  style: TextStyle(fontSize: 12.5, color: AppColors.kSubText, height: 1.35),
                ),
                const SizedBox(height: 12),
                if (!dnd)
                  _buildMissingPermTile(
                    icon: Icons.do_not_disturb_on_rounded,
                    title: 'Do Not Disturb Access',
                    subtitle: 'Required to silence phone',
                    onTap: () async {
                      Navigator.pop(dialogCtx);
                      await openDndSettings();
                    },
                  ),
                if (!exact)
                  _buildMissingPermTile(
                    icon: Icons.alarm_on_rounded,
                    title: 'Alarms & Reminders',
                    subtitle: 'Required for exact prayer timing',
                    onTap: () async {
                      Navigator.pop(dialogCtx);
                      await requestScheduleExactAlarm();
                    },
                  ),
                if (!notif)
                  _buildMissingPermTile(
                    icon: Icons.notifications_active_rounded,
                    title: 'Notifications',
                    subtitle: 'For 2-min pre-prayer reminders',
                    onTap: () async {
                      final ok = await requestNotificationPermission();
                      if (ok && ctx.mounted) {
                        setDialogState(() {});
                        Navigator.pop(dialogCtx);
                      }
                    },
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Later', style: TextStyle(color: AppColors.kSubText)),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _buildMissingPermTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.kbg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.kBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: AppColors.kPrimary, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.kTextColor,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: AppColors.kSubText),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.kPrimary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Allow',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
