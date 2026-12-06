// Access to the Android image picker, camera and offline task reminders.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/common/localized.dart';
import 'garden_snapshot.dart';

const gardenDevice = MethodChannel('pl.pipplot/garden');

Future<Uint8List?> pickJournalPhoto({required bool camera}) =>
    gardenDevice.invokeMethod<Uint8List>(camera ? 'camera' : 'photo');

Future<bool> requestReminderPermission() async =>
    await gardenDevice.invokeMethod<bool>('notificationPermission') ?? false;

Future<int?> takeReminderLaunch() async {
  if (!Platform.isAndroid) return null;
  try {
    return await gardenDevice.invokeMethod<int>('reminderLaunch');
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

Future<void> syncTaskReminders(
  BuildContext context,
  GardenSnapshot snapshot,
) async {
  if (!Platform.isAndroid) return;
  final strings = context.t;
  try {
    await gardenDevice.invokeMethod<void>('reminders', {
      'channel': strings.reminderChannel,
      'tasks': [
        for (final task in snapshot.tasks)
          if (task.completedDay == null && task.reminderMinute != null)
            {
              'id': task.id,
              'day': task.day,
              'minute': task.reminderMinute,
              'title': workKindLabel(task.kind, strings),
              'body': [
                snapshot.bed(task.bedId)!.name,
                if (task.note.isNotEmpty) task.note,
              ].join(' · '),
            },
      ],
    });
  } on PlatformException {
    if (context.mounted &&
        snapshot.tasks.any(
          (task) => task.completedDay == null && task.reminderMinute != null,
        )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.reminderError)));
    }
  } on MissingPluginException {
    return;
  }
}
