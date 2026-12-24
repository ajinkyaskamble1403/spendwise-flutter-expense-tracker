import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SpendWise());
}

// -------------------- EXPENSE MODEL --------------------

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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'description': description,
      'date': date.toIso8601String(),
    };
  }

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

// -------------------- APP --------------------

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

// -------------------- HOME PAGE --------------------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String storageKey = 'spendwise_expenses';

  List<Expense> expenses = [];

  bool isLoading = true;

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
    loadExpenses();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  // -------------------- STORAGE --------------------

  Future<void> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString(storageKey);

    if (savedData != null) {
      try {
        final List decodedData = jsonDecode(savedData);

        expenses = decodedData
            .map((item) => Expense.fromJson(item))
            .toList();
      } catch (e) {
        debugPrint('Error loading expenses: $e');
        expenses = [];
      }
    } else {
      // Sample transactions for first-time users.
      final now = DateTime.now();

      expenses = [
        Expense(
          id: '1',
          title: 'Food',
          amount: 450,
          category: 'Food',
          description: 'Lunch',
          date: now,
        ),
        Expense(
          id: '2',
          title: 'Shopping',
          amount: 1200,
          category: 'Shopping',
          description: 'Clothes',
          date: now.subtract(const Duration(days: 1)),
        ),
        Expense(
          id: '3',
          title: 'Transport',
          amount: 800,
          category: 'Transport',
          description: 'Travel expenses',
          date: now.subtract(const Duration(days: 2)),
        ),
      ];

      await saveExpenses();
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();

    final encodedData = jsonEncode(
      expenses.map((expense) => expense.toJson()).toList(),
    );

    await prefs.setString(storageKey, encodedData);
  }

  // -------------------- CALCULATIONS --------------------

  double get totalExpense {
    return expenses.fold(
      0,
      (sum, expense) => sum + expense.amount,
    );
  }

  double get filteredTotal {
    return filteredExpenses.fold(
      0,
      (sum, expense) => sum + expense.amount,
    );
  }

  // -------------------- FILTERING --------------------

  List<Expense> get filteredExpenses {
    List<Expense> result = List.from(expenses);

    // Search
    if (searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase();

      result = result.where((expense) {
        return expense.title.toLowerCase().contains(query) ||
            expense.category.toLowerCase().contains(query) ||
            expense.description.toLowerCase().contains(query);
      }).toList();
    }

    // Category filter
    if (selectedCategory != 'All') {
      result = result
          .where((expense) => expense.category == selectedCategory)
          .toList();
    }

    // Date filter
    final now = DateTime.now();

    if (selectedDateFilter == 'Today') {
      result = result.where((expense) {
        return expense.date.year == now.year &&
            expense.date.month == now.month &&
            expense.date.day == now.day;
      }).toList();
    } else if (selectedDateFilter == 'This Week') {
      final startOfWeek = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));

      result = result.where((expense) {
        return !expense.date.isBefore(startOfWeek) &&
            expense.date.isBefore(
              startOfWeek.add(const Duration(days: 7)),
            );
      }).toList();
    } else if (selectedDateFilter == 'This Month') {
      result = result.where((expense) {
        return expense.date.year == now.year &&
            expense.date.month == now.month;
      }).toList();
    }

    // Sorting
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

  // -------------------- CATEGORY ICONS --------------------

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

  // -------------------- ADD / EDIT --------------------

  Future<void> openExpenseForm({Expense? expense}) async {
    final titleController = TextEditingController(
      text: expense?.title ?? '',
    );

    final amountController = TextEditingController(
      text: expense == null ? '' : expense.amount.toString(),
    );

    final descriptionController = TextEditingController(
      text: expense?.description ?? '',
    );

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense == null
                            ? 'Add Expense'
                            : 'Edit Expense',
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
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a title';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 14),

                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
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
  }

  // -------------------- DELETE / UNDO --------------------

  Future<bool> confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Expense?'),
          content: const Text(
            'Are you sure you want to delete this transaction?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> deleteExpense(Expense expense) async {
    final confirmed = await confirmDelete();

    if (confirmed) {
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
      if (mounted) {
        _undoTimer = null;
      }
    });
  }

  // -------------------- FORMAT DATE --------------------

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  // -------------------- UI --------------------

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final displayedExpenses = filteredExpenses;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SpendWise',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openExpenseForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),

      body: SafeArea(
        child: Column(
          children: [
            // TOTAL EXPENSE CARD

            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Expenses',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '₹${totalExpense.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${expenses.length} transactions recorded',
                      style: const TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // SEARCH BAR

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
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

            const SizedBox(height: 12),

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
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'All',
                          child: Text('All Categories'),
                        ),
                        ...categories.map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedCategory = value;
                          });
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
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                      ),
                      items: dateFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(filter),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedDateFilter = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // SORT AND FILTERED TOTAL

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.sort, size: 20),

                  const SizedBox(width: 6),

                  Expanded(
                    child: DropdownButton<String>(
                      value: selectedSort,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: sortOptions.map((option) {
                        return DropdownMenuItem(
                          value: option,
                          child: Text(
                            option,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedSort = value;
                          });
                        }
                      },
                    ),
                  ),

                  Text(
                    '₹${filteredTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // TRANSACTION LIST

            Expanded(
              child: displayedExpenses.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long,
                            size: 55,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No transactions found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        90,
                      ),
                      itemCount: displayedExpenses.length,
                      itemBuilder: (context, index) {
                        final expense = displayedExpenses[index];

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
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.only(right: 20),
                            alignment: Alignment.centerRight,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),

                          child: Card(
                            margin: const EdgeInsets.only(bottom: 12),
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
                                    '₹${expense.amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),

                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        openExpenseForm(
                                          expense: expense,
                                        );
                                      } else if (value == 'delete') {
                                        deleteExpense(expense);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit),
                                            SizedBox(width: 8),
                                            Text('Edit'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                            ),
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
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}