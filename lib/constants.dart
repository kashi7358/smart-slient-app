import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppColors {
  // Brand colors extracted directly from the app logo (assets/launcher_icon.png)
  static const Color kPrimary = Color(0xFF5D3891);
  static const Color kPrimaryLight = Color(0xFF7E4EB8);
  static const Color kPrimaryDark = Color(0xFF452570);
  static const Color kPrimaryGlow = Color(0xFF9D7FC7);

  // Soft harmonious background and surface tints
  static const Color kbg = Color(0xFFF8F6FC);
  static const Color kSurface = Colors.white;
  static const Color kSecondary = Color(0xFFEDE7F6);
  static const Color kBorder = Color(0xFFE9E3F2);

  // Text colors
  static const Color kTextColor = Color(0xFF1E1B2E);
  static const Color kSubText = Color(0xFF6E657D);

  // Accent colors for functional status
  static const Color kSuccess = Color(0xFF10B981);
  static const Color kWarning = Color(0xFFF59E0B);
  static const Color kDanger = Color(0xFFEF4444);
}

/// Sleek, brand-themed Wheel Time Picker dialog used across Prayer, Meeting,
/// and One-Time schedule screens (replaces the default Material clock dialog).
Future<TimeOfDay?> showProTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = 'Select Time',
}) async {
  DateTime selected = DateTime(2026, 1, 1, initialTime.hour, initialTime.minute);

  return showDialog<TimeOfDay>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.kSecondary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Icon(Icons.schedule_rounded, color: AppColors.kPrimary, size: 19),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.kTextColor,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Smooth Royal Purple Wheel Time Picker
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.kbg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.kBorder),
                  ),
                  child: CupertinoTheme(
                    data: const CupertinoThemeData(
                      primaryColor: AppColors.kPrimary,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: AppColors.kTextColor,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      initialDateTime: selected,
                      use24hFormat: false,
                      onDateTimeChanged: (dt) {
                        selected = dt;
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Bottom Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.kBorder),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.kSubText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.kPrimary, AppColors.kPrimaryLight],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.pop(
                              ctx,
                              TimeOfDay(hour: selected.hour, minute: selected.minute),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Text(
                                  'Set Time',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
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
    },
  );
}
