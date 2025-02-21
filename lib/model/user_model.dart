
class UserAttendance {
  String id;
  String name;
  DateTime? clockInTime;
  DateTime? clockOutTime;
  bool isLate;
  bool isEarlyClockOut;
  String? absentRemark;

  UserAttendance({
    required this.id,
    required this.name,
    this.clockInTime,
    this.clockOutTime,
    this.isLate = false,
    this.isEarlyClockOut = false,
    this.absentRemark,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'clockInTime': clockInTime?.toIso8601String(),
      'clockOutTime': clockOutTime?.toIso8601String(),
      'isLate': isLate ? 1 : 0,
      'isEarlyClockOut': isEarlyClockOut ? 1 : 0,
      'absentRemark': absentRemark,
    };
  }

  factory UserAttendance.fromMap(Map<String, dynamic> map) {
    return UserAttendance(
      id: map['id'],
      name: map['name'],
      clockInTime: map['clockInTime'] != null ? DateTime.parse(map['clockInTime']) : null,
      clockOutTime: map['clockOutTime'] != null ? DateTime.parse(map['clockOutTime']) : null,
      isLate: map['isLate'] == 1,
      isEarlyClockOut: map['isEarlyClockOut'] == 1,
      absentRemark: map['absentRemark'],
    );
  }
}