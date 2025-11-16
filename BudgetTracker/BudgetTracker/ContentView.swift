import SwiftUI
import Charts

struct ContentView: View {
    @State private var budget: Double = 0
    @State private var expensesByMonth: [String: [Expense]] = [:]
    @State private var currentMonth: Date = Date()
    @State private var showingBudgetSetting = false
    @State private var showingExpenseEntry = false
    @State private var showingRestartConfirmation = false
    @State private var showingMonthPicker = false
    
    // Computed property to get current month's expenses
    private var expenses: [Expense] {
        let monthKey = monthKey(for: currentMonth)
        return expensesByMonth[monthKey] ?? []
    }
    
    // Helper function to create month key
    private func monthKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: date)
    }
    
    var totalSpent: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }
    
    var remaining: Double {
        budget - totalSpent
    }
    
    var body: some View {
        TabView {
            NavigationView {
                BudgetView(
                    budget: $budget,
                    totalSpent: totalSpent,
                    remaining: remaining,
                    currentMonth: currentMonth,
                    showingBudgetSetting: $showingBudgetSetting,
                    showingRestartConfirmation: $showingRestartConfirmation,
                    showingMonthPicker: $showingMonthPicker,
                    onMonthChange: { newMonth in
                        currentMonth = newMonth
                    }
                )
            }
            .tabItem {
                Image(systemName: "dollarsign.circle")
                Text("Budget")
            }
            
            NavigationView {
                ExpensesView(
                    expenses: expenses,
                    budget: budget,
                    totalSpent: totalSpent,
                    remaining: remaining,
                    currentMonth: currentMonth,
                    showingExpenseEntry: $showingExpenseEntry,
                    showingRestartConfirmation: $showingRestartConfirmation,
                    showingMonthPicker: $showingMonthPicker,
                    onExpenseDelete: { expense in
                        deleteExpense(expense)
                    },
                    onMonthChange: { newMonth in
                        currentMonth = newMonth
                    }
                )
            }
            .tabItem {
                Image(systemName: "list.bullet")
                Text("Expenses")
            }
            
            NavigationView {
                ChartView(
                    budget: budget,
                    expenses: expenses,
                    currentMonth: currentMonth
                )
            }
            .tabItem {
                Image(systemName: "chart.bar")
                Text("Chart")
            }
        }
        .sheet(isPresented: $showingBudgetSetting) {
            BudgetSettingSheet(budget: $budget, isPresented: $showingBudgetSetting)
        }
        .sheet(isPresented: $showingExpenseEntry) {
            ExpenseEntrySheet(
                isPresented: $showingExpenseEntry,
                onExpenseAdd: { expense in
                    addExpense(expense)
                }
            )
        }
        .sheet(isPresented: $showingMonthPicker) {
            MonthPickerSheet(
                currentMonth: $currentMonth,
                isPresented: $showingMonthPicker
            )
        }
        .alert("Restart Month", isPresented: $showingRestartConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Clear Expenses Only", role: .destructive) {
                clearCurrentMonthExpenses()
            }
            Button("Reset Everything", role: .destructive) {
                clearCurrentMonthExpenses()
                budget = 0
            }
        } message: {
            Text("Choose what you'd like to reset for the current month.")
        }
    }
    
    // Helper functions for expense management
    private func addExpense(_ expense: Expense) {
        let monthKey = monthKey(for: currentMonth)
        if expensesByMonth[monthKey] == nil {
            expensesByMonth[monthKey] = []
        }
        expensesByMonth[monthKey]?.append(expense)
    }
    
    private func deleteExpense(_ expense: Expense) {
        let monthKey = monthKey(for: currentMonth)
        expensesByMonth[monthKey]?.removeAll { $0.id == expense.id }
    }
    
    private func clearCurrentMonthExpenses() {
        let monthKey = monthKey(for: currentMonth)
        expensesByMonth[monthKey] = []
    }
}

struct Expense: Identifiable {
    let id = UUID()
    var amount: Double
    var category: String
    var description: String
    var date: Date
}

