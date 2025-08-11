import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import './user_settings.dart';

// Centralized base URL with IP address
const String baseUrl = 'http://172.19.134.49:3000';

// Data models to parse API responses
class DashboardAnalytics {
  final int totalUsers;
  final int activeSubscriptions;
  final double totalRevenue;
  final double averageRating;

  DashboardAnalytics({
    required this.totalUsers,
    required this.activeSubscriptions,
    required this.totalRevenue,
    required this.averageRating,
  });

  factory DashboardAnalytics.fromJson(Map<String, dynamic> json) {
    return DashboardAnalytics(
      totalUsers: json['total_users']?.toInt() ?? 0,
      activeSubscriptions: json['active_subscriptions']?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] ?? 0).toDouble(),
      averageRating: (json['average_rating'] ?? 0).toDouble(),
    );
  }
}

class RevenueData {
  final String label;
  final double arrival;
  final double spending;

  RevenueData(this.label, this.arrival, this.spending);

  factory RevenueData.fromJson(Map<String, dynamic> json) {
    return RevenueData(
      json['label'] ?? '',
      (json['total_amount'] ?? 0).toDouble(),
      (json['total_spending'] ?? 0).toDouble(),
    );
  }
}

class UserGrowthData {
  final String month;
  final int userCount;

  UserGrowthData(this.month, this.userCount);

  factory UserGrowthData.fromJson(Map<String, dynamic> json) {
    return UserGrowthData(
      json['month'] ?? '',
      (json['user_count'] ?? 0).toInt(),
    );
  }
}

class SubscriptionStatusData {
  final String status;
  final int count;

  SubscriptionStatusData(this.status, this.count);

  factory SubscriptionStatusData.fromJson(Map<String, dynamic> json) {
    return SubscriptionStatusData(
      json['status'] ?? '',
      (json['count'] ?? 0).toInt(),
    );
  }
}

class User {
  final int id;
  String name;
  String email;
  String role;
  final DateTime createdAt;
  final int orderCount;
  final int loginCount;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.orderCount,
    required this.loginCount,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toInt() ?? 0,
      name: json['name'] ?? 'Unknown',
      email: json['email'] ?? 'Unknown',
      role: json['role'] ?? 'user',
      createdAt: DateTime.parse(
          json['created_at'] ?? DateTime.now().toIso8601String()),
      orderCount: json['order_count']?.toInt() ?? 0,
      loginCount: json['login_count']?.toInt() ?? 0,
    );
  }
}

class DashboardScreen extends StatefulWidget {
  final String adminName;

  const DashboardScreen({Key? key, required this.adminName}) : super(key: key);

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardAnalytics? analytics;
  List<RevenueData> revenueData = [];
  List<UserGrowthData> userGrowthData = [];
  List<SubscriptionStatusData> subscriptionStatusData = [];
  List<User> users = [];
  bool isLoading = true;
  bool isLoadingUsers = false;
  String errorMessage = '';
  String selectedPeriod = '7months';
  String searchQuery = '';
  String selectedSort = 'alphabetically';
  Set<String> selectedProducts = {'All Products'};

  @override
  void initState() {
    super.initState();
    fetchInitialData();
    fetchUsers();
    fetchProducts();
  }

  List<String> products = [];

