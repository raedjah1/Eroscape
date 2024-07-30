import 'package:flutter/material.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/models/event.dart';

class EventProvider with ChangeNotifier {
  final EventService apiService;

  EventProvider(this.apiService);

  Future<void> toggleReminder(Event event, int userId) async {
    final response = await apiService.addOrRemoveFromRemindMe(userId, event.pk);
    if (!response.containsKey('error')) {
      if (event.remind_me_list!.contains(userId)) {
        event.remind_me_list!.remove(userId);
      } else {
        event.remind_me_list!.add(userId);
      }
      notifyListeners();
    } else {
      // Handle error
    }
  }
}