struct BudgetView: View {
    @Binding var budget: Double
    let totalSpent: Double
    let remaining: Double
    let currentMonth: Date
    @Binding var showingBudgetSetting: Bool
    @Binding var showingRestartConfirmation: Bool
    @Binding var showingMonthPicker: Bool
    let onMonthChange: (Date) -> Void
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth)
    }
    
    var body: some View {
        VStack(spacing: 30) {
            // Month navigation
            HStack {
                Button(action: {
                    let calendar = Calendar.current
                    if let newMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) {
                        onMonthChange(newMonth)
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                Button(monthYearString) {
                    showingMonthPicker = true
                }
                .font(.title2)
                .fontWeight(.bold)
                
                Spacer()
                
                Button(action: {
                    let calendar = Calendar.current
                    if let newMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) {
                        onMonthChange(newMonth)
                    }
                }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal)
            
            if budget > 0 {
                VStack(spacing: 20) {
                    Text("$\(String(format: "%.0f", budget))")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                    
                    VStack(spacing: 10) {
                        HStack {
                            Text("Spent:")
                            Spacer()
                            Text("$\(String(format: "%.2f", totalSpent))")
                                .foregroundColor(.red)
                        }
                        .font(.title3)
                        
                        HStack {
                            Text("Remaining:")
                            Spacer()
                            Text("$\(String(format: "%.2f", remaining))")
                                .foregroundColor(remaining >= 0 ? .green : .red)
                        }
                        .font(.title3)
                        .fontWeight(.semibold)
                    }
                    .padding(.horizontal)
                    
                    let progress = budget > 0 ? min(totalSpent / budget, 1.0) : 0
                    ProgressView(value: progress)
                        .progressViewStyle(LinearProgressViewStyle())
                        .scaleEffect(x: 1, y: 3, anchor: .center)
                        .padding(.horizontal)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(15)
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "dollarsign.circle")
                        .font(.system(size: 80))
                        .foregroundColor(.gray)
                    
                    Text("No budget set")
                        .font(.title2)
                    
                    Button("Set Budget") {
                        showingBudgetSetting = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            
            if budget > 0 {
                HStack(spacing: 15) {
                    Button("Update Budget") {
                        showingBudgetSetting = true
                    }
                    .buttonStyle(.bordered)
                    
                    Button("Restart Month") {
                        showingRestartConfirmation = true
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                }
            }
            
            Spacer()
        }
        .padding()
        .navigationTitle("Budget")
    }
}

struct ExpensesView: View {
    let expenses: [Expense]
    let budget: Double
    let totalSpent: Double
    let remaining: Double
    let currentMonth: Date
    @Binding var showingExpenseEntry: Bool
    @Binding var showingRestartConfirmation: Bool
    @Binding var showingMonthPicker: Bool
    let onExpenseDelete: (Expense) -> Void
    let onMonthChange: (Date) -> Void
    @State private var expenseToDelete: Expense?
    @State private var showingDeleteConfirmation = false
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth)
    }
    
    var body: some View {
        VStack {
            // Month navigation
            HStack {
                Button(action: {
                    let calendar = Calendar.current
                    if let newMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) {
                        onMonthChange(newMonth)
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                Button(monthYearString) {
                    showingMonthPicker = true
                }
                .font(.headline)
                .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: {
                    let calendar = Calendar.current
                    if let newMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) {
                        onMonthChange(newMonth)
                    }
                }) {
                    Image(systemName: "chevron.right")
                        .font(.title3)
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            if budget > 0 {
                List {
                    Section("Summary") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Budget:")
                                Spacer()
                                Text("$\(String(format: "%.0f", budget))")
                                    .fontWeight(.semibold)
                            }
                            
                            HStack {
                                Text("Spent:")
                                Spacer()
                                Text("$\(String(format: "%.2f", totalSpent))")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                            }
                            
                            HStack {
                                Text("Remaining:")
                                Spacer()
                                Text("$\(String(format: "%.2f", remaining))")
                                    .fontWeight(.semibold)
                                    .foregroundColor(remaining >= 0 ? .green : .red)
                            }
                        }
                        .padding(.vertical, 5)
                    }
                    
                    Section("Expenses") {
                        if expenses.isEmpty {
                            Text("No expenses yet")
                                .foregroundColor(.secondary)
                                .italic()
                        } else {
                            ForEach(expenses) { expense in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(expense.category)
                                                .font(.headline)
                                            Spacer()
                                            Text("$\(String(format: "%.2f", expense.amount))")
                                                .font(.headline)
                                                .foregroundColor(.red)
                                        }
                                        
                                        if !expense.description.isEmpty {
                                            Text(expense.description)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        
                                        Text(expense.date, style: .date)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Button(action: {
                                        expenseToDelete = expense
                                        showingDeleteConfirmation = true
                                    }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red)
                                            .font(.system(size: 16))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                .padding(.vertical, 2)
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    onExpenseDelete(expenses[index])
                                }
                            }
                        }
                    }
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "dollarsign.circle")
                        .font(.system(size: 80))
                        .foregroundColor(.gray)
                    
                    Text("No budget set")
                        .font(.title2)
                    
                    Text("Please set a budget first")
                        .foregroundColor(.secondary)
                }
                .padding()
            }
        }
        .navigationTitle("Expenses")
        .toolbar {
            if budget > 0 {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Restart Month") {
                        showingRestartConfirmation = true
                    }
                    .foregroundColor(.red)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingExpenseEntry = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .alert("Delete Expense", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let expense = expenseToDelete {
                    onExpenseDelete(expense)
                }
                expenseToDelete = nil
            }
        } message: {
            if let expense = expenseToDelete {
                Text("Are you sure you want to delete this $\(String(format: "%.2f", expense.amount)) expense from \(expense.category)?")
            }
        }
    }
}

