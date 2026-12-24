import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SpendWise());
}

// ======================================================
// EXPENSE MODEL
// ======================================================

class Expense {
  final String id;
  String title;
  double amount;
  String category;
  String description;
  DateTime date;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.description,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'description': description,
        'date': date.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],
      title: json['title'],
      amount: (json['amount'] as num).toDouble(),
      category: json['category'],
      description: json['description'] ?? '',
      date: DateTime.parse(json['date']),
    );
  }
}

// ======================================================
// APP
// ======================================================

class SpendWise extends StatelessWidget {
  const SpendWise({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpendWise',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F6FA),
      ),
      home: const HomePage(),
    );
  }
}

// ======================================================
// HOME PAGE
// ======================================================

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String storageKey = 'spendwise_expenses';
  static const String budgetKey = 'spendwise_monthly_budget';

  List<Expense> expenses = [];

  bool isLoading = true;

  double monthlyBudget = 10000;

  String searchQuery = '';
  String selectedCategory = 'All';
  String selectedDateFilter = 'All Time';
  String selectedSort = 'Newest First';

  Timer? _undoTimer;

  final List<String> categories = [
    'Food',
    'Shopping',
    'Transport',
    'Entertainment',
    'Bills',
    'Health',
    'Education',
    'Other',
  ];

  final List<String> dateFilters = [
    'All Time',
    'Today',
    'This Week',
    'This Month',
  ];

  final List<String> sortOptions = [
    'Newest First',
    'Oldest First',
    'Highest Amount',
    'Lowest Amount',
  ];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  // ======================================================
  // STORAGE
  // ======================================================

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString(storageKey);
    final savedBudget = prefs.getDouble(budgetKey);

    if (savedData != null) {
      try {
        final List decoded = jsonDecode(savedData);
        expenses = decoded
            .map((item) => Expense.fromJson(item))
            .toList();
      } catch (e) {
        debugPrint('Expense loading error: $e');
        expenses = [];
      }
    }

    monthlyBudget = savedBudget ?? 10000;

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      expenses.map((e) => e.toJson()).toList(),
    );

    await prefs.setString(storageKey, encoded);
  }

  Future<void> saveBudget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(budgetKey, monthlyBudget);
  }

  // ======================================================
  // BASIC CALCULATIONS
  // ======================================================

  double get totalExpense {
    return expenses.fold(0, (sum, e) => sum + e.amount);
  }

  DateTime get currentMonthStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  DateTime get nextMonthStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1);
  }

  List<Expense> get currentMonthExpenses {
    return expenses.where((e) {
      return !e.date.isBefore(currentMonthStart) &&
          e.date.isBefore(nextMonthStart);
    }).toList();
  }

  double get monthlyExpense {
    return currentMonthExpenses.fold(
      0,
      (sum, e) => sum + e.amount,
    );
  }

  double get remainingBudget {
    return monthlyBudget - monthlyExpense;
  }

  double get budgetProgress {
    if (monthlyBudget <= 0) return 0;
    return (monthlyExpense / monthlyBudget).clamp(0.0, 1.0);
  }

  double get averageDailyExpense {
    final now = DateTime.now();

    final daysPassed = now.day;

    return daysPassed == 0 ? 0 : monthlyExpense / daysPassed;
  }

  // ======================================================
  // CATEGORY ANALYTICS
  // ======================================================

  Map<String, double> get categoryTotals {
    final Map<String, double> result = {};

    for (final expense in currentMonthExpenses) {
      result[expense.category] =
          (result[expense.category] ?? 0) + expense.amount;
    }

    return result;
  }

  String get highestSpendingCategory {
    if (categoryTotals.isEmpty) return 'None';

    final sorted = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.first.key;
  }

  // ======================================================
  // WEEKLY ANALYTICS
  // ======================================================

  DateTime get weekStart {
    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
  }

  double get weeklyExpense {
    final end = weekStart.add(const Duration(days: 7));

    return expenses
        .where((e) =>
            !e.date.isBefore(weekStart) &&
            e.date.isBefore(end))
        .fold(0, (sum, e) => sum + e.amount);
  }

  List<double> get weeklyDailyTotals {
    final now = DateTime.now();

    return List.generate(7, (index) {
      final day = weekStart.add(Duration(days: index));

      return expenses
          .where((e) =>
              e.date.year == day.year &&
              e.date.month == day.month &&
              e.date.day == day.day)
          .fold(0.0, (sum, e) => sum + e.amount);
    });
  }

  // ======================================================
  // MONTHLY CHART DATA
  // ======================================================

  List<double> get monthlyChartTotals {
    final now = DateTime.now();

    return List.generate(6, (index) {
      final month = DateTime(now.year, now.month - 5 + index);

      return expenses
          .where((e) =>
              e.date.year == month.year &&
              e.date.month == month.month)
          .fold(0.0, (sum, e) => sum + e.amount);
    });
  }

  List<String> get monthlyChartLabels {
    final now = DateTime.now();

    return List.generate(6, (index) {
      final month = DateTime(now.year, now.month - 5 + index);

      const names = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];

      return names[month.month - 1];
    });
  }

  // ======================================================
  // FILTERING
  // ======================================================

  List<Expense> get filteredExpenses {
    List<Expense> result = List.from(expenses);

    if (searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase();

      result = result.where((e) {
        return e.title.toLowerCase().contains(query) ||
            e.category.toLowerCase().contains(query) ||
            e.description.toLowerCase().contains(query);
      }).toList();
    }

    if (selectedCategory != 'All') {
      result = result
          .where((e) => e.category == selectedCategory)
          .toList();
    }

    final now = DateTime.now();

    if (selectedDateFilter == 'Today') {
      result = result.where((e) =>
          e.date.year == now.year &&
          e.date.month == now.month &&
          e.date.day == now.day).toList();
    } else if (selectedDateFilter == 'This Week') {
      result = result.where((e) =>
          !e.date.isBefore(weekStart) &&
          e.date.isBefore(weekStart.add(const Duration(days: 7))))
          .toList();
    } else if (selectedDateFilter == 'This Month') {
      result = result.where((e) =>
          e.date.year == now.year &&
          e.date.month == now.month).toList();
    }

    switch (selectedSort) {
      case 'Newest First':
        result.sort((a, b) => b.date.compareTo(a.date));
        break;
      case 'Oldest First':
        result.sort((a, b) => a.date.compareTo(b.date));
        break;
      case 'Highest Amount':
        result.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'Lowest Amount':
        result.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }

    return result;
  }

  double get filteredTotal {
    return filteredExpenses.fold(0, (sum, e) => sum + e.amount);
  }

  // ======================================================
  // CATEGORY ICONS
  // ======================================================

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Transport':
        return Icons.directions_car;
      case 'Entertainment':
        return Icons.movie;
      case 'Bills':
        return Icons.receipt_long;
      case 'Health':
        return Icons.health_and_safety;
      case 'Education':
        return Icons.school;
      default:
        return Icons.category;
    }
  }

  // ======================================================
  // ADD / EDIT EXPENSE
  // ======================================================

  Future<void> openExpenseForm({Expense? expense}) async {
    final titleController =
        TextEditingController(text: expense?.title ?? '');

    final amountController = TextEditingController(
      text: expense == null ? '' : expense.amount.toString(),
    );

    final descriptionController =
        TextEditingController(text: expense?.description ?? '');

    String selectedFormCategory =
        expense?.category ?? categories.first;

    DateTime selectedDate = expense?.date ?? DateTime.now();

    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        expense == null ? 'Add Expense' : 'Edit Expense',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),

                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Expense Title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter a title'
                                : null,
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: amountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Amount (₹)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value ?? '');
                          if (amount == null || amount <= 0) {
                            return 'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        value: selectedFormCategory,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setSheetState(() {
                              selectedFormCategory = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description (Optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.calendar_month),
                              label: Text(
                                '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );

                                if (picked != null) {
                                  setSheetState(() {
                                    selectedDate = DateTime(
                                      picked.year,
                                      picked.month,
                                      picked.day,
                                      selectedDate.hour,
                                      selectedDate.minute,
                                    );
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.access_time),
                              label: Text(
                                TimeOfDay.fromDateTime(selectedDate)
                                    .format(context),
                              ),
                              onPressed: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime:
                                      TimeOfDay.fromDateTime(selectedDate),
                                );

                                if (picked != null) {
                                  setSheetState(() {
                                    selectedDate = DateTime(
                                      selectedDate.year,
                                      selectedDate.month,
                                      selectedDate.day,
                                      picked.hour,
                                      picked.minute,
                                    );
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            final amount = double.parse(
                              amountController.text.trim(),
                            );

                            setState(() {
                              if (expense == null) {
                                expenses.add(
                                  Expense(
                                    id: DateTime.now()
                                        .microsecondsSinceEpoch
                                        .toString(),
                                    title: titleController.text.trim(),
                                    amount: amount,
                                    category: selectedFormCategory,
                                    description:
                                        descriptionController.text.trim(),
                                    date: selectedDate,
                                  ),
                                );
                              } else {
                                expense.title = titleController.text.trim();
                                expense.amount = amount;
                                expense.category = selectedFormCategory;
                                expense.description =
                                    descriptionController.text.trim();
                                expense.date = selectedDate;
                              }
                            });

                            await saveExpenses();

                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext);
                            }
                          },
                          child: Text(
                            expense == null
                                ? 'Save Expense'
                                : 'Update Expense',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    // Do not dispose these controllers here.
    // Flutter may still be completing the bottom-sheet transition.
  }

  // ======================================================
  // DELETE / UNDO
  // ======================================================

  Future<bool> confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: const Text(
          'Are you sure you want to delete this transaction?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> deleteExpense(Expense expense) async {
    if (await confirmDelete()) {
      removeExpense(expense);
    }
  }

  void removeExpense(Expense expense) {
    final index = expenses.indexOf(expense);
    if (index == -1) return;

    setState(() {
      expenses.removeAt(index);
    });

    saveExpenses();

    _undoTimer?.cancel();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Expense deleted'),
        duration: const Duration(seconds: 15),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            _undoTimer?.cancel();

            setState(() {
              expenses.insert(
                index.clamp(0, expenses.length),
                expense,
              );
            });

            saveExpenses();
          },
        ),
      ),
    );

    _undoTimer = Timer(const Duration(seconds: 15), () {
      _undoTimer = null;
    });
  }

  // ======================================================
  // BUDGET MANAGEMENT
  // ======================================================

  Future<void> editBudget() async {
    final controller = TextEditingController(
      text: monthlyBudget.toStringAsFixed(0),
    );

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set Monthly Budget'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Budget amount (₹)',
              prefixText: '₹ ',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());

                if (value == null || value <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid budget amount'),
                    ),
                  );
                  return;
                }

                setState(() {
                  monthlyBudget = value;
                });

                await saveBudget();

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Save Budget'),
            ),
          ],
        );
      },
    );
  }

  // ======================================================
  // FORMATTING
  // ======================================================

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  String formatMoney(double value) {
    return '₹${value.toStringAsFixed(2)}';
  }

  // ======================================================
  // DASHBOARD SECTION CARD
  // ======================================================

  Widget sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  // ======================================================
  // ANALYTICS DASHBOARD
  // ======================================================

  Widget analyticsDashboard() {
    return Column(
      children: [
        // MONTHLY OVERVIEW

        sectionCard(
          title: 'Monthly Overview',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statBox(
                      'This Month',
                      formatMoney(monthlyExpense),
                      Icons.account_balance_wallet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statBox(
                      'Daily Average',
                      formatMoney(averageDailyExpense),
                      Icons.trending_up,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statBox(
                      'This Week',
                      formatMoney(weeklyExpense),
                      Icons.calendar_view_week,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statBox(
                      'Top Category',
                      highestSpendingCategory,
                      Icons.category,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // BUDGET TRACKER

        sectionCard(
          title: 'Monthly Budget',
          trailing: IconButton(
            onPressed: editBudget,
            icon: const Icon(Icons.edit, color: Colors.deepPurple),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatMoney(monthlyExpense),
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'of ${formatMoney(monthlyBudget)}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: budgetProgress,
                  minHeight: 13,
                  backgroundColor: Colors.deepPurple.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    budgetProgress >= 1
                        ? Colors.red
                        : budgetProgress >= 0.8
                            ? Colors.orange
                            : Colors.deepPurple,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(budgetProgress * 100).toStringAsFixed(1)}% used',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    remainingBudget >= 0
                        ? '${formatMoney(remainingBudget)} left'
                        : '${formatMoney(remainingBudget.abs())} over budget',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: remainingBudget < 0
                          ? Colors.red
                          : Colors.green,
                    ),
                  ),
                ],
              ),
              if (budgetProgress >= 0.8)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Icon(
                        budgetProgress >= 1
                            ? Icons.warning
                            : Icons.info_outline,
                        color: budgetProgress >= 1
                            ? Colors.red
                            : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          budgetProgress >= 1
                              ? 'You have exceeded your monthly budget!'
                              : 'Careful! You have used more than 80% of your budget.',
                          style: TextStyle(
                            color: budgetProgress >= 1
                                ? Colors.red
                                : Colors.orange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // CATEGORY BREAKDOWN

        sectionCard(
          title: 'Category Breakdown',
          child: categoryTotals.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Add expenses to see your category breakdown.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 220,
                      child: CustomPaint(
                        painter: PieChartPainter(categoryTotals),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ...categoryTotals.entries.map((entry) {
                      final percentage = monthlyExpense == 0
                          ? 0.0
                          : entry.value / monthlyExpense;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: chartColor(
                                  categoryTotals.keys.toList().indexOf(
                                        entry.key,
                                      ),
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(entry.key)),
                            Text(
                              '${(percentage * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              formatMoney(entry.value),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
        ),

        // MONTHLY SPENDING CHART

        sectionCard(
          title: 'Monthly Spending Trend',
          child: monthlyChartTotals.every((value) => value == 0)
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'Your monthly spending chart will appear here.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              : SizedBox(
                  height: 230,
                  child: CustomPaint(
                    painter: BarChartPainter(
                      monthlyChartTotals,
                      monthlyChartLabels,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
        ),

        // WEEKLY SPENDING

        sectionCard(
          title: 'Weekly Spending',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatMoney(weeklyExpense),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 150,
                child: CustomPaint(
                  painter: WeeklyChartPainter(weeklyDailyTotals),
                  child: const SizedBox.expand(),
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('Mon'),
                  Text('Tue'),
                  Text('Wed'),
                  Text('Thu'),
                  Text('Fri'),
                  Text('Sat'),
                  Text('Sun'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F2FC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.deepPurple),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // CHART COLORS
  // ======================================================

  Color chartColor(int index) {
    const colors = [
      Colors.deepPurple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.blue,
      Colors.green,
      Colors.amber,
      Colors.red,
    ];

    return colors[index % colors.length];
  }

  // ======================================================
  // MAIN UI
  // ======================================================

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final displayedExpenses = filteredExpenses;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SpendWise',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () {
              final key = GlobalKey();
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (context) {
                  return SizedBox(
                    height: MediaQuery.of(context).size.height * 0.9,
                    child: SingleChildScrollView(
                      key: key,
                      padding: const EdgeInsets.all(16),
                      child: analyticsDashboard(),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openExpenseForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            // TOTAL CARD

            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF673AB7),
                      Color(0xFF4527A0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Expenses',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatMoney(totalExpense),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${expenses.length} transactions recorded',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (context) => SizedBox(
                            height: MediaQuery.of(context).size.height * 0.9,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: analyticsDashboard(),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.analytics,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'View Financial Analytics',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // QUICK MONTHLY BUDGET

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 0,
                color: Colors.white,
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.account_balance_wallet),
                  ),
                  title: const Text('Monthly Budget'),
                  subtitle: Text(
                    '${formatMoney(monthlyExpense)} spent of ${formatMoney(monthlyBudget)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => SizedBox(
                        height: MediaQuery.of(context).size.height * 0.9,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: analyticsDashboard(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // SEARCH

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
              ),
            ),

            // FILTERS

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'All',
                          child: Text('All Categories'),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedCategory = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedDateFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                      items: dateFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(filter),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedDateFilter = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),

            // SORT

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  const Icon(Icons.sort),
                  const SizedBox(width: 6),
                  Expanded(
                    child: DropdownButton<String>(
                      value: selectedSort,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: sortOptions.map((option) {
                        return DropdownMenuItem(
                          value: option,
                          child: Text(option),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedSort = value);
                        }
                      },
                    ),
                  ),
                  Text(
                    formatMoney(filteredTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(),

            // TRANSACTION LIST

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Transactions (${displayedExpenses.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            if (displayedExpenses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long,
                      size: 55,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No transactions found',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ...displayedExpenses.map((expense) {
                return Dismissible(
                  key: ValueKey(expense.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (direction) async {
                    return await confirmDelete();
                  },
                  onDismissed: (direction) {
                    removeExpense(expense);
                  },
                  background: Container(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    padding: const EdgeInsets.only(right: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                    ),
                  ),
                  child: Card(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            Colors.deepPurple.withValues(alpha: 0.1),
                        child: Icon(
                          categoryIcon(expense.category),
                          color: Colors.deepPurple,
                        ),
                      ),
                      title: Text(
                        expense.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            expense.category,
                            style: const TextStyle(
                              color: Colors.deepPurple,
                            ),
                          ),
                          if (expense.description.isNotEmpty)
                            Text(expense.description),
                          const SizedBox(height: 3),
                          Text(
                            '${formatDate(expense.date)} • ${formatTime(expense.date)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatMoney(expense.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                openExpenseForm(expense: expense);
                              } else if (value == 'delete') {
                                deleteExpense(expense);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit),
                                    SizedBox(width: 8),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Delete'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// PIE CHART PAINTER
// ======================================================

class PieChartPainter extends CustomPainter {
  final Map<String, double> data;

  PieChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final total = data.values.fold(0.0, (a, b) => a + b);

    if (total <= 0) return;

    const colors = [
      Colors.deepPurple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.blue,
      Colors.green,
      Colors.amber,
      Colors.red,
    ];

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.42;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    double startAngle = -math.pi / 2;

    int index = 0;

    for (final value in data.values) {
      final sweepAngle = (value / total) * 2 * math.pi;

      final paint = Paint()
        ..color = colors[index % colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      startAngle += sweepAngle;
      index++;
    }

    final holePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      center,
      radius * 0.52,
      holePaint,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Spending',
        style: TextStyle(
          color: Colors.grey.shade700,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant PieChartPainter oldDelegate) {
    return oldDelegate.data != data;
  }
}

// ======================================================
// MONTHLY BAR CHART PAINTER
// ======================================================

class BarChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;

  BarChartPainter(this.values, this.labels);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 12.0;
    const bottom = 28.0;
    const top = 12.0;

    final chartHeight = size.height - bottom - top;
    final chartWidth = size.width - left - 8;

    final maxValue = values.fold(
      0.0,
      (a, b) => math.max(a, b),
    );

    final effectiveMax = maxValue == 0 ? 1.0 : maxValue;

    final barWidth = chartWidth / values.length * 0.48;
    final spacing = chartWidth / values.length;

    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = top + chartHeight * i / 3;

      canvas.drawLine(
        Offset(left, y),
        Offset(left + chartWidth, y),
        gridPaint,
      );
    }

    for (int i = 0; i < values.length; i++) {
      final barHeight =
          chartHeight * values[i] / effectiveMax;

      final x = left + spacing * i + (spacing - barWidth) / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x,
          top + chartHeight - barHeight,
          barWidth,
          barHeight,
        ),
        const Radius.circular(6),
      );

      final paint = Paint()
        ..color = i == values.length - 1
            ? Colors.deepPurple
            : Colors.deepPurple.withValues(alpha: 0.45);

      canvas.drawRRect(rect, paint);

      final labelPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      labelPainter.layout();

      labelPainter.paint(
        canvas,
        Offset(
          x + barWidth / 2 - labelPainter.width / 2,
          size.height - bottom + 8,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BarChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.labels != labels;
  }
}

// ======================================================
// WEEKLY CHART PAINTER
// ======================================================

class WeeklyChartPainter extends CustomPainter {
  final List<double> values;

  WeeklyChartPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const left = 12.0;
    const right = 12.0;
    const top = 12.0;
    const bottom = 12.0;

    final width = size.width - left - right;
    final height = size.height - top - bottom;

    final maxValue = values.fold(
      0.0,
      (a, b) => math.max(a, b),
    );

    final effectiveMax = maxValue == 0 ? 1.0 : maxValue;

    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = left + width * i / 6;

      final y = top +
          height -
          (values[i] / effectiveMax) * height;

      points.add(Offset(x, y));
    }

    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = top + height * i / 3;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    final linePaint = Paint()
      ..color = Colors.deepPurple
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()..moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, linePaint);

    final pointPaint = Paint()
      ..color = Colors.deepPurple
      ..style = PaintingStyle.fill;

    for (final point in points) {
      canvas.drawCircle(point, 5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant WeeklyChartPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}