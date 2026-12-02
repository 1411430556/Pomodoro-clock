import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// 界面层状态：当前分页、提示条
class UiController extends ChangeNotifier {
  AppTab _tab = AppTab.timer;
  String? _toast;

  AppTab get tab => _tab;
  String? get toast => _toast;

  void setTab(AppTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }

  void showToast(String message) {
    _toast = message;
    notifyListeners();
  }

  void clearToast() {
    if (_toast == null) return;
    _toast = null;
    notifyListeners();
  }
}
