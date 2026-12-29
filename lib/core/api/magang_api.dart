import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dio_client.dart';

class MagangApi {
  MagangApi(this._dio);
  final Dio _dio;

  // ─── Auth ────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? schoolId,
    String? supervisorId,
  }) async {
    final resp = await _dio.post(
      '/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (schoolId != null) 'school_id': schoolId,
        if (supervisorId != null) 'supervisor_id': supervisorId,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final resp = await _dio.post(
      '/auth/student/login',
      data: {'identifier': identifier, 'password': password},
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> me() async {
    final resp = await _dio.get('/auth/student/me');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> registrationStatus() async {
    final resp = await _dio.get('/auth/registration-status');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> resendVerification(String email) async {
    final resp = await _dio.post(
      '/auth/student/resend-verification',
      data: {'email': email},
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final resp = await _dio.post(
      '/auth/student/forgot-password',
      data: {'email': email},
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    final resp = await _dio.post(
      '/auth/student/reset-password',
      data: {
        'token': token,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final resp = await _dio.post(
      '/auth/change-password',
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  // ─── Public ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getSchools() async {
    final resp = await _dio.get('/public/schools');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSchoolSupervisors(String schoolId) async {
    final resp = await _dio.get('/public/schools/$schoolId/supervisors');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPrograms() async {
    final resp = await _dio.get('/public/programs');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAnnouncements() async {
    final resp = await _dio.get('/public/announcements');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMajors({String? search}) async {
    final resp = await _dio.get(
      '/public/majors',
      queryParameters: search != null ? {'search': search} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  // ─── Dashboard ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> getDashboard() async {
    final resp = await _dio.get('/my/dashboard');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Profile ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getProfile() async {
    final resp = await _dio.get('/my/profile');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> completeProfile({
    required String nisn,
    required String phone,
    required String major,
    String? emergencyPhone,
    String? schoolId,
    String? schoolName,
    String? bpjsNumber,
    String? notes,
    String? programId,
    String? fotoPath,
    required String ktmPath,
    required String cvPath,
    required String suratPklPath,
    String? rekeningPath,
    String? portfolioPath,
  }) async {
    final formData = FormData.fromMap({
      'nisn': nisn,
      'phone': phone,
      'major': major,
      if (emergencyPhone != null) 'emergency_phone': emergencyPhone,
      if (schoolId != null) 'school_id': schoolId,
      if (schoolName != null) 'school_name': schoolName,
      if (bpjsNumber != null) 'bpjs_number': bpjsNumber,
      if (notes != null) 'notes': notes,
      if (programId != null) 'program_id': programId,
      if (fotoPath != null)
        'foto': await MultipartFile.fromFile(fotoPath, filename: 'foto.jpg'),
      'ktm': await MultipartFile.fromFile(ktmPath, filename: 'ktm.jpg'),
      'cv': await MultipartFile.fromFile(cvPath, filename: 'cv.pdf'),
      'surat_pkl': await MultipartFile.fromFile(
        suratPklPath,
        filename: 'surat_pkl.pdf',
      ),
      if (rekeningPath != null)
        'rekening': await MultipartFile.fromFile(
          rekeningPath,
          filename: 'rekening.jpg',
        ),
      if (portfolioPath != null)
        'portfolio': await MultipartFile.fromFile(
          portfolioPath,
          filename: 'portfolio.pdf',
        ),
    });
    final resp = await _dio.put('/my/profile', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePlacementDocs({
    required String nisn,
    required String phone,
    required String major,
    String? emergencyPhone,
    String? schoolId,
    String? schoolName,
    String? bpjsNumber,
    String? fotoPath,
    String? ktmPath,
    String? cvPath,
    String? suratPklPath,
    String? rekeningPath,
    String? portfolioPath,
    String? notes,
    String? programId,
  }) async {
    final formData = FormData.fromMap({
      'nisn': nisn,
      'phone': phone,
      'major': major,
      if (emergencyPhone != null) 'emergency_phone': emergencyPhone,
      if (schoolId != null) 'school_id': schoolId,
      if (schoolName != null) 'school_name': schoolName,
      if (bpjsNumber != null) 'bpjs_number': bpjsNumber,
      if (notes != null) 'notes': notes,
      if (programId != null) 'program_id': programId,
      if (fotoPath != null)
        'foto': await MultipartFile.fromFile(fotoPath, filename: 'foto.jpg'),
      if (ktmPath != null)
        'ktm': await MultipartFile.fromFile(ktmPath, filename: 'ktm.jpg'),
      if (cvPath != null)
        'cv': await MultipartFile.fromFile(cvPath, filename: 'cv.pdf'),
      if (suratPklPath != null)
        'surat_pkl': await MultipartFile.fromFile(
          suratPklPath,
          filename: 'surat_pkl.pdf',
        ),
      if (rekeningPath != null)
        'rekening': await MultipartFile.fromFile(
          rekeningPath,
          filename: 'rekening.jpg',
        ),
      if (portfolioPath != null)
        'portfolio': await MultipartFile.fromFile(
          portfolioPath,
          filename: 'portfolio.pdf',
        ),
    });
    final resp = await _dio.put('/my/placement/edit', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  // ─── Placement ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> updateBasicProfile({
    String? nisn,
    String? phone,
    String? emergencyPhone,
    String? major,
    String? bpjsNumber,
    String? schoolId,
    String? schoolName,
    String? fotoPath,
    String? ktmPath,
    String? rekeningPath,
  }) async {
    final formData = FormData.fromMap({
      if (nisn != null) 'nisn': nisn,
      if (phone != null) 'phone': phone,
      if (emergencyPhone != null) 'emergency_phone': emergencyPhone,
      if (major != null) 'major': major,
      if (bpjsNumber != null) 'bpjs_number': bpjsNumber,
      if (schoolId != null) 'school_id': schoolId,
      if (schoolName != null) 'school_name': schoolName,
      if (fotoPath != null)
        'foto': await MultipartFile.fromFile(fotoPath, filename: 'foto.jpg'),
      if (ktmPath != null)
        'ktm': await MultipartFile.fromFile(
          ktmPath,
          filename: 'ktm${ktmPath.endsWith('.pdf') ? '.pdf' : '.jpg'}',
        ),
      if (rekeningPath != null)
        'rekening': await MultipartFile.fromFile(
          rekeningPath,
          filename:
              'rekening${rekeningPath.endsWith('.pdf') ? '.pdf' : '.jpg'}',
        ),
    });
    final resp = await _dio.patch('/my/profile/basic', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMyPlacement() async {
    final resp = await _dio.get('/my/placement');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Schedule ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMySchedule({String? month}) async {
    final resp = await _dio.get(
      '/my/schedule',
      queryParameters: month != null ? {'month': month} : null,
    );
    if (kDebugMode) {
      debugPrint(
        '[SCHEDULE RESPONSE]\n${const JsonEncoder.withIndent('  ').convert(resp.data)}',
      );
    }
    return resp.data as Map<String, dynamic>;
  }

  // ─── Attendance ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyAttendance({String? month}) async {
    final resp = await _dio.get(
      '/my/attendance',
      queryParameters: month != null ? {'month': month} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> clockIn({
    required String photoPath,
    required double lat,
    required double lng,
    String? address,
    double? accuracy,
    bool isMocked = false,
  }) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(
        photoPath,
        filename: 'clock_in.jpg',
      ),
      'latitude': lat.toString(),
      'longitude': lng.toString(),
      if (address != null) 'address': address,
      if (accuracy != null) 'accuracy': accuracy.toString(),
      'is_mock': isMocked ? '1' : '0',
    });
    final resp = await _dio.post('/attendance/clock-in', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> clockOut({
    required String photoPath,
    required double lat,
    required double lng,
    String? address,
    double? accuracy,
    bool isMocked = false,
  }) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(
        photoPath,
        filename: 'clock_out.jpg',
      ),
      'latitude': lat.toString(),
      'longitude': lng.toString(),
      if (address != null) 'address': address,
      if (accuracy != null) 'accuracy': accuracy.toString(),
      'is_mock': isMocked ? '1' : '0',
    });
    final resp = await _dio.post('/attendance/clock-out', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  // ─── Permit ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyPermits({String? status}) async {
    final resp = await _dio.get(
      '/my/permits',
      queryParameters: status != null ? {'status': status} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getAttendance(String id) async {
    final resp = await _dio.get('/my/attendance/$id');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPermit(String id) async {
    final resp = await _dio.get('/my/permits/$id');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createPermit({
    required String date,
    required String type,
    required String reason,
    String? attachmentPath,
  }) async {
    final formData = FormData.fromMap({
      'date': date,
      'type': type,
      'reason': reason,
      if (attachmentPath != null)
        'attachment': await MultipartFile.fromFile(attachmentPath),
    });
    final resp = await _dio.post('/permits', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePermit(
    String id, {
    String? type,
    String? reason,
  }) async {
    final resp = await _dio.put(
      '/permits/$id',
      data: {
        if (type != null) 'type': type,
        if (reason != null) 'reason': reason,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  // ─── Report ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyReports({String? status}) async {
    final resp = await _dio.get(
      '/my/reports',
      queryParameters: status != null ? {'status': status} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getReport(String id) async {
    final resp = await _dio.get('/my/reports/$id');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createReport({
    required String date,
    required String content,
    String? photoPath,
  }) async {
    final formData = FormData.fromMap({
      'date': date,
      'content': content,
      if (photoPath != null)
        'photo': await MultipartFile.fromFile(
          photoPath,
          filename: 'report.jpg',
        ),
    });
    final resp = await _dio.post('/reports', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateReport(
    String id, {
    String? content,
    String? photoPath,
  }) async {
    final formData = FormData.fromMap({
      if (content != null) 'content': content,
      if (photoPath != null)
        'photo': await MultipartFile.fromFile(
          photoPath,
          filename: 'report.jpg',
        ),
    });
    final resp = await _dio.post('/reports/$id?_method=PUT', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitReport(String id) async {
    final resp = await _dio.patch('/reports/$id/submit');
    return resp.data as Map<String, dynamic>;
  }

  // ─── App Version / Force Update ──────────────────────────────────
  Future<Map<String, dynamic>> getAppVersion({
    required String version,
    required int build,
    required String platform,
  }) async {
    final resp = await _dio.get(
      '/public/app-version',
      queryParameters: {
        'version': version,
        'build': build,
        'platform': platform,
      },
      options: Options(
        receiveTimeout: const Duration(seconds: 6),
        sendTimeout: const Duration(seconds: 6),
      ),
    );
    return resp.data as Map<String, dynamic>;
  }

  // ─── Certificate ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyCertificate() async {
    final resp = await _dio.get('/my/certificate');
    return resp.data as Map<String, dynamic>;
  }

  Future<List<int>> downloadLogbook() async {
    final resp = await _dio.get(
      '/my/logbook',
      options: Options(responseType: ResponseType.bytes),
    );
    return List<int>.from(resp.data as List);
  }

  Future<List<int>> downloadFromUrl(String url) async {
    final resp = await _dio.get(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return List<int>.from(resp.data as List);
  }

  // ─── Contracts ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyContracts() async {
    final resp = await _dio.get('/my/contracts');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> signContract(
    String id,
    String signatureBase64,
  ) async {
    final resp = await _dio.post(
      '/my/contracts/$id/sign',
      data: {'signature': signatureBase64},
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<List<int>> downloadContract(String id) async {
    final resp = await _dio.get(
      '/contracts/$id/download',
      options: Options(responseType: ResponseType.bytes),
    );
    return List<int>.from(resp.data as List);
  }

  // ─── Onboarding ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyOnboarding() async {
    final resp = await _dio.get('/my/onboarding');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> completeOnboardingTask(String id) async {
    final resp = await _dio.patch('/onboarding/$id/complete');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Timesheet ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyTimesheets({String? month}) async {
    final resp = await _dio.get(
      '/my/timesheets',
      queryParameters: month != null ? {'month': month} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createTimesheet({
    required String date,
    required String projectName,
    String? description,
    required double estimatedHours,
    required double actualHours,
  }) async {
    final resp = await _dio.post(
      '/my/timesheets',
      data: {
        'date': date,
        'project_name': projectName,
        if (description != null) 'description': description,
        'estimated_hours': estimatedHours,
        'actual_hours': actualHours,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTimesheet(
    String id, {
    String? date,
    String? projectName,
    String? description,
    double? estimatedHours,
    double? actualHours,
  }) async {
    final resp = await _dio.put(
      '/timesheets/$id',
      data: {
        if (date case final d?) 'date': d,
        if (projectName case final d?) 'project_name': d,
        if (description case final d?) 'description': d,
        if (estimatedHours case final d?) 'estimated_hours': d,
        if (actualHours case final d?) 'actual_hours': d,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitTimesheet(String id) async {
    final resp = await _dio.patch('/timesheets/$id/submit');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteTimesheet(String id) async {
    final resp = await _dio.delete('/timesheets/$id');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Stipend ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyStipends() async {
    final resp = await _dio.get('/my/stipends');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Reimbursement ───────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyReimbursements({String? status}) async {
    final resp = await _dio.get(
      '/my/reimbursements',
      queryParameters: status != null ? {'status': status} : null,
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createReimbursement({
    required String date,
    required String type,
    required String description,
    required int amount,
    String? receiptPath,
  }) async {
    final formData = FormData.fromMap({
      'date': date,
      'type': type,
      'description': description,
      'amount': amount.toString(),
      if (receiptPath != null)
        'receipt': await MultipartFile.fromFile(
          receiptPath,
          filename: 'receipt.jpg',
        ),
    });
    final resp = await _dio.post('/reimbursements', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cancelReimbursement(String id) async {
    final resp = await _dio.delete('/reimbursements/$id');
    return resp.data as Map<String, dynamic>;
  }

  // ─── ID Card ─────────────────────────────────────────────────────
  Future<List<int>> downloadIdCard() async {
    final resp = await _dio.get(
      '/my/idcard',
      options: Options(responseType: ResponseType.bytes),
    );
    return List<int>.from(resp.data as List);
  }

  Future<Map<String, dynamic>> deleteMyAccount() async {
    final resp = await _dio.delete('/my/account');
    return resp.data as Map<String, dynamic>;
  }

  // ─── Program Pembelajaran & Tugas Bulanan (Bulan 2, 3, 4) ────────
  Future<List<dynamic>> getLearningAssignments() async {
    final resp = await _dio.get('/my/learning-assignments');
    return (resp.data['data'] as List<dynamic>?) ?? [];
  }

  Future<List<dynamic>> getAvailablePeers(dynamic assignmentId) async {
    final resp = await _dio.get('/my/learning-assignments/$assignmentId/peers');
    return (resp.data['data'] as List<dynamic>?) ?? [];
  }

  Future<Map<String, dynamic>> createStudentGroup({
    required dynamic assignmentId,
    required String name,
    required List<int> memberIds,
  }) async {
    final resp = await _dio.post(
      '/my/learning-assignments/$assignmentId/create-group',
      data: {
        'name': name,
        'member_ids': memberIds,
      },
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> leaveStudentGroup(dynamic groupId) async {
    final resp = await _dio.delete('/my/learning-groups/$groupId/leave');
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitLearningMaterial({
    required String assignmentId,
    String? pptPath,
    String? presentationUrl,
    String? videoUrl,
    String? videoPlatform,
    String? customUrl,
    String? customUrlTitle,
    String? studentNotes,
  }) async {
    final map = <String, dynamic>{
      if (presentationUrl != null && presentationUrl.isNotEmpty) 'presentation_url': presentationUrl,
      if (videoUrl != null && videoUrl.isNotEmpty) 'video_url': videoUrl,
      if (videoPlatform != null && videoPlatform.isNotEmpty) 'video_platform': videoPlatform,
      if (customUrl != null && customUrl.isNotEmpty) 'custom_url': customUrl,
      if (customUrlTitle != null && customUrlTitle.isNotEmpty) 'custom_url_title': customUrlTitle,
      if (studentNotes != null && studentNotes.isNotEmpty) 'student_notes': studentNotes,
    };

    if (pptPath != null && pptPath.isNotEmpty) {
      map['ppt_file'] = await MultipartFile.fromFile(pptPath);
    }

    final formData = FormData.fromMap(map);
    final resp = await _dio.post('/my/learning-assignments/$assignmentId/submit', data: formData);
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitLearningFeedback({
    required int monthPeriod,
    required int mentorRating,
    required int programRating,
    required int facilityRating,
    required String suggestions,
  }) async {
    final resp = await _dio.post(
      '/my/learning-feedbacks',
      data: {
        'month_period': monthPeriod,
        'mentor_rating': mentorRating,
        'program_rating': programRating,
        'facility_rating': facilityRating,
        'suggestions': suggestions,
      },
    );
    return resp.data as Map<String, dynamic>;
  }
}

final magangApiProvider = Provider<MagangApi>(
  (ref) => MagangApi(ref.read(dioProvider)),
);
