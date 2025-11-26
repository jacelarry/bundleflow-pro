import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/analytics_service.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  @override
  _AnalyticsDashboardScreenState createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();
  bool _isLoading = true;
  Map<String, dynamic>? _dashboardStats;
  List<Map<String, dynamic>>? _chartData;
  String _chartRange = 'week';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _analyticsService.getDashboardStats();
      final chart = await _analyticsService.getRevenueChartData(_chartRange);
      setState(() {
        _dashboardStats = stats;
        _chartData = chart;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _dashboardStats == null
              ? Center(child: Text('Failed to load data'))
              : SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildOverviewCards(),
                      SizedBox(height: 24),
                      _buildRevenueChart(),
                      SizedBox(height: 24),
                      _buildTopPlans(),
                      SizedBox(height: 24),
                      _buildRecentTransactions(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildOverviewCards() {
    final overview = _dashboardStats!['overview'];
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Revenue',
                'KES ${overview['revenue']}',
                Icons.attach_money,
                Colors.green,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Profit',
                'KES ${overview['profit']}',
                Icons.trending_up,
                Colors.blue,
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Transactions',
                '${overview['totalTransactions']}',
                Icons.receipt_long,
                Colors.orange,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Success Rate',
                '${(overview['successRate'] as num).toStringAsFixed(1)}%',
                Icons.check_circle,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueChart() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Revenue Trend',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                DropdownButton<String>(
                  value: _chartRange,
                  items: [
                    DropdownMenuItem(value: 'week', child: Text('Last 7 Days')),
                    DropdownMenuItem(value: 'month', child: Text('Last 30 Days')),
                  ],
                  onChanged: (value) {
                    setState(() => _chartRange = value!);
                    _loadData();
                  },
                ),
              ],
            ),
            SizedBox(height: 24),
            Container(
              height: 200,
              child: _chartData == null || _chartData!.isEmpty
                  ? Center(child: Text('No data available'))
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 && value.toInt() < _chartData!.length) {
                                  final date = _chartData![value.toInt()]['date'] as String;
                                  return Text(
                                    date.substring(5), // Show MM-DD
                                    style: TextStyle(fontSize: 10),
                                  );
                                }
                                return Text('');
                              },
                            ),
                          ),
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: _chartData!.asMap().entries.map((e) {
                              return FlSpot(e.key.toDouble(), (e.value['amount'] as num).toDouble());
                            }).toList(),
                            isCurved: true,
                            color: Colors.blue,
                            barWidth: 3,
                            dotData: FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.blue.withOpacity(0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopPlans() {
    final plans = _dashboardStats!['topPlans'] as List;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Performing Plans',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            ...plans.map((plan) => Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(plan['name']),
                  subtitle: Text('KES ${plan['sellingPrice']}'),
                  trailing: Chip(
                    label: Text('${plan['count']} sold'),
                    backgroundColor: Colors.blue.shade50,
                  ),
                ),
                Divider(),
              ],
            )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    final transactions = _dashboardStats!['recentTransactions'] as List;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Transactions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            ...transactions.map((tx) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: tx['status'] == 'COMPLETED' ? Colors.green.shade100 : Colors.red.shade100,
                child: Icon(
                  tx['status'] == 'COMPLETED' ? Icons.check : Icons.close,
                  color: tx['status'] == 'COMPLETED' ? Colors.green : Colors.red,
                  size: 16,
                ),
              ),
              title: Text(tx['ussdPlan']['name']),
              subtitle: Text(tx['client']['msisdn']),
              trailing: Text(
                'KES ${tx['bundlePrice']}',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }
}
