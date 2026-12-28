import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BudgetVerdict {
  green,  // Ai suficient buget
  yellow, // Cu prudență
  red,    // Nu este momentul / depășește bugetul
}

class SettingsProvider extends ChangeNotifier {
  double _monthlySalary = 3000.0;
  double _monthlyHours = 160.0;
  double _basicExpenses = 0.0;
  bool _isLoading = true;

  bool _useRemainingBalanceMode = false;
  double _remainingBalance = 0.0;

  double get monthlySalary => _monthlySalary;
  double get monthlyHours => _monthlyHours;
  double get basicExpenses => _basicExpenses;
  bool get isLoading => _isLoading;

  bool get useRemainingBalanceMode => _useRemainingBalanceMode;
  double get remainingBalance => _remainingBalance;

  double get disposableIncome => (_monthlySalary - _basicExpenses).clamp(0.0, double.infinity);

  double get hourlyWage => _monthlyHours > 0 ? _monthlySalary / _monthlyHours : 0.0;

  double get realFreeHourlyWage => _monthlyHours > 0 ? disposableIncome / _monthlyHours : 0.0;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _monthlySalary = prefs.getDouble('monthlySalary') ?? 3000.0;
      _monthlyHours = prefs.getDouble('monthlyHours') ?? 160.0;
      _basicExpenses = prefs.getDouble('basicExpenses') ?? 0.0;
      _useRemainingBalanceMode = prefs.getBool('useRemainingBalanceMode') ?? false;
      _remainingBalance = prefs.getDouble('remainingBalance') ?? 0.0;
    } catch (e) {
      debugPrint('Failed to load settings: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateSettings({
    required double salary,
    required double hours,
    required double basicExpenses,
  }) async {
    _monthlySalary = salary;
    _monthlyHours = hours;
    _basicExpenses = basicExpenses.clamp(0.0, double.infinity);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('monthlySalary', _monthlySalary);
      await prefs.setDouble('monthlyHours', _monthlyHours);
      await prefs.setDouble('basicExpenses', _basicExpenses);
    } catch (e) {
      debugPrint('Failed to save settings: $e');
    }
  }

  Future<void> setUseRemainingBalanceMode(bool value) async {
    _useRemainingBalanceMode = value;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('useRemainingBalanceMode', value);
    } catch (e) {
      debugPrint('Failed to save calc mode: $e');
    }
  }

  Future<void> setRemainingBalance(double value) async {
    _remainingBalance = value;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('remainingBalance', value);
    } catch (e) {
      debugPrint('Failed to save remaining balance: $e');
    }
  }

  Map<String, int> calculateTimeCost(double price) {
    if (hourlyWage <= 0 || price <= 0) {
      return {'hours': 0, 'minutes': 0};
    }

    final totalHours = price / hourlyWage;
    final totalMinutes = (totalHours * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    return {'hours': hours, 'minutes': minutes};
  }

  double activeBudgetPool() {
    if (_useRemainingBalanceMode) {
      return _remainingBalance;
    }
    return _basicExpenses > 0 ? disposableIncome : _monthlySalary;
  }

  BudgetVerdict evaluateVerdict(double price) {
    if (price <= 0) return BudgetVerdict.green;
    final pool = activeBudgetPool();
    if (pool <= 0 || price > pool) return BudgetVerdict.red;

    final ratio = price / pool;
    if (ratio <= 0.15) return BudgetVerdict.green;
    if (ratio <= 0.50) return BudgetVerdict.yellow;
    return BudgetVerdict.red;
  }
}
