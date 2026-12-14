import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:imis/constant/constant.dart';
import 'package:imis/utils/ph_holidays.dart';
import 'package:intl/intl.dart';

Future<DateTime?> showHolidayDatePicker({
  required BuildContext context,
  DateTime? initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _HolidayDatePicker(initialDate: initialDate),
  );
}

class _HolidayDatePicker extends StatefulWidget {
  final DateTime? initialDate;
  const _HolidayDatePicker({this.initialDate});

  @override
  State<_HolidayDatePicker> createState() => _HolidayDatePickerState();
}

class _HolidayDatePickerState extends State<_HolidayDatePicker> {
  static const _holidayColor = Color(0xFFD32F2F);
  static final _lastDate = DateTime(2100, 12, 31);

  late final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _month;
  DateTime? _selected;

  bool _enabled(DateTime d) =>
      !d.isBefore(_today) &&
      d.isBefore(_lastDate) &&
      PhHolidays.isWorkingDay(d);

  @override
  void initState() {
    super.initState();
    final init = widget.initialDate;
    if (init != null && _enabled(DateUtils.dateOnly(init))) {
      _selected = DateUtils.dateOnly(init);
      _month = DateTime(init.year, init.month);
    } else {
      _month = DateTime(_today.year, _today.month);
    }
  }

  bool get _canPrev => DateTime(
    _month.year,
    _month.month,
  ).isAfter(DateTime(_today.year, _today.month));
  bool get _canNext => _month.year < _lastDate.year;

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  Widget _cell(DateTime d) {
    final enabled = _enabled(d);
    final name = PhHolidays.holidayName(d);
    final isHoliday = name != null;
    final selected = _selected != null && DateUtils.isSameDay(_selected, d);
    final isToday = DateUtils.isSameDay(d, _today);
    final past = d.isBefore(_today);

    Color fg;
    if (selected) {
      fg = Colors.white;
    } else if (isHoliday) {
      fg = past ? _holidayColor.withAlpha(120) : _holidayColor;
    } else if (!enabled) {
      fg = Colors.grey.shade400;
    } else {
      fg = Colors.black87;
    }

    final cell = InkWell(
      customBorder: const CircleBorder(),
      onTap: enabled ? () => setState(() => _selected = d) : null,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color:
              selected
                  ? primaryColor
                  : isHoliday
                  ? _holidayColor.withAlpha(past ? 10 : 22)
                  : null,
          border:
              isToday && !selected
                  ? Border.all(color: primaryColor, width: 1.2)
                  : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '${d.day}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight:
                    selected || isHoliday ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
            if (isHoliday)
              Positioned(
                bottom: 5,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? Colors.white : _holidayColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return isHoliday ? Tooltip(message: name, child: cell) : cell;
  }

  Widget _legend(Color c, String t, {bool ring = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ring ? null : c,
          border: ring ? Border.all(color: c, width: 1.2) : null,
        ),
      ),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(fontSize: 10, color: Colors.black54)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final first = DateTime(_month.year, _month.month, 1);
    final offset = first.weekday % 7; // Sunday-first
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final holidays = PhHolidays.holidaysInMonth(_month.year, _month.month);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select effectivity date',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _selected == null
                    ? 'No date selected'
                    : DateFormat('EEE, MMM d, y').format(_selected!),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              const Divider(height: 20),
              Row(
                children: [
                  IconButton(
                    onPressed: _canPrev ? () => _shift(-1) : null,
                    icon: const Icon(Icons.chevron_left),
                    color: primaryColor,
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormat('MMMM y').format(_month),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _canNext ? () => _shift(1) : null,
                    icon: const Icon(Icons.chevron_right),
                    color: primaryColor,
                  ),
                ],
              ),
              Row(
                children: [
                  for (final w in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                    Expanded(
                      child: Center(
                        child: Text(
                          w,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < offset; i++) const SizedBox.shrink(),
                  for (var d = 1; d <= days; d++)
                    _cell(DateTime(_month.year, _month.month, d)),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _legend(_holidayColor, 'Holiday'),
                  _legend(primaryColor, 'Today', ring: true),
                  _legend(Colors.grey.shade400, 'Not available'),
                ],
              ),
              if (holidays.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _holidayColor.withAlpha(15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final h in holidays)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Text(
                            '${DateFormat('MMM d').format(h.key)} — ${h.value}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: _holidayColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(foregroundColor: primaryColor),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed:
                        _selected == null
                            ? null
                            : () => Navigator.pop(context, _selected),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: primaryColor.withAlpha(90),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('OK'),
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