struct ChartView: View {
    let budget: Double
    let expenses: [Expense]
    let currentMonth: Date
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth)
    }
    
    // Computed property for expenses by category
    var expensesByCategory: [CategoryData] {
        let grouped = Dictionary(grouping: expenses, by: { $0.category })
        return grouped.map { category, expenses in
            CategoryData(
                category: category,
                amount: expenses.reduce(0) { $0 + $1.amount },
                count: expenses.count
            )
        }.sorted { $0.amount > $1.amount }
    }
    
    // Computed property for daily spending
    var dailySpending: [DailySpending] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: expenses) { expense in
            calendar.startOfDay(for: expense.date)
        }
        
        return grouped.map { date, expenses in
            DailySpending(
                date: date,
                amount: expenses.reduce(0) { $0 + $1.amount }
            )
        }.sorted { $0.date < $1.date }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if budget > 0 {
                    Text(monthYearString)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    let totalSpent = expenses.reduce(0) { $0 + $1.amount }
                    let remaining = budget - totalSpent
                    
                    // Summary Cards
                    HStack(spacing: 15) {
                        SummaryCard(title: "Budget", value: budget, color: .blue)
                        SummaryCard(title: "Spent", value: totalSpent, color: .red)
                        SummaryCard(title: "Remaining", value: remaining, color: remaining >= 0 ? .green : .red)
                    }
                    
                    if !expenses.isEmpty {
                        // Budget vs Spent Pie Chart
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Budget Overview")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            if #available(iOS 17.0, *) {
                                Chart {
                                    SectorMark(
                                        angle: .value("Amount", totalSpent),
                                        innerRadius: .ratio(0.618),
                                        angularInset: 1.5
                                    )
                                    .cornerRadius(5)
                                    .foregroundStyle(.red.gradient)
                                    .opacity(0.8)
                                    
                                    if remaining > 0 {
                                        SectorMark(
                                            angle: .value("Amount", remaining),
                                            innerRadius: .ratio(0.618),
                                            angularInset: 1.5
                                        )
                                        .cornerRadius(5)
                                        .foregroundStyle(.green.gradient)
                                        .opacity(0.8)
                                    }
                                }
                                .frame(height: 200)
                                .chartBackground { chartProxy in
                                    GeometryReader { geometry in
                                        let frame = geometry[chartProxy.plotAreaFrame]
                                        VStack {
                                            Text("Total")
                                                .font(.callout)
                                                .foregroundStyle(.secondary)
                                            Text("$\(String(format: "%.0f", budget))")
                                                .font(.title2.bold())
                                                .foregroundColor(.primary)
                                        }
                                        .position(x: frame.midX, y: frame.midY)
                                    }
                                }
                            } else {
                                // Fallback for iOS versions earlier than 17: simple bar comparison
                                Chart {
                                    BarMark(
                                        x: .value("Amount", totalSpent),
                                        y: .value("Type", "Spent")
                                    )
                                    .foregroundStyle(.red.gradient)
                                    
                                    if remaining > 0 {
                                        BarMark(
                                            x: .value("Amount", remaining),
                                            y: .value("Type", "Remaining")
                                        )
                                        .foregroundStyle(.green.gradient)
                                    }
                                }
                                .frame(height: 200)
                            }
                        }
                        .background(Color(.systemBackground))
                        .cornerRadius(15)
                        .shadow(radius: 2)
                        
                        // Category Breakdown
                        if !expensesByCategory.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Spending by Category")
                                    .font(.headline)
                                    .padding(.horizontal)
                                
                                Chart(expensesByCategory, id: \.category) { item in
                                    BarMark(
                                        x: .value("Amount", item.amount),
                                        y: .value("Category", item.category)
                                    )
                                    .foregroundStyle(.blue.gradient)
                                    .annotation(position: .trailing) {
                                        Text("$\(String(format: "%.0f", item.amount))")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .frame(height: max(CGFloat(expensesByCategory.count) * 50, 200))
                                .chartXAxis {
                                    AxisMarks(preset: .extended, position: .bottom)
                                }
                                .chartYAxis {
                                    AxisMarks(position: .leading) { _ in
                                        AxisValueLabel()
                                            .font(.caption)
                                    }
                                }
                                .padding()
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(15)
                            .shadow(radius: 2)
                        }
                        
                        // Daily Spending Line Chart
                        if !dailySpending.isEmpty && dailySpending.count > 1 {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Daily Spending Trend")
                                    .font(.headline)
                                    .padding(.horizontal)
                                
                                Chart(dailySpending, id: \.date) { item in
                                    LineMark(
                                        x: .value("Date", item.date, unit: .day),
                                        y: .value("Amount", item.amount)
                                    )
                                    .foregroundStyle(.orange.gradient)
                                    .lineStyle(StrokeStyle(lineWidth: 3))
                                    
                                    PointMark(
                                        x: .value("Date", item.date, unit: .day),
                                        y: .value("Amount", item.amount)
                                    )
                                    .foregroundStyle(.orange)
                                    .symbolSize(50)
                                }
                                .frame(height: 200)
                                .chartXAxis {
                                    AxisMarks(values: .stride(by: .day)) { _ in
                                        AxisGridLine()
                                        AxisTick()
                                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                                    }
                                }
                                .chartYAxis {
                                    AxisMarks(position: .leading) { _ in
                                        AxisGridLine()
                                        AxisTick()
                                        AxisValueLabel()
                                    }
                                }
                                .padding()
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(15)
                            .shadow(radius: 2)
                        }
                    } else {
                        VStack(spacing: 20) {
                            Image(systemName: "chart.bar.xaxis")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            
                            Text("No expenses to display")
                                .font(.title3)
                                .foregroundColor(.secondary)
                            
                            Text("Add some expenses to see beautiful charts!")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(40)
                        .background(Color(.systemGray6))
                        .cornerRadius(15)
                    }
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "chart.bar")
                            .font(.system(size: 80))
                            .foregroundColor(.gray)
                        
                        Text("No budget set")
                            .font(.title2)
                        
                        Text("Please set a budget first")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }
            }
            .padding()
        }
        .navigationTitle("Charts")
    }
}

