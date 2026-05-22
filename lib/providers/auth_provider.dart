import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/api.dart';

class AuthProvider extends ChangeNotifier {
  String? token;
  String? activeEventCode;
  bool isLoading = false;

  // 🔐 LOGIN
  Future<bool> login(String username, String password) async {
    isLoading = true;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse(Api.login),
        body: {
          "username": username,
          "password": password,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        token = data['token'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token!);

        isLoading = false;
        notifyListeners();
        return true;
      }

      isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // 🔁 LOAD TOKEN
  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token');
  }

  // 🔥 SET ACTIVE EVENT
  Future<void> setActiveEvent(String code) async {
    activeEventCode = code;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_event', code);

    notifyListeners();
  }

  // 🔥 LOAD ACTIVE EVENT
  Future<void> loadActiveEvent() async {
    final prefs = await SharedPreferences.getInstance();
    activeEventCode = prefs.getString('active_event');
  }

  // 🚪 LOGOUT
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('active_event');

    token = null;
    activeEventCode = null;

    notifyListeners();
  }
}