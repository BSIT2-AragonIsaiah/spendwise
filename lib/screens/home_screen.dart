// Every time ANY expense is added, updated, or deleted, this builder
// automatically rebuilds — no setState() required
ValueListenableBuilder<Box<Expense>>(
  valueListenable: ExpenseService.listenable, // The stream of changes
  builder: (context, box, child) {
    // 'box' is the updated box — call your service methods here
    final expenses = ExpenseService.getAllExpenses();
    return ListView.builder(/* ... */);
  },
)
