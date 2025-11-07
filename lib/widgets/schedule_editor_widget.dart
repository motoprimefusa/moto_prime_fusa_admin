import 'package:flutter/material.dart';
// --- IMPORT CORREGIDO ---
import 'package:moto_prime_fusa_admin/models/business_model.dart';

class ScheduleEditorWidget extends StatefulWidget {
  final Map<String, ScheduleDay> initialSchedule;
  final Function(Map<String, ScheduleDay>) onScheduleChanged;

  const ScheduleEditorWidget({
    super.key,
    required this.initialSchedule,
    required this.onScheduleChanged,
  });

  @override
  State<ScheduleEditorWidget> createState() => _ScheduleEditorWidgetState();
}

class _ScheduleEditorWidgetState extends State<ScheduleEditorWidget> {
  late Map<String, ScheduleDay> _schedule;
  final List<String> _daysOfWeek = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];

  @override
  void initState() {
    super.initState();
    _schedule = Map<String, ScheduleDay>.from(widget.initialSchedule);
  }

  Future<void> _pickTime(BuildContext context, String day, bool isOpeningTime) async {
    final currentDay = _schedule[day]!;
    final initialTimeStr = isOpeningTime ? currentDay.open : currentDay.close;
    final initialTime = TimeOfDay(
      hour: int.parse(initialTimeStr.split(':')[0]),
      minute: int.parse(initialTimeStr.split(':')[1]),
    );

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );

    if (pickedTime != null) {
      final formattedTime = "${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}";
      setState(() {
        if (isOpeningTime) {
          _schedule[day] = ScheduleDay(isOpen: currentDay.isOpen, open: formattedTime, close: currentDay.close);
        } else {
          _schedule[day] = ScheduleDay(isOpen: currentDay.isOpen, open: currentDay.open, close: formattedTime);
        }
      });
      widget.onScheduleChanged(_schedule);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _daysOfWeek.map((day) {
        final daySchedule = _schedule[day]!;
        final isEnabled = daySchedule.isOpen;

        return Row(
          children: [
            Checkbox(
              value: isEnabled,
              onChanged: (bool? value) {
                setState(() {
                  _schedule[day] = ScheduleDay(isOpen: value ?? false, open: daySchedule.open, close: daySchedule.close);
                });
                widget.onScheduleChanged(_schedule);
              },
            ),
            Expanded(
              flex: 1,
              child: Text(
                day.substring(0, 1).toUpperCase() + day.substring(1),
                style: TextStyle(fontWeight: FontWeight.bold, color: isEnabled ? Colors.black : Colors.grey),
              ),
            ),
            Text("Abre:", style: TextStyle(color: isEnabled ? Colors.black : Colors.grey)),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: isEnabled ? () => _pickTime(context, day, true) : null,
              child: Text(daySchedule.open),
            ),
            const SizedBox(width: 16),
            Text("Cierra:", style: TextStyle(color: isEnabled ? Colors.black : Colors.grey)),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: isEnabled ? () => _pickTime(context, day, false) : null,
              child: Text(daySchedule.close),
            ),
            const SizedBox(width: 8),
          ],
        );
      }).toList(),
    );
  }
}