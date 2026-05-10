# Receipt & Spending History Feature

## Overview
The Receipt & Spending History feature enables users to view, manage, filter, search, and export their transaction receipts. This feature provides a comprehensive spending review system with detailed receipt information, payment status tracking, and sharing capabilities.

## Architecture

### Models (`lib/models/receipt.dart`)
- **Receipt**: Core data model containing all receipt information
  - `id`: Unique receipt identifier
  - `transactionId`: Associated transaction ID
  - `amount`: Transaction amount
  - `currency`: Currency code (default: USD)
  - `dateTime`: Transaction timestamp
  - `description`: Receipt description
  - `category`: Spending category
  - `status`: ReceiptStatus (pending, completed, failed, cancelled)
  - `userAccountDetails`: Account information
  - `paymentMethod`: PaymentMethod enum (creditCard, debitCard, bank, wallet, other)
  - `notes`: Optional additional notes

- **Enums**:
  - `ReceiptStatus`: pending, completed, failed, cancelled
  - `PaymentMethod`: creditCard, debitCard, bank, wallet, other

### Services (`lib/services/receipt_service.dart`)
Handles all API communication with the backend:

**Key Methods**:
- `getReceiptHistory()`: Fetch all receipts
- `getReceipts()`: Fetch receipts with optional filters (status, category, date range)
- `searchReceipts(String query)`: Search receipts by description, category, or ID
- `getReceiptById(String id)`: Get a single receipt
- `downloadReceiptPdf(String receiptId)`: Generate and download PDF
- `shareReceipt(String receiptId)`: Generate shareable link
- `createReceipt()`: Create a new receipt

**Note**: Currently uses mock data. Replace with actual API calls by uncommenting the HTTP code and updating the base URL.

### Providers (`lib/providers/receipt_provider.dart`)
State management using Provider pattern:

**State Variables**:
- `_receipts`: All loaded receipts
- `_filteredReceipts`: Currently displayed receipts (after filters/search)
- `_selectedReceipt`: Currently viewed receipt detail
- `_searchQuery`: Active search string
- `_statusFilter`, `_categoryFilter`, `_startDateFilter`, `_endDateFilter`: Active filters

**Key Methods**:
- `loadReceipts()`: Load all receipts from service
- `searchReceipts(String query)`: Search functionality
- `filterByStatus()`, `filterByCategory()`, `filterByDateRange()`: Apply filters
- `clearFilters()`: Reset all filters
- `downloadReceiptPdf()`, `shareReceipt()`: Perform receipt actions
- `getCategoryTotals()`: Get spending by category

**Getters**:
- `filteredReceipts`: Currently displayed receipts
- `totalSpent`: Sum of all filtered receipt amounts
- `totalReceipts`: Count of filtered receipts
- `pendingReceipts`, `completedReceipts`, `failedReceipts`: Status breakdowns

### Screens

#### Receipt History Screen (`lib/screens/receipts/receipt_history_screen.dart`)
Main receipt management interface with:

**Features**:
1. **Statistics Bar**: Shows total spent, total receipts, completed/pending/failed counts
2. **Search Bar**: Real-time receipt search
3. **Filters**:
   - Status filter (All, Pending, Completed, Failed)
   - Category dropdown filter
   - Date range picker
   - Clear filters button
4. **Receipt List**: Displays receipts as cards with:
   - Category icon with color coding
   - Description and amount
   - Category tag and status badge
   - Relative date (Today, Yesterday, X days ago, etc.)
5. **Empty State**: Shows when no receipts match filters
6. **Tap Navigation**: Click any receipt to view details

**Category Colors**:
- Food: Orange
- Transport: Blue
- Shopping: Pink
- Healthcare: Red
- Utilities: Green
- Entertainment: Purple
- Education: Indigo

#### Receipt Detail Screen (`lib/screens/receipts/receipt_detail_screen.dart`)
Comprehensive receipt information display with:

