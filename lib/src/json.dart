import 'dart:convert';

import 'package:dio/dio.dart';

/// The decoded JSON body of a response.
Map<String, dynamic> jsonBody(Response response) {
  dynamic data = response.data;
  if (data is Map) {
    return data.cast<String, dynamic>();
  }
  if (data is List<int>) {
    data = utf8.decode(data);
  }
  if (data is String && data.isNotEmpty) {
    dynamic decoded = jsonDecode(data);
    if (decoded is Map) {
      return decoded.cast<String, dynamic>();
    }
  }
  return {};
}

/// Removes null values so optional fields are not sent (the server rejects null for most fields).
Map<String, dynamic> withoutNulls(Map<String, dynamic> data) =>
    Map.fromEntries(data.entries.where((entry) => entry.value != null));

/// Accepts a list or a comma separated string.
List<String>? stringList(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }
  return value.toString().split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}

int? toInt(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString()) ?? double.tryParse(value.toString())?.toInt();
}

num? toNum(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value;
  }
  return num.tryParse(value.toString());
}

DateTime? toDateTime(dynamic value) => value == null ? null : DateTime.tryParse(value.toString());
