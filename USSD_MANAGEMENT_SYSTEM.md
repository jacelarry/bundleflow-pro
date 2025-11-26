# BundleFlow Pro - USSD Management System

## 📱 **COMPLETE USSD PLAN MANAGEMENT**

### **UI Components:**

```
┌─────────────────────────────────────────────┐
│  ☰  Data Plans Manager    📤  🔗  ➕       │
│                                             │
│  [All] [MINUTES] [daily sms] [weekly Sms]  │
│                                             │
│  ┌───────────────────────────────────────┐ │
│  │ 50mins,Till midnight            ⋮     │ │
│  │ MINUTES  ✓ Signature: On              │ │
│  │                                       │ │
│  │ ⊗ Disabled  ⭐ Points: +1 • req 40   │ │
│  │                                       │ │
│  │ 📱 ussd: *188*98*10*98*#*pn*3*1*1#   │ │
│  │ 💰 Selling: KES 51  📊 Safaricom: 50 │ │
│  │ 📞 Execute: SIM 1   🔔 Notify: SIM 1 │ │
│  │ 🔄 Auto Retry: Off  ⚙️ Type: Advanced│ │
│  │                                       │ │
│  │ Last updated: 2025-11-24 16:23:58     │ │
│  └───────────────────────────────────────┘ │
│                                             │
│  [More plans...]                            │
│                                             │
│  ┌─────────────────────────────────────┐   │
│  │     🛑 Stop Automation              │   │
│  └─────────────────────────────────────┘   │
└─────────────────────────────────────────────┘
```

---

## 🎯 **CORE FEATURES**

### **1. Add New USSD Plan (+ Button)**

**BundleFlow Pro Enhancement:**

```dart
class AddUssdPlanScreen extends StatefulWidget {
  @override
  _AddUssdPlanScreenState createState() => _AddUssdPlanScreenState();
}

class _AddUssdPlanScreenState extends State<AddUssdPlanScreen> {
  // Form fields
  String planName = '';
  String category = 'MINUTES';
  String ussdCode = '';
  double sellingPrice = 0;
  double safaricomPrice = 0;
  String paymentMode = 'Till SIM';
  String executeSim = 'SIM 1';
  String notificationSim = 'SIM 1';
  String ussdType = 'advanced';
  bool autoRetry = false;
  bool enablePlan = true;
  bool enablePoints = true;
  int pointsAwarded = 1;
  int pointsRequired = 40;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add USSD Plan'),
        actions: [
          // AI Auto-Learn Button (NEW!)
          IconButton(
            icon: Icon(Icons.auto_awesome),
            tooltip: 'AI Auto-Learn',
            onPressed: () => startAiLearning(),
          ),
          // Template Button (NEW!)
          IconButton(
            icon: Icon(Icons.library_books),
            tooltip: 'Use Template',
            onPressed: () => showTemplates(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Quick Setup Card (NEW!)
            _buildQuickSetupCard(),
            
            SizedBox(height: 16),
            
            // Enable Plan Toggle
            _buildEnablePlanToggle(),
            
            // Points System
            _buildPointsSection(),
            
            // Category Selection
            _buildCategoryDropdown(),
            
            // Plan Name
            _buildPlanNameField(),
            
            // USSD Code with AI Helper (ENHANCED!)
            _buildUssdCodeField(),
            
            // Pricing
            _buildPricingSection(),
            
            // Payment & SIM Configuration
            _buildSimConfiguration(),
            
            // USSD Type
            _buildUssdTypeSelector(),
            
            // Auto Retry
            _buildAutoRetryToggle(),
            
            // Advanced Options (NEW!)
            _buildAdvancedOptions(),
            
            SizedBox(height: 24),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel'),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => savePlan(),
                    child: Text('Save Plan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  // NEW: Quick Setup Card
  Widget _buildQuickSetupCard() {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Quick Setup',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text('Choose a quick setup option:'),
            SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('AI Auto-Learn'),
                  selected: false,
                  onSelected: (_) => startAiLearning(),
                ),
                ChoiceChip(
                  label: Text('Use Template'),
                  selected: false,
                  onSelected: (_) => showTemplates(),
                ),
                ChoiceChip(
                  label: Text('Manual Entry'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  // NEW: AI Auto-Learn
  Future<void> startAiLearning() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AiUssdLearningScreen(),
      ),
    );
    
    if (result != null) {
      setState(() {
        ussdCode = result['ussdCode'];
        ussdType = result['type'];
        planName = result['suggestedName'];
      });
    }
  }
  
  // NEW: Templates
  Future<void> showTemplates() async {
    final templates = [
      {
        'name': 'Safaricom Data Bundle',
        'category': 'DATA',
        'ussdCode': '*544*1*pn#',
        'type': 'simple',
      },
      {
        'name': 'Safaricom Minutes',
        'category': 'MINUTES',
        'ussdCode': '*188*98*10*98*#*pn*3*1*1#',
        'type': 'advanced',
      },
      {
        'name': 'Airtel Data',
        'category': 'DATA',
        'ussdCode': '*544*pn#',
        'type': 'simple',
      },
    ];
    
    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Choose Template'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: templates.length,
            itemBuilder: (context, index) {
              final template = templates[index];
              return ListTile(
                title: Text(template['name'] as String),
                subtitle: Text(template['ussdCode'] as String),
                trailing: Chip(label: Text(template['type'] as String)),
                onTap: () => Navigator.pop(context, template),
              );
            },
          ),
        ),
      ),
    );
    
    if (selected != null) {
      setState(() {
        planName = selected['name'] as String;
        category = selected['category'] as String;
        ussdCode = selected['ussdCode'] as String;
        ussdType = selected['type'] as String;
      });
    }
  }
}
```