**Sections**:
1. **Amount Display**: Large amount, description, category, status badge
2. **Receipt Information**: Receipt ID, Transaction ID, Date/Time, Currency, Payment Method
3. **Transaction Details**: Status, Account details, Category, Amount
4. **Notes**: Optional user notes (if present)
5. **Action Buttons**: Download PDF, Share receipt

**Features**:
- Download receipt as PDF
- Share receipt via device share sheet (text-based)
- Formatted date/time display
- Status badge with color coding
- All information clearly organized

## Integration

### App Configuration (`lib/app.dart`)
Added:
- `ReceiptProvider` to MultiProvider list
- `/receipts` route to MaterialApp routes

### Home Screen (`lib/screens/home_screen.dart`)
Added:
- ReceiptHistoryScreen import
- New "Receipts" tab in bottom navigation (4th tab)
- Receipt icon (receipt_long) for navigation

### Dependencies (`pubspec.yaml`)
Added:
- `share_plus: ^9.0.0` - For sharing receipts

## Usage

### User Flow

**View Receipt History**:
1. User opens app and taps "Receipts" tab in bottom navigation
2. Receipt history loads showing all recent transactions
3. User sees spending summary at top (total, count, status breakdown)

**Search Receipts**:
1. User types in search box
2. Results filter in real-time by description, category, or transaction ID

**Filter by Status**:
1. User taps status filter chips (All, Pending, Completed, Failed)
2. List updates to show only selected status

**Filter by Category**:
1. User opens category dropdown
2. Selects desired category
3. List updates accordingly

**Filter by Date**:
1. User taps "Date Range" chip
2. Calendar picker opens
3. User selects start and end dates
4. List updates to show only transactions in date range

**View Receipt Details**:
1. User taps any receipt card
2. Detail screen opens showing all information
3. User can download PDF or share receipt

**Download PDF**:
1. From detail screen, tap "Download PDF" button
2. File is generated and downloaded
3. Success message appears

**Share Receipt**:
1. From detail screen, tap "Share" button
2. Device share sheet opens
3. User selects sharing method (email, message, etc.)

## Backend Integration TODO

Replace mock data with actual API calls:

```dart
// In receipt_service.dart, uncomment and update:
final response = await http.get(Uri.parse('$_baseUrl/history'));
final response = await http.get(
  Uri.parse('$_baseUrl/filter').replace(queryParameters: queryParams),
);
final response = await http.post(Uri.parse('$_baseUrl'));
```

Update `_baseUrl` to your actual backend endpoint:
```dart
static const String _baseUrl = 'https://your-api.com/api/receipts';
```

## Category Customization

To add new categories or modify existing ones:

1. Add category string to receipt data
2. Update `_getCategoryIcon()` method in receipt_history_screen.dart
3. Update `_getCategoryColor()` method in receipt_history_screen.dart

## Future Enhancements

1. **Email Receipt**: Send receipt via email instead of share
2. **Monthly Summary**: Generate monthly spending reports
3. **Receipt Image**: Upload/store receipt images
4. **Recurring Receipts**: Mark recurring transactions
5. **Budget Tracking**: Set and track spending budgets by category
6. **Export History**: Export all receipts as CSV or PDF report
7. **Receipt OCR**: Extract information from receipt images
8. **Notifications**: Alert users about pending or failed transactions

## Testing

**Mock Receipts Included**: The feature includes 6 mock receipts in `ReceiptService._mockReceipts` for testing:
- Grocery store purchase (completed)
- Coffee shop (completed)
- Electronics (completed)
- Medical clinic (completed)
- Transport (pending)
- Utility bill (failed)

Test all functionality with these mock receipts before connecting to backend API.

## Troubleshooting

**No receipts displaying**:
- Verify ReceiptProvider is initialized in app.dart
- Check that loadReceipts() is called on app startup
- Ensure receipt_history_screen shows loading state

**Filters not working**:
- Verify _applyFilters() is called after filter changes
- Check that notifyListeners() is called
- Confirm filter comparison logic

**Search not finding results**:
- Verify searchReceipts() is called
- Check case-insensitive comparison (toLowerCase())
- Ensure search looks in description, category, and ID fields
