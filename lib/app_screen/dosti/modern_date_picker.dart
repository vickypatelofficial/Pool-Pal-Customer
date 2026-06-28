import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:poolpal/utills/app_fonts.dart';

/// Single-date picker dialog — returns a [DateTime] via [Navigator.pop].
/// Adapted from the driver app's ModernDatePicker (no GetX dependency).
class DostiDatePicker extends StatefulWidget {
  final DateTime? initialDate;
  final DateTime? firstDay;
  final DateTime? lastDay;
  final Color accentColor;
  final String title;

  const DostiDatePicker({
    super.key,
    this.initialDate,
    this.firstDay,
    this.lastDay,
    required this.accentColor,
    this.title = 'Select Date',
  });

  @override
  State<DostiDatePicker> createState() => _DostiDatePickerState();
}

class _DostiDatePickerState extends State<DostiDatePicker> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  bool _showYearPicker = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDate;
    _focusedDay = widget.initialDate ?? DateTime.now();
  }

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  String _preview(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final d = date.day;
    final suffix = (d >= 11 && d <= 13)
        ? 'th'
        : switch (d % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
    return '$d$suffix ${months[date.month - 1]} ${date.year}';
  }

  Widget _yearPicker(
      DateTime firstDay, DateTime lastDay, Color textPrimary, Color textSec) {
    final years = List.generate(
        lastDay.year - firstDay.year + 1, (i) => lastDay.year - i);
    return SizedBox(
      height: 280,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.calendar_today_rounded, color: textSec, size: 16),
                const SizedBox(width: 8),
                Text('Select Year',
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textSec)),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _showYearPicker = false),
                  child: Icon(Icons.keyboard_arrow_up_rounded,
                      color: textSec, size: 22),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.6,
              ),
              itemCount: years.length,
              itemBuilder: (_, i) {
                final y = years[i];
                final sel = y == _focusedDay.year;
                return GestureDetector(
                  onTap: () => setState(() {
                    _focusedDay = DateTime(y, _focusedDay.month, 1);
                    _showYearPicker = false;
                  }),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel
                          ? widget.accentColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: sel
                          ? null
                          : Border.all(
                              color: textSec.withOpacity(0.15)),
                    ),
                    child: Text('$y',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 14,
                            fontWeight: sel
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: sel ? Colors.black : textPrimary)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark;
    final cardColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textSec = isDark ? Colors.white60 : const Color(0xFF757575);

    final firstDay = widget.firstDay ?? DateTime.now();
    final lastDay =
        widget.lastDay ?? DateTime.now().add(const Duration(days: 365));

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withOpacity(isDark ? 0.5 : 0.15),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    widget.accentColor.withOpacity(0.15),
                    widget.accentColor.withOpacity(0.05),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.calendar_month_rounded,
                        color: widget.accentColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                                letterSpacing: -0.5)),
                        const SizedBox(height: 4),
                        Text(
                          _selectedDay != null
                              ? _preview(_selectedDay!)
                              : 'Tap a date to select',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textSec,
                              letterSpacing: -0.2),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded,
                        color: textSec, size: 24),
                  ),
                ],
              ),
            ),

            // Calendar / year grid
            if (_showYearPicker)
              _yearPicker(firstDay, lastDay, textPrimary, textSec)
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: TableCalendar(
                  firstDay: firstDay,
                  lastDay: lastDay,
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
                  onDaySelected: (sel, foc) => setState(() {
                    _selectedDay = sel;
                    _focusedDay = foc;
                  }),
                  onPageChanged: (foc) => _focusedDay = foc,
                  calendarStyle: CalendarStyle(
                    outsideDaysVisible: false,
                    defaultTextStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary),
                    weekendTextStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary),
                    todayDecoration: BoxDecoration(
                      color: widget.accentColor.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: widget.accentColor, width: 2),
                    ),
                    todayTextStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: textPrimary),
                    selectedDecoration: BoxDecoration(
                        color: widget.accentColor,
                        shape: BoxShape.circle),
                    selectedTextStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.black),
                    disabledTextStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: textSec.withOpacity(0.3)),
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    leftChevronIcon: Icon(
                        Icons.chevron_left_rounded,
                        color: textPrimary,
                        size: 28),
                    rightChevronIcon: Icon(
                        Icons.chevron_right_rounded,
                        color: textPrimary,
                        size: 28),
                    headerPadding:
                        const EdgeInsets.symmetric(vertical: 8),
                  ),
                  calendarBuilders: CalendarBuilders(
                    headerTitleBuilder: (ctx, day) {
                      const months = [
                        'January', 'February', 'March', 'April',
                        'May', 'June', 'July', 'August', 'September',
                        'October', 'November', 'December',
                      ];
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _showYearPicker = true),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${months[day.month - 1]} ${day.year}',
                              style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                  letterSpacing: -0.3),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.arrow_drop_down_rounded,
                                color: textPrimary, size: 22),
                          ],
                        ),
                      );
                    },
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textSec,
                        letterSpacing: 0.5),
                    weekendStyle: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textSec,
                        letterSpacing: 0.5),
                  ),
                ),
              ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _selectedDay = null),
                      style: TextButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: textSec.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Clear',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textSec,
                              letterSpacing: -0.3)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _selectedDay != null
                          ? () {
                              FocusScope.of(context).unfocus();
                              Navigator.of(context).pop(_selectedDay);
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: widget.accentColor,
                        disabledBackgroundColor:
                            textSec.withOpacity(0.2),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded,
                              color: _selectedDay != null
                                  ? Colors.black
                                  : textSec,
                              size: 20),
                          const SizedBox(width: 8),
                          Text('Confirm',
                              style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _selectedDay != null
                                      ? Colors.black
                                      : textSec,
                                  letterSpacing: -0.3)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
