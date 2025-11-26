import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'dart:io';
import '../models/ussd_plan.dart';
import '../services/ussd_plans_service.dart';
import 'ai_ussd_learning_screen.dart';

class DataPlansManagerScreen extends StatefulWidget {
  @override
  _DataPlansManagerScreenState createState() => _DataPlansManagerScreenState();
}

class _DataPlansManagerScreenState extends State<DataPlansManagerScreen> {
  final UssdPlansService _ussdPlansService = UssdPlansService();
  List<UssdPlan> _plans = [];
  bool _isLoading = true;
  String? _selectedCategory;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() => _isLoading = true);
    try {
      final plans = await _ussdPlansService.getPlans(category: _selectedCategory);
      setState(() {
        _plans = plans;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load plans: $e')),
      );
    }
  }

  List<UssdPlan> get _filteredPlans {
    if (_searchQuery.isEmpty) return _plans;
    return _plans.where((plan) {
      return plan.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          plan.ussdCode.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Data Plans Manager'),
        actions: [
          IconButton(
            icon: Icon(Icons.file_upload),
            tooltip: 'Import',
            onPressed: _importPlans,
          ),
          IconButton(
            icon: Icon(Icons.share),
            tooltip: 'Export',
            onPressed: _exportPlans,
          ),
          IconButton(
            icon: Icon(Icons.add),
            tooltip: 'Add Plan',
            onPressed: () => _showAddEditPlanDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryFilter(),
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _filteredPlans.isEmpty
                    ? Center(child: Text('No plans found'))
                    : ListView.builder(
                        itemCount: _filteredPlans.length,
                        itemBuilder: (context, index) {
                          return _buildPlanCard(_filteredPlans[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(8),
      child: Row(
        children: [
          _buildFilterChip('All', null),
          ...UssdCategory.values.map((c) {
            return _buildFilterChip(c.toString().split('.').last, c.toString().split('.').last);
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = selected ? category : null;
          });
          _loadPlans();
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search plans...',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildPlanCard(UssdPlan plan) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    plan.name,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showAddEditPlanDialog(plan: plan);
                    } else if (value == 'delete') {
                      _deletePlan(plan);
                    } else if (value == 'duplicate') {
                      _duplicatePlan(plan);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                    PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Chip(
                  label: Text(plan.category.toString().split('.').last),
                  backgroundColor: Colors.blue.shade50,
                  labelStyle: TextStyle(color: Colors.blue),
                ),
                SizedBox(width: 8),
                if (plan.signatureEnabled)
                  Chip(
                    avatar: Icon(Icons.check_circle, size: 16, color: Colors.green),
                    label: Text('Signature: On'),
                    backgroundColor: Colors.green.shade50,
                    labelStyle: TextStyle(color: Colors.green),
                  ),
              ],
            ),
            SizedBox(height: 12),
            _buildInfoRow(Icons.dialpad, 'USSD', plan.ussdCode),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildInfoRow(Icons.sell, 'Selling', 'KES ${plan.sellingPrice}')),
                Expanded(child: _buildInfoRow(Icons.price_check, 'Safaricom', 'KES ${plan.safaricomPrice}')),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildInfoRow(Icons.sim_card, 'Execute', 'SIM ${plan.executeSim}')),
                Expanded(child: _buildInfoRow(Icons.notifications, 'Notify', 'SIM ${plan.notificationSim}')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  Future<void> _showAddEditPlanDialog({UssdPlan? plan}) async {
    // Navigate to a full screen form or show a large dialog
    // For simplicity, I'll use a dialog here, but a full screen is better for complex forms
    await showDialog(
      context: context,
      builder: (context) => AddEditPlanDialog(
        initialPlan: plan,
        onSave: (newPlan) async {
          try {
            if (plan == null) {
              await _ussdPlansService.createPlan(newPlan);
            } else {
              await _ussdPlansService.updatePlan(newPlan);
            }
            _loadPlans();
            Navigator.pop(context);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to save plan: $e')),
            );
          }
        },
      ),
    );
  }

  Future<void> _deletePlan(UssdPlan plan) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Plan?'),
        content: Text('Are you sure you want to delete "${plan.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _ussdPlansService.deletePlan(plan.id!);
        _loadPlans();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete plan: $e')),
        );
      }
    }
  }

  Future<void> _duplicatePlan(UssdPlan plan) async {
    try {
      await _ussdPlansService.duplicatePlan(plan.id!);
      _loadPlans();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Plan duplicated')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to duplicate plan: $e')),
      );
    }
  }

  Future<void> _importPlans() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv', 'xlsx'],
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        final content = await file.readAsString(); // Note: This assumes text/json. For excel, need base64.
        // For simplicity, assuming JSON import for now
        await _ussdPlansService.importPlans('json', content);
        _loadPlans();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Plans imported successfully')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  Future<void> _exportPlans() async {
    try {
      final data = await _ussdPlansService.exportPlans('json');
      final jsonStr = jsonEncode(data);
      // Share the JSON string or save to file
      await Share.share(jsonStr, subject: 'USSD Plans Export');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }
}

