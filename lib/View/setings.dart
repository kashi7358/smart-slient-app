import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_silent/Boxes/boxes.dart';
import 'package:smart_silent/Provider/count_provider.dart';
import 'package:smart_silent/Utils/device_compatibility_helper.dart';
import 'package:smart_silent/Utils/meeting_alarm_helper.dart';
import 'package:smart_silent/Utils/prayer_alarm_helper.dart';
import 'package:smart_silent/View/create_nemaz.dart';
import 'package:smart_silent/View/help.dart';
import 'package:smart_silent/View/on_bording.dart';
import 'package:smart_silent/View/privacy_policy.dart';
import 'package:smart_silent/constants.dart';
import 'package:smart_silent/models/nemaz_model.dart';
import 'package:smart_silent/models/repeated_model.dart';
import 'package:smart_silent/models/schedule_model.dart';
import 'package:sound_mode/permission_handler.dart';
import 'package:sound_mode/sound_mode.dart';
import 'package:sound_mode/utils/ringer_mode_statuses.dart';
import 'package:url_launcher/url_launcher.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> with WidgetsBindingObserver {
  bool _isDndGranted = false;
  bool _isBatteryOptimizedIgnored = false;
  bool _canExactAlarms = true;
  bool _isNotifGranted = true;
  String _deviceManufacturer = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAllPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAllPermissions();
    }
  }

  Future<void> _checkAllPermissions() async {
    try {
      bool dnd = false;
      try {
        dnd = (await PermissionHandler.permissionsGranted) ?? false;
      } catch (_) {}
      if (!dnd) {
        dnd = await DeviceCompatibilityHelper.hasDndPermission();
      }
      final battery = await DeviceCompatibilityHelper.isIgnoringBatteryOptimizations();
      final exact = await DeviceCompatibilityHelper.canScheduleExactAlarms();
      final notif = await DeviceCompatibilityHelper.hasNotificationPermission();
      final manufacturer = await DeviceCompatibilityHelper.getDeviceManufacturer();
      if (mounted) {
        setState(() {
          _isDndGranted = dnd;
          _isBatteryOptimizedIgnored = battery;
          _canExactAlarms = exact;
          _isNotifGranted = notif;
          _deviceManufacturer = manufacturer;
        });
      }
    } catch (_) {}
  }

  void _showResetConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_sweep_rounded, color: Color(0xFFEF4444), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Reset All Data?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'This will cancel all active silent alarms, clear saved prayer times and meeting schedules, and reset preferences to default. This action cannot be undone.',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _performReset();
            },
            child: const Text('Reset Everything', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _performReset() async {
    try {
      // 1. Cancel all active system alarms in Android OS
      await PrayerAlarmHelper.cancelAllPrayers();
      await MeetingAlarmHelper.cancelAllMeetings();
      try {
        await SoundMode.setSoundMode(RingerModeStatus.normal);
      } catch (_) {}

      // 2. Clear all Hive database boxes
      final box = await Hive.openBox<ScheduleModel>('schedules');
      await box.clear();
      final box2 = await Hive.openBox<RepeatedModel>('daily');
      await box2.clear();
      final box3 = await Hive.openBox<NemazModel>('nemaz');
      await box3.clear();

      // 3. Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('showHome');
      await prefs.remove('prayer_alarms_enabled');
      await prefs.remove('prayer_vibrate_mode');

      if (mounted) {
        Provider.of<CountProvider>(context, listen: false).updateHasData(false);
        Fluttertoast.showToast(msg: "All data & alarms reset successfully!");
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const OnBordingScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Reset failed: $e");
    }
  }


  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.kbg,
        appBar: AppBar(
          backgroundColor: AppColors.kbg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 1.5,
              shadowColor: AppColors.kPrimary.withOpacity(0.12),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const Center(
                  child: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.kTextColor, size: 17),
                ),
              ),
            ),
          ),
          title: const Text(
            'Settings',
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.bold,
              color: AppColors.kTextColor,
              letterSpacing: -0.3,
            ),
          ),
          centerTitle: true,
        ),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            // Compact Executive Status Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.kPrimaryDark, AppColors.kPrimary, AppColors.kPrimaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.kPrimary.withOpacity(0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.notifications_active_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF4ADE80),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Smart Silent Active',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Auto-silencing during prayers & schedules',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.88),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Section 1: SYSTEM PERMISSIONS & COMPATIBILITY
            _buildSectionHeader('SYSTEM PERMISSIONS'),
            _buildGroupedCard(
              children: [
                _buildSettingTile(
                  icon: Icons.do_not_disturb_on_rounded,
                  iconColor: AppColors.kPrimary,
                  iconBgColor: AppColors.kSecondary,
                  title: 'Do Not Disturb Access',
                  subtitle: _isDndGranted
                      ? 'Active for automated sound switching'
                      : 'Required for silent & vibrate profiles',
                  trailingWidget: _buildStatusPill(_isDndGranted),
                  onTap: () async {
                    await DeviceCompatibilityHelper.openDndSettings();
                    await Future.delayed(const Duration(milliseconds: 500));
                    _checkAllPermissions();
                  },
                ),
                _buildSettingTile(
                  icon: Icons.battery_charging_full_rounded,
                  iconColor: const Color(0xFF10B981),
                  iconBgColor: const Color(0xFFD1FAE5),
                  title: 'Battery Optimization',
                  subtitle: _isBatteryOptimizedIgnored
                      ? 'Unrestricted background enabled'
                      : 'Allow unrestricted battery for alarms',
                  trailingWidget: _buildStatusPill(_isBatteryOptimizedIgnored),
                  onTap: () async {
                    await DeviceCompatibilityHelper.requestIgnoreBatteryOptimizations();
                    await Future.delayed(const Duration(milliseconds: 500));
                    _checkAllPermissions();
                  },
                ),
                if (!_canExactAlarms)
                  _buildSettingTile(
                    icon: Icons.alarm_on_rounded,
                    iconColor: AppColors.kPrimaryLight,
                    iconBgColor: AppColors.kSecondary,
                    title: 'Exact Alarms Permission',
                    subtitle: 'Needed so schedules fire right on time',
                    trailingWidget: _buildStatusPill(false),
                    onTap: () async {
                      await DeviceCompatibilityHelper.requestScheduleExactAlarm();
                      await Future.delayed(const Duration(milliseconds: 500));
                      _checkAllPermissions();
                    },
                  ),
                _buildSettingTile(
                  icon: Icons.notifications_active_rounded,
                  iconColor: const Color(0xFF7C3AED),
                  iconBgColor: const Color(0xFFEDE9FE),
                  title: 'Prayer Notifications',
                  subtitle: _isNotifGranted
                      ? '2-minute pre-prayer reminders enabled'
                      : 'Allow notifications for prayer reminders',
                  trailingWidget: _buildStatusPill(_isNotifGranted),
                  onTap: () async {
                    await DeviceCompatibilityHelper.requestNotificationPermission();
                    await Future.delayed(const Duration(milliseconds: 500));
                    _checkAllPermissions();
                  },
                ),
                if (_deviceManufacturer.isNotEmpty &&
                    _deviceManufacturer.toLowerCase() != 'unknown' &&
                    !_deviceManufacturer.toLowerCase().contains('unknown'))
                  _buildSettingTile(
                    icon: Icons.phonelink_setup_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    iconBgColor: const Color(0xFFFEF3C7),
                    title: '$_deviceManufacturer Background',
                    subtitle: 'Allow Auto-Start to keep alarms alive',
                    trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF94A3B8)),
                    onTap: () async {
                      await DeviceCompatibilityHelper.openAutoStartSettings();
                    },
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Section 2: QUICK SHORTCUTS
            _buildSectionHeader('PREFERENCES & SUPPORT'),
            _buildGroupedCard(
              children: [
                _buildSettingTile(
                  icon: Icons.mosque_rounded,
                  iconColor: AppColors.kPrimary,
                  iconBgColor: AppColors.kSecondary,
                  title: 'Prayer Timings',
                  subtitle: 'Fajr, Zuhr, Asr, Maghrib & Isha windows',
                  trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF94A3B8)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const CreateNemaz()),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.help_outline_rounded,
                  iconColor: AppColors.kPrimaryLight,
                  iconBgColor: AppColors.kSecondary,
                  title: 'Help & User Guide',
                  subtitle: 'Setup tips and troubleshooting',
                  trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF94A3B8)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Help()),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Section 3: DATA & PRIVACY
            _buildSectionHeader('DATA & PRIVACY'),
            _buildGroupedCard(
              children: [
                _buildSettingTile(
                  icon: Icons.privacy_tip_outlined,
                  iconColor: const Color(0xFF059669),
                  iconBgColor: const Color(0xFFD1FAE5),
                  title: 'Privacy Policy',
                  subtitle: 'Offline storage & data protection',
                  trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF94A3B8)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.restart_alt_rounded,
                  iconColor: const Color(0xFFEF4444),
                  iconBgColor: const Color(0xFFFEE2E2),
                  title: 'Reset App Data',
                  subtitle: 'Cancel all alarms and restore defaults',
                  trailingWidget: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFFEF4444)),
                  onTap: () => _showResetConfirmation(context),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Clean Footer
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.kSecondary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Smart Silent • v1.0.8',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.kPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Crafted for peaceful prayer and focused moments',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 7),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF94A3B8),
          letterSpacing: 0.75,
        ),
      ),
    );
  }

  Widget _buildGroupedCard({required List<Widget> children}) {
    final List<Widget> divided = [];
    for (int i = 0; i < children.length; i++) {
      divided.add(children[i]);
      if (i < children.length - 1) {
        divided.add(
          const Divider(
            height: 1,
            thickness: 1,
            indent: 60,
            color: AppColors.kBorder,
          ),
        );
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.kBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: divided,
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool isGranted) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isGranted ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGranted ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            size: 12.5,
            color: isGranted ? const Color(0xFF16A34A) : const Color(0xFFD97706),
          ),
          const SizedBox(width: 4),
          Text(
            isGranted ? 'Allowed' : 'Configure',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isGranted ? const Color(0xFF16A34A) : const Color(0xFFD97706),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    Widget? trailingWidget,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(icon, color: iconColor, size: 19),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.kTextColor,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.kSubText,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingWidget != null) ...[
                const SizedBox(width: 8),
                trailingWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
