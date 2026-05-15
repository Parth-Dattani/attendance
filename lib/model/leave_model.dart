class LeaveModel {
  final int? id;
  final String firebaseUid;
  final String leaveType;
  final String startDate;
  final String endDate;
  final String reason;
  final String status;

  LeaveModel({
    this.id,
    required this.firebaseUid,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.status = 'Pending',
  });

  factory LeaveModel.fromJson(Map<String, dynamic> json) {
    return LeaveModel(
      id: int.tryParse(json['id'].toString()),
      firebaseUid: json['firebase_uid'],
      leaveType: json['leave_type'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      reason: json['reason'],
      status: json['status'],
    );
  }

  Map<String, dynamic> toJson() => {
    'firebase_uid': firebaseUid,
    'leave_type': leaveType,
    'start_date': startDate,
    'end_date': endDate,
    'reason': reason,
  };
}