class AddEditPlanDialog extends StatefulWidget {
  final UssdPlan? initialPlan;
  final Function(UssdPlan) onSave;

  AddEditPlanDialog({this.initialPlan, required this.onSave});

  @override
  _AddEditPlanDialogState createState() => _AddEditPlanDialogState();
}

class _AddEditPlanDialogState extends State<AddEditPlanDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _ussdCode;
  late double _sellingPrice;
  late double _safaricomPrice;
  UssdCategory _category = UssdCategory.DATA;
  int _executeSim = 1;

  @override
  void initState() {
    super.initState();
    _name = widget.initialPlan?.name ?? '';
    _ussdCode = widget.initialPlan?.ussdCode ?? '';
    _sellingPrice = widget.initialPlan?.sellingPrice ?? 0;
    _safaricomPrice = widget.initialPlan?.safaricomPrice ?? 0;
    _category = widget.initialPlan?.category ?? UssdCategory.DATA;
    _executeSim = widget.initialPlan?.executeSim ?? 1;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialPlan == null ? 'Add Plan' : 'Edit Plan'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: InputDecoration(labelText: 'Plan Name'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
                onSaved: (value) => _name = value!,
              ),
              DropdownButtonFormField<UssdCategory>(
                value: _category,
                decoration: InputDecoration(labelText: 'Category'),
                items: UssdCategory.values.map((c) {
                  return DropdownMenuItem(
                    value: c,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onSaved: (value) => _ussdCode = value!,
                      onChanged: (value) => _ussdCode = value,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.auto_awesome, color: Colors.purple),
                    tooltip: 'AI Auto-Learn',
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => AiUssdLearningScreen()),
                      );
                      if (result != null) {
                        setState(() {
                          _ussdCode = result['ussdCode'];
                          _name = result['suggestedName'];
                          // You could also store the signature here
                        });
                      }
                    },
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _sellingPrice.toString(),
                      decoration: InputDecoration(labelText: 'Selling Price'),
                      keyboardType: TextInputType.number,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onSaved: (value) => _sellingPrice = double.parse(value!),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _safaricomPrice.toString(),
                      decoration: InputDecoration(labelText: 'Safaricom Price'),
                      keyboardType: TextInputType.number,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                      onSaved: (value) => _safaricomPrice = double.parse(value!),
                    ),
                  ),
                ],
              ),
              DropdownButtonFormField<int>(
                value: _executeSim,
                decoration: InputDecoration(labelText: 'Execute SIM'),
                items: [1, 2].map((s) {
                  return DropdownMenuItem(
                    value: s,
                    child: Text('SIM $s'),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _executeSim = value!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              _formKey.currentState!.save();
              final newPlan = UssdPlan(
                id: widget.initialPlan?.id,
                name: _name,
                category: _category,
                ussdCode: _ussdCode,
                ussdType: widget.initialPlan?.ussdType ?? UssdType.simple,
                sellingPrice: _sellingPrice,
                safaricomPrice: _safaricomPrice,
                paymentMode: widget.initialPlan?.paymentMode ?? PaymentMode.TILL_SIM,
                executeSim: _executeSim,
              );
              widget.onSave(newPlan);
            }
          },
          child: Text('Save'),
        ),
      ],
    );
  }
}
