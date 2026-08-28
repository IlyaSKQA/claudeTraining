import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

String formatDate(DateTime? value, {String label = 'Дата'}) =>
    value == null ? '$label не найдена' : _dateFormat.format(value.toLocal());

String formatDuration(int? milliseconds) {
  if (milliseconds == null) return 'Время прогона не найдено';
  final totalSeconds = (milliseconds / 1000).round();
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return minutes > 0 ? '$minutes мин $seconds с' : '$seconds с';
}

/// Возвращает значение либо сообщение «<элемент> не найден».
String valueOrNotFound(String? value, String element) =>
    (value == null || value.isEmpty) ? '$element не найден' : value;

/// Серое пояснение для пустых списков и ячеек.
class EmptyHint extends StatelessWidget {
  const EmptyHint(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          message,
          style: TextStyle(
            fontStyle: FontStyle.italic,
            color: Theme.of(context).hintColor,
          ),
        ),
      );
}

/// Кликабельный текст для перехода между экранами.
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
        ),
      );
}

/// Подпись «Название: значение» для карточек.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 180,
              child: Text(
                '$label:',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
}
