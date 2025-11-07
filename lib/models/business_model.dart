import 'package:cloud_firestore/cloud_firestore.dart';

// --- Sub-modelo para los horarios ---
class ScheduleDay {
  final bool isOpen;
  final String open;  // "HH:mm"
  final String close; // "HH:mm"

  ScheduleDay({this.isOpen = false, this.open = "09:00", this.close = "18:00"});

  Map<String, dynamic> toJson() => {'isOpen': isOpen, 'open': open, 'close': close};

  factory ScheduleDay.fromMap(Map<String, dynamic> map) {
    return ScheduleDay(
      isOpen: map['isOpen'] ?? false,
      open: map['open'] ?? "09:00",
      close: map['close'] ?? "18:00",
    );
  }
}
// --- Fin Sub-modelo ---

class BusinessModel {
  // --- USAMOS 'id' PARA EL ID DEL DOCUMENTO ---
  final String id; 
  final String authUid;
  final String name;
  final String description;
  final String businessType;
  final GeoPoint location;
  final List<String> imageUrls;
  final bool isVisible;
  final bool isPrivileged;
  final double averageRating;
  final bool isTemporarilyClosed;
  final Map<String, ScheduleDay> schedule;

  BusinessModel({
    required this.id,
    required this.authUid,
    required this.name,
    this.description = '',
    required this.businessType,
    required this.location,
    this.imageUrls = const [],
    this.isVisible = true,
    this.isPrivileged = false,
    this.averageRating = 0.0,
    this.isTemporarilyClosed = false,
    Map<String, ScheduleDay>? schedule,
  }) : schedule = schedule ?? defaultSchedule(); // Asignar horario por defecto

  static Map<String, ScheduleDay> defaultSchedule() {
    const days = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];
    return { for (var day in days) day: ScheduleDay() };
  }

  factory BusinessModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Lógica para deserializar el horario
    Map<String, ScheduleDay> scheduleMap = defaultSchedule();
    if (data['schedule'] != null) {
      final scheduleData = data['schedule'] as Map<String, dynamic>;
      scheduleMap = scheduleData.map((key, value) {
        return MapEntry(key, ScheduleDay.fromMap(value as Map<String, dynamic>));
      });
    }

    return BusinessModel(
      // --- USAMOS doc.id ---
      id: doc.id, 
      authUid: data['authUid'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      businessType: data['businessType'] ?? '',
      location: data['location'] ?? const GeoPoint(0, 0),
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      isVisible: data['isVisible'] ?? true,
      isPrivileged: data['isPrivileged'] ?? false,
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      isTemporarilyClosed: data['isTemporarilyClosed'] ?? false,
      schedule: scheduleMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'authUid': authUid,
      'name': name,
      'description': description,
      'businessType': businessType,
      'location': location,
      'imageUrls': imageUrls,
      'isVisible': isVisible,
      'isPrivileged': isPrivileged,
      'averageRating': averageRating,
      'isTemporarilyClosed': isTemporarilyClosed,
      'schedule': schedule.map((key, value) => MapEntry(key, value.toJson())),
    };
  }
}