// Data models for charts
struct CategoryData {
    let category: String
    let amount: Double
    let count: Int
}

struct DailySpending {
    let date: Date
    let amount: Double
}

struct SummaryCard: View {
    let title: String
    let value: Double
    let color: Color
    
    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text("$\(String(format: "%.0f", value))")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(radius: 2)
    }
}

struct BudgetSettingSheet: View {
    @Binding var budget: Double
    @Binding var isPresented: Bool
    @State private var budgetText: String = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Text("Set Your Budget")
                    .font(.title)
                    .fontWeight(.bold)
                
                HStack {
                    Text("$")
                        .font(.title)
                        .foregroundColor(.secondary)
                    
                    TextField("0", text: $budgetText)
                        .font(.title)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                Button("Save Budget") {
                    if let amount = Double(budgetText), amount > 0 {
                        budget = amount
                        isPresented = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(budgetText.isEmpty)
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
        .onAppear {
            if budget > 0 {
                budgetText = String(format: "%.0f", budget)
            }
        }
    }
}

struct ExpenseEntrySheet: View {
    @Binding var isPresented: Bool
    let onExpenseAdd: (Expense) -> Void
    @State private var amount: String = ""
    @State private var category: String = "Food"
    @State private var description: String = ""
    
    let categories = ["Food", "Transportation", "Entertainment", "Shopping", "Bills", "Healthcare", "Other"]
    
    var body: some View {
        NavigationView {
            Form {
                Section("Expense Details") {
                    HStack {
                        Text("Amount")
                        Spacer()
                        TextField("0.00", text: $amount)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    Picker("Category", selection: $category) {
                        ForEach(categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    
                    TextField("Description (optional)", text: $description)
                }
                
                Section {
                    Button("Add Expense") {
                        if let expenseAmount = Double(amount), expenseAmount > 0 {
                            let expense = Expense(
                                amount: expenseAmount,
                                category: category,
                                description: description,
                                date: Date()
                            )
                            onExpenseAdd(expense)
                            isPresented = false
                        }
                    }
                    .disabled(amount.isEmpty)
                }
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
    }
}

struct MonthPickerSheet: View {
    @Binding var currentMonth: Date
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            VStack {
                DatePicker(
                    "Select Month",
                    selection: $currentMonth,
                    displayedComponents: [.date]
                )
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden()
                
                Spacer()
            }
            .padding()
            .navigationTitle("Select Month")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