  Future<void> fetchProducts() async {
    try {
      final productsResponse =
          await http.get(Uri.parse('$baseUrl/api/products'));
      if (productsResponse.statusCode == 200) {
        setState(() {
          products = (jsonDecode(productsResponse.body) as List)
              .map((data) => data['name'].toString())
              .toList();
          products.insert(0, 'All Products');
        });
      } else {
        throw Exception('Failed to load products');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading products: $e';
      });
    }
  }

  Future<void> fetchInitialData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final analyticsResponse =
          await http.get(Uri.parse('$baseUrl/api/dashboard-analytics'));
      if (analyticsResponse.statusCode == 200) {
        setState(() {
          analytics =
              DashboardAnalytics.fromJson(jsonDecode(analyticsResponse.body));
        });
      } else {
        throw Exception('Failed to load dashboard analytics');
      }

      final revenueResponse = await http
          .get(Uri.parse('$baseUrl/api/revenue-report?period=$selectedPeriod'));
      if (revenueResponse.statusCode == 200) {
        setState(() {
          revenueData = (jsonDecode(revenueResponse.body) as List)
              .map((data) => RevenueData.fromJson(data))
              .toList();
        });
      } else {
        throw Exception('Failed to load revenue report');
      }

      final userGrowthResponse =
          await http.get(Uri.parse('$baseUrl/api/user-growth'));
      if (userGrowthResponse.statusCode == 200) {
        setState(() {
          userGrowthData = (jsonDecode(userGrowthResponse.body) as List)
              .map((data) => UserGrowthData.fromJson(data))
              .toList();
        });
      } else {
        throw Exception('Failed to load user growth data');
      }

      final subscriptionStatusResponse =
          await http.get(Uri.parse('$baseUrl/api/subscription-status'));
      if (subscriptionStatusResponse.statusCode == 200) {
        setState(() {
          subscriptionStatusData =
              (jsonDecode(subscriptionStatusResponse.body) as List)
                  .map((data) => SubscriptionStatusData.fromJson(data))
                  .toList();
        });
      } else {
        throw Exception('Failed to load subscription status data');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error: $e';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchUsers() async {
    setState(() {
      isLoadingUsers = true;
    });

    try {
      final productQuery =
          selectedProducts.contains('All Products') || selectedProducts.isEmpty
              ? ''
              : selectedProducts.join(',');
      final usersResponse = await http.get(Uri.parse(
          '$baseUrl/api/users?search=$searchQuery&sort=$selectedSort&product=$productQuery'));
      if (usersResponse.statusCode == 200) {
        setState(() {
          users = (jsonDecode(usersResponse.body) as List)
              .map((data) => User.fromJson(data))
              .toList();
        });
      } else {
        throw Exception('Failed to load users: ${usersResponse.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading users: $e';
      });
    } finally {
      setState(() {
        isLoadingUsers = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Text(
              'Dashboard',
              style: GoogleFonts.poppins(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
            Spacer(),
            CircleAvatar(
              backgroundColor: Colors.grey[300],
              child: Icon(Icons.person, color: Colors.grey),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isLoading
            ? Center(child: CircularProgressIndicator())
            : errorMessage.isNotEmpty
                ? Center(
                    child:
                        Text(errorMessage, style: TextStyle(color: Colors.red)))
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good morning, ${widget.adminName}',
                          style: GoogleFonts.poppins(
                              fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Welcome to the Streaming Dashboard!',
                          style: GoogleFonts.poppins(color: Colors.grey),
                        ),
                        SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DashboardCard(
                              title: 'Total Users',
                              value: analytics?.totalUsers.toString() ?? '0',
                              comparison: 'Compared to last year',
                              color: Colors.green,
                            ),
                            DashboardCard(
                              title: 'Active Subscriptions',
                              value:
                                  analytics?.activeSubscriptions.toString() ??
                                      '0',
                              comparison: 'Compared to last month',
                              color: Colors.green,
                            ),
                            DashboardCard(
                              title: 'Total Revenue',
                              value:
                                  '\$${analytics?.totalRevenue.toStringAsFixed(0) ?? '0'}',
                              comparison: 'Compared to last year',
                              color: Colors.red,
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: Container(
                                padding: EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.2),
                                      spreadRadius: 5,
                                      blurRadius: 7,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Revenue',
                                          style: GoogleFonts.poppins(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        Container(
                                          height: 48,
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.grey[300]!),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.grey
                                                    .withOpacity(0.1),
                                                spreadRadius: 2,
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: DropdownButton<String>(
                                            value: selectedPeriod,
                                            underline: SizedBox(),
                                            items: [
                                              DropdownMenuItem(
                                                value: '7months',
                                                child: Text('Last 7 Months',
                                                    style:
                                                        GoogleFonts.poppins()),
                                              ),
                                              DropdownMenuItem(
                                                value: '7years',
                                                child: Text('Last 7 Years',
                                                    style:
                                                        GoogleFonts.poppins()),
                                              ),
                                            ],
                                            onChanged: (value) {
                                              setState(() {
                                                selectedPeriod = value!;
                                                fetchInitialData();
                                              });
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 10),
                                    Container(
                                      height: 200,
                                      child: revenueData.isEmpty
                                          ? Center(
                                              child: Text(
                                                  'No revenue data available'))
                                          : BarChart(
                                              BarChartData(
                                                alignment: BarChartAlignment
                                                    .spaceAround,
                                                maxY: revenueData
                                                        .map((data) => data
                                                                    .arrival >
                                                                data.spending
                                                            ? data.arrival
                                                            : data.spending)
                                                        .reduce((a, b) =>
                                                            a > b ? a : b) *
                                                    1.3,
                                                barTouchData: BarTouchData(
                                                  enabled: true,
                                                  touchTooltipData:
                                                      BarTouchTooltipData(
                                                    tooltipBgColor: Colors
                                                        .grey[800]!
                                                        .withOpacity(0.9),
                                                    tooltipPadding:
                                                        EdgeInsets.all(8),
                                                    tooltipMargin: 8,
                                                    getTooltipItem: (group,
                                                        groupIndex,
                                                        rod,
                                                        rodIndex) {
                                                      final value = rod.toY
                                                          .toStringAsFixed(2);
                                                      final type = rodIndex == 0
                                                          ? 'Revenue'
                                                          : 'Spending';
                                                      return BarTooltipItem(
                                                        '$type: \$${value}',
                                                        TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                                titlesData: FlTitlesData(
                                                  bottomTitles: AxisTitles(
                                                    sideTitles: SideTitles(
                                                      showTitles: true,
                                                      reservedSize: 30,
                                                      getTitlesWidget:
                                                          (value, meta) {
                                                        return Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  top: 8.0),
                                                          child: Text(
                                                            revenueData[value
                                                                    .toInt()]
                                                                .label,
                                                            style: TextStyle(
                                                                fontSize: 9,
                                                                color: Colors
                                                                    .grey[700]),
                                                            textAlign: TextAlign
                                                                .center,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  leftTitles: AxisTitles(
                                                    sideTitles: SideTitles(
                                                      showTitles: true,
                                                      interval: 500,
                                                      reservedSize: 40,
                                                      getTitlesWidget:
                                                          (value, meta) {
                                                        return Text(
                                                          '\$${value.toInt()}',
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              color: Colors
                                                                  .grey[700]),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  topTitles: AxisTitles(
                                                      sideTitles: SideTitles(
                                                          showTitles: false)),
                                                  rightTitles: AxisTitles(
                                                      sideTitles: SideTitles(
                                                          showTitles: false)),
                                                ),
                                                borderData:
                                                    FlBorderData(show: false),
                                                gridData:
                                                    FlGridData(show: false),
                                                barGroups: revenueData
                                                    .asMap()
                                                    .entries
                                                    .map((entry) {
                                                  int index = entry.key;
                                                  RevenueData data =
                                                      entry.value;
                                                  return BarChartGroupData(
                                                    x: index,
                                                    barRods: [
                                                      BarChartRodData(
                                                        toY: data.arrival,
                                                        color: Colors.blue,
                                                        width: 20,
                                                        borderRadius:
                                                            BorderRadius.zero,
                                                      ),
                                                      BarChartRodData(
                                                        toY: data.spending,
                                                        color:
                                                            Colors.blue[900]!,
                                                        width: 20,
                                                        borderRadius:
                                                            BorderRadius.zero,
                                                      ),
                                                    ],
                                                    barsSpace: 6,
                                                  );
                                                }).toList(),
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: 20),
                            Expanded(
                              flex: 1,
                              child: Container(
                                padding: EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.2),
                                      spreadRadius: 5,
                                      blurRadius: 7,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'User Growth (Last 12 Months)',
                                          style: GoogleFonts.poppins(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 48),
                                      ],
                                    ),
                                    SizedBox(height: 10),
                                    Container(
                                      height: 200,
                                      child: userGrowthData.isEmpty
                                          ? Center(
                                              child: Text(
                                                  'No user growth data available'))
                                          : LineChart(
                                              LineChartData(
                                                gridData:
                                                    FlGridData(show: false),
                                                titlesData: FlTitlesData(
                                                  bottomTitles: AxisTitles(
                                                    sideTitles: SideTitles(
                                                      showTitles: true,
                                                      reservedSize: 30,
                                                      getTitlesWidget:
                                                          (value, meta) {
                                                        if (value.toInt() < 0 ||
                                                            value.toInt() >=
                                                                userGrowthData
                                                                    .length) {
                                                          return SizedBox
                                                              .shrink();
                                                        }
                                                        String monthLabel =
                                                            userGrowthData[value
                                                                    .toInt()]
                                                                .month
                                                                .split(' ')[0];
                                                        return Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  top: 8.0),
                                                          child: Text(
                                                            monthLabel,
                                                            style: TextStyle(
                                                                fontSize: 9,
                                                                color: Colors
                                                                    .grey[700]),
                                                            textAlign: TextAlign
                                                                .center,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  leftTitles: AxisTitles(
                                                    sideTitles: SideTitles(
                                                      showTitles: true,
                                                      reservedSize: 40,
                                                      getTitlesWidget:
                                                          (value, meta) {
                                                        return Text(
                                                          value
                                                              .toInt()
                                                              .toString(),
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              color: Colors
                                                                  .grey[700]),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  topTitles: AxisTitles(
                                                      sideTitles: SideTitles(
                                                          showTitles: false)),
                                                  rightTitles: AxisTitles(
                                                      sideTitles: SideTitles(
                                                          showTitles: false)),
                                                ),
                                                borderData:
                                                    FlBorderData(show: false),
                                                lineTouchData: LineTouchData(
                                                  enabled: true,
                                                  touchTooltipData:
                                                      LineTouchTooltipData(
                                                    tooltipBgColor: Colors
                                                        .grey[800]!
                                                        .withOpacity(0.9),
                                                    tooltipPadding:
                                                        EdgeInsets.all(8),
                                                    tooltipMargin: 8,
                                                    getTooltipItems:
                                                        (List<LineBarSpot>
                                                            touchedSpots) {
                                                      return touchedSpots
                                                          .map((spot) {
                                                        final month =
                                                            userGrowthData[spot
                                                                    .x
                                                                    .toInt()]
                                                                .month;
                                                        final userCount =
                                                            spot.y.toInt();
                                                        return LineTooltipItem(
                                                          '$month: $userCount users',
                                                          TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        );
                                                      }).toList();
                                                    },
                                                  ),
                                                ),
                                                lineBarsData: [
                                                  LineChartBarData(
                                                    spots: userGrowthData
                                                        .asMap()
                                                        .entries
                                                        .map((entry) {
                                                      return FlSpot(
                                                          entry.key.toDouble(),
                                                          entry.value.userCount
                                                              .toDouble());
                                                    }).toList(),
                                                    isCurved: false,
                                                    color: Colors.blue,
                                                    barWidth: 3,
                                                    dotData:
                                                        FlDotData(show: true),
                                                    belowBarData: BarAreaData(
                                                        show: false),
                                                  ),
                                                ],
                                                minX: 0,
                                                maxX:
                                                    (userGrowthData.length - 1)
                                                        .toDouble(),
                                                minY: 0,
                                                maxY: userGrowthData
                                                        .map((data) =>
                                                            data.userCount)
                                                        .reduce((a, b) =>
                                                            a > b ? a : b)
                                                        .toDouble() *
                                                    1.3,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.2),
                                      spreadRadius: 5,
                                      blurRadius: 7,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Subscription Status',
                                      style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    SizedBox(height: 10),
                                    subscriptionStatusData.isEmpty
                                        ? Center(
                                            child: Text(
                                                'No subscription status data available'))
                                        : Column(
                                            children: subscriptionStatusData
                                                .map((statusData) {
                                              final totalSubscriptions =
                                                  subscriptionStatusData
                                                      .map((data) => data.count)
                                                      .reduce((a, b) => a + b);
                                              final percentage =
                                                  totalSubscriptions > 0
                                                      ? (statusData.count /
                                                              totalSubscriptions) *
                                                          100
                                                      : 0.0;
                                              final progress =
                                                  totalSubscriptions > 0
                                                      ? statusData.count /
                                                          totalSubscriptions
                                                      : 0.0;

                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 8.0),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          statusData.status,
                                                          style: GoogleFonts
                                                              .poppins(
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .black),
                                                        ),
                                                        Text(
                                                          '${percentage.toStringAsFixed(1)}%',
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 14,
                                                            color: Colors.green,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    SizedBox(height: 4),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Count: ${statusData.count}',
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 14,
                                                            color: Colors
                                                                .grey[800],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    SizedBox(height: 4),
                                                    LinearProgressIndicator(
                                                      value: progress,
                                                      backgroundColor:
                                                          Colors.grey[300],
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                                  Color>(
                                                              Colors.blue),
                                                      minHeight: 8,
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.2),
                                spreadRadius: 5,
                                blurRadius: 7,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Users',
                                style: GoogleFonts.poppins(
                                    fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      decoration: InputDecoration(
                                        hintText: 'Search by name...',
                                        hintStyle:
                                            GoogleFonts.poppins(fontSize: 14),
                                        prefixIcon: Icon(Icons.search,
                                            color: Colors.grey),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                              color: Colors.grey[300]!),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                              color: Colors.grey[300]!),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide:
                                              BorderSide(color: Colors.blue),
                                        ),
                                      ),
                                      onSubmitted: (value) {
                                        setState(() {
                                          searchQuery = value;
                                          selectedSort = 'alphabetically';
                                          fetchUsers();
                                        });
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Container(
                                    height: 48,
                                    constraints: BoxConstraints(minHeight: 48),
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border:
                                          Border.all(color: Colors.grey[300]!),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.1),
                                          spreadRadius: 2,
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: DropdownButton<String>(
                                      value: selectedSort,
                                      underline: SizedBox(),
                                      items: [
                                        DropdownMenuItem(
                                          value: 'show_all',
                                          child: Text('Show All',
                                              style: GoogleFonts.poppins()),
                                        ),
                                        DropdownMenuItem(
                                          value: 'alphabetically',
                                          child: Text('Sort Alphabetically',
                                              style: GoogleFonts.poppins()),
                                        ),
                                        DropdownMenuItem(
                                          value: 'by_date',
                                          child: Text('Sort by Date',
                                              style: GoogleFonts.poppins()),
                                        ),
                                      ],
                                      onChanged: (value) {
                                        setState(() {
                                          if (value == 'show_all') {
                                            searchQuery = '';
                                            selectedSort = 'alphabetically';
                                          } else {
                                            selectedSort = value!;
                                          }
                                          fetchUsers();
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10),
                              products.isEmpty
                                  ? SizedBox.shrink()
                                  : SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: SegmentedButton<String>(
                                        segments: products.map((product) {
                                          return ButtonSegment<String>(
                                            value: product,
                                            label: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  product,
                                                  style: GoogleFonts.poppins(
                                                      fontSize: 12),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                        selected: selectedProducts,
                                        multiSelectionEnabled: false,
                                        onSelectionChanged: (newSelection) {
                                          setState(() {
                                            selectedProducts = newSelection;
                                            if (newSelection.isEmpty) {
                                              selectedProducts = {
                                                'All Products'
                                              };
                                            }
                                            fetchUsers();
                                          });
                                        },
                                        style: ButtonStyle(
                                          backgroundColor: WidgetStateProperty
                                              .resolveWith<Color>(
                                            (states) {
                                              if (states.contains(
                                                  WidgetState.selected)) {
                                                return Colors.blue;
                                              }
                                              return Colors.grey[200]!;
                                            },
                                          ),
                                          foregroundColor: WidgetStateProperty
                                              .resolveWith<Color>(
                                            (states) {
                                              if (states.contains(
                                                  WidgetState.selected)) {
                                                return Colors.white;
                                              }
                                              return Colors.black;
                                            },
                                          ),
                                          shape: WidgetStateProperty
                                              .resolveWith<OutlinedBorder>(
                                            (states) {
                                              if (states.contains(
                                                  WidgetState.selected)) {
                                                return RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  side: BorderSide(
                                                    color: Colors.blueAccent,
                                                    width: 2,
                                                  ),
                                                );
                                              }
                                              return RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                side: BorderSide(
                                                  color: Colors.grey[400]!,
                                                  width: 1,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                              SizedBox(height: 10),
                              isLoadingUsers
                                  ? Center(child: CircularProgressIndicator())
                                  : users.isEmpty
                                      ? Center(
                                          child: Text('No users available'))
                                      : ListView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              NeverScrollableScrollPhysics(),
                                          itemCount: users.length,
                                          itemBuilder: (context, index) {
                                            final user1 = users[index];
                                            return UserCard(
                                              user: user1,
                                              onNameTap: () async {
                                                final result =
                                                    await Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        UserSettings(
                                                            user: user1),
                                                  ),
                                                );
                                                if (result == true) {
                                                  // Refresh all data
                                                  fetchInitialData();
                                                  fetchUsers();
                                                  fetchProducts();
                                                }
                                              },
                                            );
                                          },
                                        ),
                            ],
                          ),
                        ),
                        // Footer Container
                        Container(
                          margin: EdgeInsets.only(top: 20),
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.2),
                                spreadRadius: 5,
                                blurRadius: 7,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Contact Us',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.business,
                                      color: Colors.blue[900], size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Company Name: StreamVibe Inc.',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.email,
                                      color: Colors.blue[900], size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Email: support@streamvibe.com',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.phone,
                                      color: Colors.blue[900], size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Contact: +1 (555) 123-4567',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 16),
                              Divider(color: Colors.grey[300]),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.code,
                                      color: Colors.blue[900], size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Design and Development by Muhammad Sumair, Usama, Talha Razzaq',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final String comparison;
  final Color color;

  DashboardCard({
    required this.title,
    required this.value,
    required this.comparison,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 8),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 5,
              blurRadius: 7,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Text(
                  value,
                  style: GoogleFonts.poppins(
                      fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 10),
            Text(
              comparison,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class UserCard extends StatelessWidget {
  final User user;
  final VoidCallback? onNameTap;

  UserCard({required this.user, this.onNameTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onNameTap,
      child: Card(
        color: Colors.white,
        elevation: 2,
        margin: EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.blue[100],
                child: Text(
                  user.name[0].toUpperCase(),
                  style: TextStyle(fontSize: 24, color: Colors.blue[900]),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[900],
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      user.email,
                      style: GoogleFonts.poppins(
                          fontSize: 14, color: Colors.grey[600]),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Chip(
                          label: Text(
                            user.role.toUpperCase(),
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: Colors.white),
                          ),
                          backgroundColor: Colors.blue,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Joined: ${DateFormat('MMM dd, yyyy').format(user.createdAt)}',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.subscriptions, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(
                          '${user.orderCount} Subscriptions',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.grey[800]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
