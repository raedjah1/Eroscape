import 'package:flutter/foundation.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/models/event.dart';

class EventProvider with ChangeNotifier {
  final EventService eventService;

  EventProvider(this.eventService);

  List<Event> _events = [];
  List<Event> _recommendedEvents = [];
  List<Event> _upcomingEvents = [];
  Event? _nextHourEvent;
  final Map<int, List<Event>> _creatorEvents = {};
  bool _isLoading = false;
  final Map<String, List<Event>> _dailyEvents = {};
  final Map<String, Set<int>> _monthlyEventDays = {};  // Store days with events for each month

  List<Event> get events => _events;
  List<Event> get recommendedEvents => _recommendedEvents;
  List<Event> get upcomingEvents => _upcomingEvents;
  Event? get nextHourEvent => _nextHourEvent;
  bool get isLoading => _isLoading;

  // Get days with events for a specific month
  Set<int> getEventDaysForMonth(int year, int month) {
    final key = '$year-$month';
    return _monthlyEventDays[key] ?? {};
  }

  void _setLoading(bool value) {
    _isLoading = value;
    //notifyListeners();
  }

  Future<void> toggleReminder(Event event, int userId) async {
    try {
      final response =
          await eventService.addOrRemoveFromRemindMe(event.pk);

      if (response['success'] == true) {
        // Toggle the isReminded status
        event.isInRemindMeList = !(event.isInRemindMeList);

        // Update the remindMeCount if available
        if (event.remindMeCount != null) {
          event.remindMeCount = event.isInRemindMeList == true
              ? (event.remindMeCount! + 1)
              : (event.remindMeCount! - 1);
        }

        notifyListeners();
      } else {
        // Handle error
        print('Error toggling reminder: ${response['message']}');
      }
    } catch (e) {
      // Handle exception
      print('Exception while toggling reminder: $e');
    }
  }

