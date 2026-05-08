// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/expense.dart';
import '../services/expense_service.dart';
import '../widgets/expense_tile.dart';
import 'add_expense_screen.dart';
import 'edit_expense_screen.dart';
import 'package:hive/hive.dart'; 
import '../services/export_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
 
class _HomeScreenState extends State<HomeScreen> {
  // null = show ALL categories; a specific value filters the list
  ExpenseCategory? _selectedCategory;
 
  // Category display name helper
  String _label(ExpenseCategory? cat) {
    if (cat == null) return 'All';
    switch (cat) {
      case ExpenseCategory.food:          return 'Food';
      case ExpenseCategory.transport:     return 'Transport';
      case ExpenseCategory.shopping:      return 'Shopping';
      case ExpenseCategory.utilities:     return 'Utilities';
      case ExpenseCategory.entertainment: return 'Entertainment';
      case ExpenseCategory.other:         return 'Other';
    }
  }
  
  Future<void> _showBudgetDialog() async {
    final TextEditingController budgetCtrl = TextEditingController();

    final settingsBox = Hive.box('settings');

    budgetCtrl.text =
        (settingsBox.get('monthly_budget') ?? 0.0).toString();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Monthly Budget'),
        content: TextField(
          controller: budgetCtrl,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Monthly Budget',
            prefixText: '₱ ',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final value =
                  double.tryParse(budgetCtrl.text.trim()) ?? 0.0;

              await settingsBox.put('monthly_budget', value);

              if (mounted) {
                Navigator.pop(ctx);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Budget saved successfully!'),
                  ),
                );

                setState(() {});
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportReport() async {

    try {

      final path =
          await ExportService.exportCurrentMonth();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Report exported successfully!\n$path',
          ),
          duration: const Duration(seconds: 5),
        ),
      );

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export failed: $e',
          ),
        ),
      );
    }
  }

  ////Icons here
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SpendWise', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          
          // Budget Icon
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Set Budget',
            onPressed: _showBudgetDialog,
          ),

          // Export
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export Report',
            onPressed: _exportReport,
          ),

          // Info
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'SpendWise',
              applicationVersion: '1.0.0',
              children: [const Text('A personal expense tracker built with Hive.')],
            ),
          ),
        ],
      ),
      
      // ValueListenableBuilder listens to the Hive box and rebuilds automatically
      body: ValueListenableBuilder<Box<Expense>>(
        valueListenable: ExpenseService.listenable,
        builder: (context, box, _) {
          // Recalculate every time the box changes
          final double total = box.values.fold(0.0, (s, e) => s + e.amount);

          final settingsBox = Hive.box('settings');

          final double budget =
              (settingsBox.get('monthly_budget') ?? 0.0) as double;

          final double percentage =
              budget > 0
                  ? (total / budget).clamp(0.0, 1.0)
                  : 0.0;
            if (percentage >= 0.8 && budget > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '⚠️ Budget Alert: You\'ve used ${(percentage * 100).toStringAsFixed(0)}% of your monthly budget!',
                    ),
                    backgroundColor: Colors.orange,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            );
          }

          final List<Expense> expenses = _selectedCategory == null
              ? ExpenseService.getAllExpenses()
              : ExpenseService.getExpensesByCategory(_selectedCategory!);
 
          // Sort by date descending (newest first)
          expenses.sort((a, b) => b.date.compareTo(a.date));
 
          return Column(
            children: [
              //Added to include the percentage of the budget used in the summary card
              _buildSummaryCard(total, box.length, budget, percentage),
              _buildFilterChips(),
              Expanded(child: _buildExpenseList(expenses)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
    );
  }
 
  Widget _buildSummaryCard(
    double total,
    int count,
    double budget,
    double percentage,
) {
  return Card(
    margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    elevation: 4,
    color: Theme.of(context).colorScheme.primaryContainer,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// TOP SECTION
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Spending',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),

                  Text(
                    '$count expense${count == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),

              Text(
                '₱${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          /// PROGRESS BAR
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey[200],
            color: percentage >= 0.8
                ? Colors.red
                : Colors.indigo,
            minHeight: 12,
          ),

          const SizedBox(height: 8),

          /// BUDGET TEXT
          Text(
            budget > 0
                ? 'Monthly Budget: ₱${budget.toStringAsFixed(2)}'
                : 'No monthly budget set',
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    ),
  );
}
 
  Widget _buildFilterChips() {
    final categories = [null, ...ExpenseCategory.values];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: categories.map((cat) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: FilterChip(
            label: Text(_label(cat)),
            selected: _selectedCategory == cat,
            onSelected: (_) => setState(() => _selectedCategory = cat),
          ),
        )).toList(),
      ),
    );
  }
 
  Widget _buildExpenseList(List<Expense> expenses) {
    if (expenses.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('No expenses yet!',
            style: TextStyle(fontSize: 18, color: Colors.grey[600])),
          const SizedBox(height: 8),
          Text('Tap the button below to add your first expense.',
            style: TextStyle(color: Colors.grey[400])),
        ]),
      );
    }
    return ListView.builder(
      itemCount: expenses.length,
      itemBuilder: (ctx, i) {
        final expense = expenses[i];
        final int key = expense.key as int;
        return ExpenseTile(
          expense: expense,
          onDelete: () => ExpenseService.deleteExpense(key),
          onEdit: () => Navigator.push(ctx,
            MaterialPageRoute(builder: (_) =>
              EditExpenseScreen(expense: expense, expenseKey: key))),
        );
      },
    );
  }
}