---

### **2. Edit USSD Plan (3-dot menu → Edit)**

**Enhanced Edit Screen:**

```dart
class EditUssdPlanScreen extends StatelessWidget {
  final UssdPlan plan;
  
  EditUssdPlanScreen({required this.plan});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit USSD Plan'),
        actions: [
          // Duplicate Button (NEW!)
          IconButton(
            icon: Icon(Icons.copy),
            tooltip: 'Duplicate Plan',
            onPressed: () => duplicatePlan(),
          ),
          // Test Button (NEW!)
          IconButton(
            icon: Icon(Icons.play_arrow),
            tooltip: 'Test USSD',
            onPressed: () => testUssd(),
          ),
          // History Button (NEW!)
          IconButton(
            icon: Icon(Icons.history),
            tooltip: 'Edit History',
            onPressed: () => showEditHistory(),
          ),
        ],
      ),
      body: AddUssdPlanScreen(initialPlan: plan),
    );
  }
  
  // NEW: Duplicate Plan
  void duplicatePlan() {
    final duplicate = plan.copyWith(
      name: '${plan.name} (Copy)',
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddUssdPlanScreen(initialPlan: duplicate),
      ),
    );
  }
  
  // NEW: Test USSD
  Future<void> testUssd() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Test USSD'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Enter test phone number:'),
            SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(
                hintText: '0712345678',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => executeTestUssd(),
            child: Text('Test Now'),
          ),
        ],
      ),
    );
  }
}
```

---

### **3. Delete USSD Plan (3-dot menu → Delete)**

**Enhanced Delete with Safety:**

```dart
Future<void> deleteUssdPlan(UssdPlan plan) async {
  // Check if plan has active transactions
  final activeTransactions = await checkActiveTransactions(plan.id);
  
  if (activeTransactions > 0) {
    // Warn user
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('⚠️ Active Transactions'),
        content: Text(
          'This plan has $activeTransactions active transactions. '
          'Deleting it may cause issues.\n\n'
          'What would you like to do?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Disable Instead'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete Anyway', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
  }
  
  // Final confirmation
  final finalConfirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete USSD Plan?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Plan: ${plan.name}'),
          Text('USSD: ${plan.ussdCode}'),
          SizedBox(height: 16),
          Text(
            'This action cannot be undone.',
            style: TextStyle(color: Colors.red),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: Text('Delete'),
        ),
      ],
    ),
  );
  
  if (finalConfirm == true) {
    await apiService.deleteUssdPlan(plan.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Plan deleted successfully')),
    );
  }
}
```