  Future<List<Event>> searchEvents(String query) async {
    try {
      final result = await eventService.searchEvents(query);
      if (!result.containsKey('error')) {
        return (result['results'] as List).map((e) => Event.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      print('Error searching events: $e');
      return [];
    }
  }

  Future<void> fetchEvents() async {
    _setLoading(true);
    final result = await eventService.getEvents();
    if (!result.containsKey('error')) {
      _events = (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  Future<bool> createEvent(
      String title,
      String description,
      List<String> interests,
      DateTime startTime,
      String thumbnailPath,
      List<String> invitedCreatorIds,
      String cameraType,
      String quality,
      String stereoMapping,
      String aspectRatio) async {
    _setLoading(true);
    
    try {
      // Basic validation
      if (thumbnailPath.isEmpty) {
        throw Exception('Thumbnail is required');
      }

      final result = await eventService.createEvent(
        title,
        description,
        interests,
        startTime,
        thumbnailPath,
        invitedCreatorIds,
        cameraType,
        quality,
        stereoMapping,
        aspectRatio
      );

      if (result.containsKey('error') && result['error'] == true) {
        // Handle specific error cases
        print('Error creating event: ${result['message']}');
        _setLoading(false);
        return false;
      }

      // Success case
      if (result.containsKey('data')) {
        _events.add(Event.fromJson(result['data']));
        notifyListeners();
        _setLoading(false);
        return true;
      }

      _setLoading(false);
      return false;
    } catch (e) {
      print('Exception while creating event: $e');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> editEvent(int eventId, Map<String, dynamic> updatedData) async {
    _setLoading(true);
    final result = await eventService.editEvent(eventId, updatedData);
    _setLoading(false);
    if (!result.containsKey('error')) {
      final index = _events.indexWhere((e) => e.pk == eventId);
      if (index != -1) {
        _events[index] = Event.fromJson(result['data']);
        notifyListeners();
      }
      return true;
    }
    return false;
  }

  Future<bool> deleteEvent(int eventId) async {
    _setLoading(true);
    final result = await eventService.deleteEvent(eventId);
    _setLoading(false);
    
    if (!result.containsKey('error')) {
      // Find and remove the event from all collections
      for (var dateEvents in _dailyEvents.values) {
        dateEvents.removeWhere((event) => event.pk == eventId);
      }
      
      // Update monthly event days
      for (var monthKey in _monthlyEventDays.keys) {
        final monthEvents = _dailyEvents.entries
            .where((entry) => entry.key.startsWith(monthKey))
            .expand((entry) => entry.value)
            .toList();
            
        _monthlyEventDays[monthKey] = monthEvents.map((event) => event.startTime.toLocal().day).toSet();
      }
      
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<Map<String, dynamic>> activateEventLivestream(int eventId) async {
    _setLoading(true);
    final result = await eventService.activateEventLivestream(eventId);
    _setLoading(false);
    return result;
  }

  Future<void> fetchEventsByCreator(int creatorId) async {
    _setLoading(true);
    final result = await eventService.getEventsByCreator(creatorId);
    if (!result.containsKey('error')) {
      _creatorEvents[creatorId] =
          (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  List<Event> getEventsByCreator(int creatorId) {
    return _creatorEvents[creatorId] ?? [];
  }

  Future<void> fetchUpcomingEventsByInterests(List<String> interests) async {
    _setLoading(true);
    final result = await eventService.getUpcomingEventsByInterests(interests);
    if (!result.containsKey('error')) {
      _upcomingEvents =
          (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  Future<void> fetchEventsFromSubscriptions() async {
    _setLoading(true);
    final result = await eventService.getEventsFromSubscriptions();
    if (!result.containsKey('error')) {
      _events = (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  Future<void> fetchRecommendedEvents() async {
    _setLoading(true);
    final result = await eventService.getRecommendedEvents();
    if (!result.containsKey('error')) {
      _recommendedEvents =
          (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  Future<void> fetchUpcomingEvents() async {
    _setLoading(true);
    final result = await eventService.getUpcomingEvents();
    if (!result.containsKey('error')) {
      _upcomingEvents =
          (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      notifyListeners();
    }
    _setLoading(false);
  }

  void _updateEventInLists(int eventId, Event Function(Event) updateFunction) {
    void updateInList(List<Event> list) {
      final index = list.indexWhere((e) => e.pk == eventId);
      if (index != -1) {
        list[index] = updateFunction(list[index]);
      }
    }

    updateInList(_events);
    updateInList(_recommendedEvents);
    updateInList(_upcomingEvents);
    _creatorEvents.values.forEach(updateInList);

    notifyListeners();
  }

  Future<void> fetchNextHourEvent() async {
    _setLoading(true);
    final result = await eventService.getNextHourEvent();
    if (!result.containsKey('error') && result['data'] != null) {
      _nextHourEvent = Event.fromJson(result['data']);
      notifyListeners();
    } else {
      _nextHourEvent = null;
    }
    _setLoading(false);
  }

  // Method to manually trigger a refresh of all data
  Future<void> refreshAllData() async {
    _setLoading(true);
    await Future.wait([
      fetchEvents(),
      fetchRecommendedEvents(),
      fetchUpcomingEvents(),
      fetchNextHourEvent(),
    ]);
    _setLoading(false);
  }

  Future<bool> addRemindEvent(int eventId) async {
    _setLoading(true);
    final result = await eventService.addRemindEvent(eventId);
    _setLoading(false);
    
    if (!result.containsKey('error')) {
      // Update event status or handle successful join
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<List<Event>> fetchCreatorEventsByDay(int creatorId, DateTime date) async {
    _setLoading(true);
    final result = await eventService.getCreatorEventsByDay(creatorId, date);
    _setLoading(false);

    if (!result.containsKey('error')) {
      final events = (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      final dateKey = "${date.year}-${date.month}-${date.day}";
      _dailyEvents[dateKey] = events;
      notifyListeners();
      return events;
    }
    return [];
  }

  List<Event> getEventsForDay(DateTime date) {
    final dateKey = "${date.year}-${date.month}-${date.day}";
    return _dailyEvents[dateKey] ?? [];
  }

  Future<void> fetchCreatorEventsByMonth(int creatorId, int year, int month) async {
    _setLoading(true);
    print('Fetching events for month: $year-$month');
    
    final result = await eventService.getCreatorEventsByMonth(creatorId, year, month);
    _setLoading(false);

    if (!result.containsKey('error')) {
      // Clear previous data for this month
      final monthKey = '$year-$month';
      _monthlyEventDays.remove(monthKey);
      
      // Parse events from the response data field
      final events = (result['data'] as List).map((e) => Event.fromJson(e)).toList();
      print('Fetched ${events.length} events for month $monthKey');
      
      // Store days with events
      final eventDays = events.map((event) => event.startTime.toLocal().day).toSet();
      _monthlyEventDays[monthKey] = eventDays;
      print('Days with events for $monthKey: ${eventDays.toList()..sort()}');
      
      // Clear and update daily events for this month
      final monthStart = DateTime(year, month, 1);
      final monthEnd = DateTime(year, month + 1, 0);
      for (var date = monthStart; date.isBefore(monthEnd); date = date.add(const Duration(days: 1))) {
        final dateKey = "${date.year}-${date.month}-${date.day}";
        _dailyEvents.remove(dateKey);
      }
      
      // Store new events by day
      for (var event in events) {
        final localDate = event.startTime.toLocal();
        final dateKey = "${localDate.year}-${localDate.month}-${localDate.day}";
        if (!_dailyEvents.containsKey(dateKey)) {
          _dailyEvents[dateKey] = [];
        }
        _dailyEvents[dateKey]!.add(event);
      }
      
      notifyListeners();
    } else {
      print('Error fetching events for month $year-$month: ${result['message']}');
    }
  }
}
