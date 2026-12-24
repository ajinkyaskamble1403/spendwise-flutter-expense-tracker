# SpendWise – Expense Tracker
## 🚀 Live Demo

[Open SpendWise](https://resonant-rabanadas-d727c5.netlify.app/)


A Flutter-based personal expense tracking application built with Dart. SpendWise helps users record daily expenses, manage monthly budgets, and understand their spending habits through interactive analytics.

## Overview

SpendWise is a personal finance dashboard designed to make expense tracking simple and intuitive. Users can add, edit, delete, search, filter, and organise transactions while monitoring their monthly spending through visual analytics.

## Features

### Expense Management
- Add and edit expenses.
- Delete transactions with confirmation.
- Swipe to delete with an undo option.
- Add expense categories, descriptions, dates, and times.
- Search transactions by title, category, or description.

### Dashboard
- View total expenses.
- Monitor monthly spending.
- Track average daily expenditure.
- View recent transactions.
- Monitor monthly budget progress.

### Analytics
- Category-wise spending breakdown.
- Interactive pie chart.
- Monthly spending comparison.
- Weekly spending trends.
- Highest spending category.
- Average daily expenditure.

### Budget Management
- Set and update monthly budgets.
- Monitor budget utilisation.
- Receive visual warnings when approaching or exceeding the budget.

### Additional Features
- Premium Royal Purple dark theme.
- Four-tab navigation: Home, Transactions, Analytics, and Settings.
- CSV export of expense records.
- Local data persistence using SharedPreferences.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI framework |
| Dart | Application programming language |
| SharedPreferences | Local data persistence |
| CustomPainter | Custom analytics charts |
| Material Design | UI components and styling |

## Getting Started

### Prerequisites

Install the following:
- Flutter SDK
- Dart SDK
- Visual Studio Code or Android Studio
- Google Chrome (for running the web version)

### Installation

Clone the repository:

```bash
git clone https://github.com/ajinkyaskamble1403/spendwise-flutter-expense-tracker.git
```

Navigate to the project directory:

```bash
cd spendwise-flutter-expense-tracker
```

Install dependencies:

```bash
flutter pub get
```

Run the application in Chrome:

```bash
flutter run -d chrome --web-port=5000
```

## Data Storage

SpendWise currently uses SharedPreferences for local data persistence.

- Expense records are stored locally in the browser.
- Monthly budget preferences are saved locally.
- Data remains available when reopening the application using the same browser origin.
- Data is not synchronised across different devices or browsers.

## CSV Export

Users can export their saved transactions through:

**Settings → Export Expenses**

The exported CSV contains:
- Expense title
- Amount
- Category
- Description
- Date
- Time

## Screenshots

### Home Dashboard
![Home](screenshots/home.png)

### Transactions
![Transactions](screenshots/transactions.png)

### Analytics
![Analytics](screenshots/analytics.png)

### Spending Trends
![Analytics Trends](screenshots/analytics-trends.png)

### Settings
![Settings](screenshots/settings.png)
## Project Status

SpendWise is developed as a portfolio project demonstrating Flutter application development, state management, local persistence, data visualisation, and user interface design.

## Future Improvements

Potential future enhancements include:
- Cloud-based data synchronisation.
- User authentication.
- Cross-device expense access.
- Advanced financial reports.

## Author

**Ajinkya S. Kamble**

GitHub: [@ajinkyaskamble1403](https://github.com/ajinkyaskamble1403)

---

*Built with Flutter and Dart.*