---

### **4. Import/Export USSD Plans**

**Import Feature (📤 Upload icon):**

```dart
Future<void> importUssdPlans() async {
  try {
    // Pick file
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'csv', 'xlsx'],
    );
    
    if (result == null) return;
    
    final file = result.files.first;
    final extension = file.extension;
    
    List<UssdPlan> plans = [];
    
    switch (extension) {
      case 'json':
        plans = await importFromJson(file);
        break;
      case 'csv':
        plans = await importFromCsv(file);
        break;
      case 'xlsx':
        plans = await importFromExcel(file);
        break;
    }
    
    // Preview imported plans
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Import ${plans.length} Plans?'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final plan = plans[index];
              return ListTile(
                title: Text(plan.name),
                subtitle: Text(plan.ussdCode),
                trailing: Text('KES ${plan.sellingPrice}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Import All'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      await apiService.bulkCreateUssdPlans(plans);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${plans.length} plans imported successfully')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Import failed: $e')),
    );
  }
}
```

**Export Feature (🔗 Share icon):**

```dart
Future<void> exportUssdPlans() async {
  // Show export options
  final format = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Export USSD Plans'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.code),
            title: Text('JSON'),
            subtitle: Text('For backup and sharing'),
            onTap: () => Navigator.pop(context, 'json'),
          ),
          ListTile(
            leading: Icon(Icons.table_chart),
            title: Text('CSV'),
            subtitle: Text('For Excel/Sheets'),
            onTap: () => Navigator.pop(context, 'csv'),
          ),
          ListTile(
            leading: Icon(Icons.description),
            title: Text('Excel'),
            subtitle: Text('Full formatting'),
            onTap: () => Navigator.pop(context, 'xlsx'),
          ),
          ListTile(
            leading: Icon(Icons.qr_code),
            title: Text('QR Code'),
            subtitle: Text('Quick sharing'),
            onTap: () => Navigator.pop(context, 'qr'),
          ),
        ],
      ),
    ),
  );
  
  if (format == null) return;
  
  // Get all plans
  final plans = await apiService.getAllUssdPlans();
  
  switch (format) {
    case 'json':
      await exportToJson(plans);
      break;
    case 'csv':
      await exportToCsv(plans);
      break;
    case 'xlsx':
      await exportToExcel(plans);
      break;
    case 'qr':
      await exportToQrCode(plans);
      break;
  }
}

// Export to JSON
Future<void> exportToJson(List<UssdPlan> plans) async {
  final json = jsonEncode(plans.map((p) => p.toJson()).toList());
  final file = File('${await getDownloadsPath()}/ussd_plans_${DateTime.now().millisecondsSinceEpoch}.json');
  await file.writeAsString(json);
  
  // Share file
  await Share.shareFiles([file.path], text: 'USSD Plans Export');
}

// Export to QR Code (NEW!)
Future<void> exportToQrCode(List<UssdPlan> plans) async {
  final json = jsonEncode(plans.map((p) => p.toJson()).toList());
  final compressed = gzip.encode(utf8.encode(json));
  final base64 = base64Encode(compressed);
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Scan to Import'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImage(
            data: base64,
            version: QrVersions.auto,
            size: 300,
          ),
          SizedBox(height: 16),
          Text('${plans.length} plans encoded'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
          ),
      ],
    ),
  );
}
```

---

### **5. Bulk Operations (NEW!)**

**Select Multiple Plans:**

```dart
class DataPlansManagerScreen extends StatefulWidget {
  @override
  _DataPlansManagerScreenState createState() => _DataPlansManagerScreenState();
}

class _DataPlansManagerScreenState extends State<DataPlansManagerScreen> {
  Set<String> selectedPlanIds = {};
  bool isSelectionMode = false;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isSelectionMode 
          ? '${selectedPlanIds.length} selected'
          : 'Data Plans Manager'
        ),
        leading: isSelectionMode
          ? IconButton(
              icon: Icon(Icons.close),
              onPressed: () => exitSelectionMode(),
            )
          : IconButton(
              icon: Icon(Icons.menu),
              onPressed: () => openDrawer(),
            ),
        actions: isSelectionMode
          ? _buildSelectionActions()
          : _buildNormalActions(),
      ),
      body: ListView.builder(
        itemCount: plans.length,
        itemBuilder: (context, index) {
          final plan = plans[index];
          return _buildPlanCard(plan);
        },
      ),
      floatingActionButton: isSelectionMode
        ? null
        : FloatingActionButton(
            onPressed: () => addNewPlan(),
            child: Icon(Icons.add),
          ),
    );
  }
  
  List<Widget> _buildSelectionActions() {
    return [
      IconButton(
        icon: Icon(Icons.check_box),
        tooltip: 'Select All',
        onPressed: () => selectAll(),
      ),
      IconButton(
        icon: Icon(Icons.copy),
        tooltip: 'Duplicate',
        onPressed: () => duplicateSelected(),
      ),
      IconButton(
        icon: Icon(Icons.toggle_on),
        tooltip: 'Enable/Disable',
        onPressed: () => toggleSelected(),
      ),
      IconButton(
        icon: Icon(Icons.delete),
        tooltip: 'Delete',
        onPressed: () => deleteSelected(),
      ),
      PopupMenuButton(
        itemBuilder: (context) => [
          PopupMenuItem(
            child: Text('Export Selected'),
            value: 'export',
          ),
          PopupMenuItem(
            child: Text('Change Category'),
            value: 'category',
          ),
          PopupMenuItem(
            child: Text('Bulk Edit Pricing'),
            value: 'pricing',
          ),
        ],
        onSelected: (value) => handleBulkAction(value),
      ),
    ];
  }
}
```

---

### **6. Advanced Search & Filters (NEW!)**

```dart
class UssdPlanFilters {
  String searchQuery = '';
  List<String> categories = [];
  PriceRange? priceRange;
  bool? signatureEnabled;
  bool? planEnabled;
  String? ussdType;
  String? executeSim;
  
  Widget buildFilterChips() {
    return Wrap(
      spacing: 8,
      children: [
        if (searchQuery.isNotEmpty)
          Chip(
            label: Text('Search: $searchQuery'),
            onDeleted: () => clearSearch(),
          ),
        if (categories.isNotEmpty)
          Chip(
            label: Text('${categories.length} categories'),
            onDeleted: () => clearCategories(),
          ),
        if (priceRange != null)
          Chip(
            label: Text('KES ${priceRange!.min}-${priceRange!.max}'),
            onDeleted: () => clearPriceRange(),
          ),
        // More filter chips...
      ],
    );
  }
}
```

---

## 🎯 **BUNDLEFLOW PRO ENHANCEMENTS**

| Feature | Bingwa | BundleFlow Pro |
|---------|--------|----------------|
| Add Plan | ✅ Manual | ✅ **Manual + AI Auto-Learn + Templates** |
| Edit Plan | ✅ Basic | ✅ **Enhanced + Duplicate + Test + History** |
| Delete Plan | ✅ Simple | ✅ **Safety checks + Disable option** |
| Import | ❌ No | ✅ **JSON/CSV/Excel** |
| Export | ❌ No | ✅ **JSON/CSV/Excel/QR Code** |
| Bulk Operations | ❌ No | ✅ **Select multiple + Bulk edit** |
| Search | ✅ Basic | ✅ **Advanced filters** |
| Templates | ❌ No | ✅ **Pre-built templates** |
| AI Learning | ✅ Manual | ✅ **Fully automated** |
| Testing | ❌ No | ✅ **Test before save** |

---

**This completes the USSD Management System design!** 🚀

Ready to implement?
