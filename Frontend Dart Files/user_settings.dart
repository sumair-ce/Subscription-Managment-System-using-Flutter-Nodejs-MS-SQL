import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dashboard_screen.dart'; // Import User class from dashboard_screen.dart

// Plan model
class Plan {
  final int id;
  final String name;
  final double price;

  Plan({required this.id, required this.name, required this.price});

  factory Plan.fromJson(Map<String, dynamic> json) {
    return Plan(
      id: json['id'] is int ? json['id'] : 0,
      name: json['name']?.toString() ?? 'Unknown',
      price: (json['price'] is num ? json['price'] : 0.0).toDouble(),
    );
  }
}

// Subscription model
class Subscription {
  final int id;
  final int planId;
  final String planName;
  final double price;
  final int durationDays;
  final String status;
  final DateTime startDate;
  final DateTime endDate;

  Subscription({
    required this.id,
    required this.planId,
    required this.planName,
    required this.price,
    required this.durationDays,
    required this.status,
    required this.startDate,
    required this.endDate,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    try {
      return Subscription(
        id: json['id'] is int ? json['id'] : 0,
        planId: json['plan_id'] is int ? json['plan_id'] : 0,
        planName: json['plan_name']?.toString() ?? 'Unknown',
        price: (json['price'] is num ? json['price'] : 0.0).toDouble(),
        durationDays: json['duration_days'] is int ? json['duration_days'] : 0,
        status: json['status']?.toString() ?? 'inactive',
        startDate: DateTime.tryParse(json['start_date']?.toString() ?? '') ??
            DateTime.now(),
        endDate: DateTime.tryParse(json['end_date']?.toString() ?? '') ??
            DateTime.now(),
      );
    } catch (e) {
      print('Error parsing Subscription JSON: $json, Error: $e');
      rethrow;
    }
  }

  String get formattedStatus => status.isNotEmpty
      ? '${status[0].toUpperCase()}${status.substring(1)}'
      : 'Inactive';
}

// Payment model
class Payment {
  final int id;
  final double amount;
  final String method;
  final String status;
  final DateTime timestamp;
  final int? subscriptionId;
  final String? planName;
  final double? price;
  final int? durationDays;

  Payment({
    required this.id,
    required this.amount,
    required this.method,
    required this.status,
    required this.timestamp,
    this.subscriptionId,
    this.planName,
    this.price,
    this.durationDays,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    try {
      return Payment(
        id: json['id'] is int ? json['id'] : 0,
        amount: (json['amount'] is num ? json['amount'] : 0).toDouble(),
        method: json['method']?.toString() ?? 'Unknown',
        status: json['status']?.toString() ?? 'Unknown',
        timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        subscriptionId:
            json['subscription_id'] is int ? json['subscription_id'] : null,
        planName: json['plan_name']?.toString(),
        price: json['price'] is num ? json['price'].toDouble() : null,
        durationDays:
            json['duration_days'] is int ? json['duration_days'] : null,
      );
    } catch (e) {
      print('Error parsing Payment JSON: $json, Error: $e');
      rethrow;
    }
  }

  String get formattedMethod => method.isNotEmpty
      ? '${method[0].toUpperCase()}${method.substring(1)}'
      : 'Unknown';
  String get formattedStatus => status.isNotEmpty
      ? '${status[0].toUpperCase()}${status.substring(1)}'
      : 'Unknown';
}

class UserSettings extends StatefulWidget {
  final User user;

  UserSettings({required this.user});

  @override
  _UserSettingsState createState() => _UserSettingsState();
}

class _UserSettingsState extends State<UserSettings> {
  List<Subscription> _subscriptions = [];
  List<Payment> _payments = [];
  List<Plan> _plans = [];
  bool isLoadingSubscriptions = false;
  bool isLoadingPayments = false;
  bool isLoadingPlans = false;
  bool _hasChanges = false; // Track if changes were made
  String errorMessage = '';
  final String apiBaseUrl = 'http://172.19.134.49:3000';

  // Form controllers for user
  final _userNameController = TextEditingController();
  final _userEmailController = TextEditingController();
  String _userRole = 'user';

  // Map to store controllers for subscriptions and payments
  final Map<int, Map<String, dynamic>> _subscriptionControllers = {};
  final Map<int, Map<String, dynamic>> _paymentControllers = {};

  @override
  void initState() {
    super.initState();
    _userNameController.text = widget.user.name;
    _userEmailController.text = widget.user.email;
    _userRole = widget.user.role;
    _fetchSubscriptions();
    _fetchPayments();
    _fetchPlans();
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _userEmailController.dispose();
    _subscriptionControllers.forEach((key, value) {
      value['plan'].dispose();
      value['status'].dispose();
      value['startDate'].dispose();
      value['endDate'].dispose();
    });
    _paymentControllers.forEach((key, value) {
      value['amount'].dispose();
      value['method'].dispose();
      value['status'].dispose();
      value['timestamp'].dispose();
    });
    super.dispose();
  }

  // Fetch all plans
  Future<void> _fetchPlans() async {
    setState(() {
      isLoadingPlans = true;
      errorMessage = '';
    });

    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/api/plans'))
          .timeout(Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            _plans = data.map((item) => Plan.fromJson(item)).toList();
          });
        } else {
          throw Exception('Unexpected plans response format');
        }
      } else {
        throw Exception('Failed to load plans: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load plans: $e';
      });
    } finally {
      setState(() {
        isLoadingPlans = false;
      });
    }
  }

  // Fetch all subscriptions for the user
  Future<void> _fetchSubscriptions() async {
    setState(() {
      isLoadingSubscriptions = true;
      errorMessage = '';
    });

    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/api/subscriptions/${widget.user.id}'))
          .timeout(Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            _subscriptions =
                data.map((item) => Subscription.fromJson(item)).toList();
            // Initialize controllers for each subscription
            for (var sub in _subscriptions) {
              _subscriptionControllers[sub.id] = {
                'plan': TextEditingController(text: sub.planId.toString()),
                'status': TextEditingController(text: sub.status),
                'startDate': TextEditingController(
                    text: DateFormat('MMM dd, yyyy').format(sub.startDate)),
                'endDate': TextEditingController(
                    text: DateFormat('MMM dd, yyyy').format(sub.endDate)),
                'startDateValue': sub.startDate,
                'endDateValue': sub.endDate,
              };
            }
          });
        } else {
          throw Exception('Unexpected subscriptions response format');
        }
      } else {
        throw Exception('Failed to load subscriptions: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load subscriptions: $e';
      });
    } finally {
      setState(() {
        isLoadingSubscriptions = false;
      });
    }
  }

  Future<void> _fetchPayments() async {
    setState(() {
      isLoadingPayments = true;
      errorMessage = '';
    });

    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/api/payments/${widget.user.id}'))
          .timeout(Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            _payments = data.map((item) => Payment.fromJson(item)).toList();
            // Initialize controllers for each payment
            for (var payment in _payments) {
              // Sanitize the payment method
              String sanitizedMethod = payment.method;
              if (!['credit_card', 'paypal', 'bank_transfer']
                  .contains(sanitizedMethod)) {
                sanitizedMethod =
                    'credit_card'; // Default to 'credit_card' for invalid methods
              }
              _paymentControllers[payment.id] = {
                'amount':
                    TextEditingController(text: payment.amount.toString()),
                'method': TextEditingController(text: sanitizedMethod),
                'status': TextEditingController(text: payment.status),
                'timestamp': TextEditingController(
                    text: DateFormat('MMM dd, yyyy HH:mm')
                        .format(payment.timestamp)),
                'timestampValue': payment.timestamp,
              };
            }
          });
        } else {
          throw Exception('Unexpected payments response format');
        }
      } else {
        throw Exception('Failed to load payments: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load payment history: $e';
      });
    } finally {
      setState(() {
        isLoadingPayments = false;
      });
    }
  }

  // Update user details
  Future<void> _updateUser() async {
    try {
      final response = await http.put(
        Uri.parse('$apiBaseUrl/api/users/${widget.user.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': _userNameController.text,
          'email': _userEmailController.text,
          'role': _userRole,
        }),
      );
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          widget.user.name = _userNameController.text;
          widget.user.email = _userEmailController.text;
          widget.user.role = _userRole;
          _hasChanges = true; // Mark that changes were made
        });
      } else {
        throw Exception('Failed to update user: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to update user: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Update subscription
  Future<void> _updateSubscription(int subId) async {
    try {
      final controllers = _subscriptionControllers[subId]!;
      final response = await http.put(
        Uri.parse('$apiBaseUrl/api/subscriptions/${widget.user.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'plan_id': int.parse(controllers['plan'].text),
          'status': controllers['status'].text,
          'start_date': controllers['startDateValue'].toIso8601String(),
          'end_date': controllers['endDateValue'].toIso8601String(),
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Subscription updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _hasChanges = true; // Mark that changes were made
        });
        _fetchSubscriptions();
      } else {
        throw Exception(
            'Failed to update subscription: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to update subscription: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Update payment
  Future<void> _updatePayment(int paymentId) async {
    try {
      final controllers = _paymentControllers[paymentId]!;
      final response = await http.put(
        Uri.parse('$apiBaseUrl/api/payments/$paymentId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'amount': double.parse(controllers['amount'].text),
          'method': controllers['method'].text,
          'status': controllers['status'].text,
          'timestamp': controllers['timestampValue'].toIso8601String(),
        }),
      );
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _hasChanges = true; // Mark that changes were made
        });
        _fetchPayments();
      } else {
        throw Exception('Failed to update payment: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to update payment: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Neumorphic card widget
  Widget _neumorphicCard({required Widget child, double elevation = 8.0}) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            offset: Offset(elevation, elevation),
            blurRadius: elevation * 2,
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.7),
            offset: Offset(-elevation, -elevation),
            blurRadius: elevation * 2,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: child,
      ),
    );
  }

  // Get color based on status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
      case 'success':
        return Colors.green[100]!;
      case 'inactive':
      case 'failed':
        return Colors.red[100]!;
      case 'canceled':
        return Colors.grey[300]!;
      case 'expired':
        return Colors.orange[100]!;
      case 'pending':
        return Colors.yellow[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  // Custom text field widget
  Widget _customTextField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    bool readOnly = false,
    VoidCallback? onTap,
    String? status,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            onTap: onTap,
            decoration: InputDecoration(
              filled: true,
              fillColor:
                  status != null ? _getStatusColor(status) : Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            style: GoogleFonts.poppins(fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _customDropdown<T>({
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    required String Function(T) displayText,
    required String label,
    String? status,
  }) {
    // Ensure the value is in the items list; if not, use the first item as a fallback
    T validValue = items.contains(value) ? value : items.first;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          DropdownButtonFormField<T>(
            value: validValue,
            items: items
                .map((item) => DropdownMenuItem<T>(
                      value: item,
                      child: Text(
                        displayText(item),
                        style: GoogleFonts.poppins(fontSize: 14),
                      ),
                    ))
                .toList(),
            onChanged: onChanged,
            decoration: InputDecoration(
              filled: true,
              fillColor:
                  status != null ? _getStatusColor(status) : Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.blue[800]),
          onPressed: () => Navigator.pop(context, _hasChanges),
        ),
        title: Text(
          'User Settings',
          style: GoogleFonts.poppins(
            color: Colors.blue[800],
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Details Section
              Text(
                'User Details',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue[900],
                ),
              ),
              SizedBox(height: 16),
              _neumorphicCard(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User ID: ${widget.user.id}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      _customTextField(
                        controller: _userNameController,
                        label: 'Name',
                      ),
                      _customTextField(
                        controller: _userEmailController,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      _customDropdown<String>(
                        value: _userRole,
                        items: ['user', 'admin'],
                        onChanged: (value) {
                          setState(() {
                            _userRole = value!;
                          });
                        },
                        displayText: (role) => role,
                        label: 'Role',
                      ),
                      Text(
                        'Joined: ${DateFormat('MMM dd, yyyy').format(widget.user.createdAt)}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Subscriptions: ${widget.user.orderCount}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Logins: ${widget.user.loginCount}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: _updateUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[800],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                          child: Text(
                            'Save User',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Subscriptions and Payments Section
              SizedBox(height: 24),
              Text(
                'Subscriptions',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue[900],
                ),
              ),
              SizedBox(height: 16),
              if (isLoadingSubscriptions || isLoadingPayments || isLoadingPlans)
                Center(child: CircularProgressIndicator()),
              if (!isLoadingSubscriptions &&
                  !isLoadingPayments &&
                  !isLoadingPlans) ...[
                // Existing Subscriptions
                if (_subscriptions.isEmpty)
                  _neumorphicCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'No subscriptions available',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ),
                ..._subscriptions.map((subscription) {
                  final relatedPayments = _payments
                      .where((payment) =>
                          payment.subscriptionId == subscription.id)
                      .toList();
                  final controllers =
                      _subscriptionControllers[subscription.id]!;
                  return _neumorphicCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Subscription ID: ${subscription.id}',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[800],
                            ),
                          ),
                          SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    subscription.planName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '\$${subscription.price.toStringAsFixed(2)}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${subscription.durationDays} days',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          _customDropdown<String>(
                            value: controllers['status'].text,
                            items: [
                              'active',
                              'inactive',
                              'canceled',
                              'expired'
                            ],
                            onChanged: (value) {
                              setState(() {
                                controllers['status'].text = value!;
                              });
                            },
                            displayText: (status) => status,
                            label: 'Status',
                            status: controllers['status'].text,
                          ),
                          _customTextField(
                            controller: controllers['startDate'],
                            label: 'Start Date',
                            readOnly: true,
                            status: controllers['status'].text,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    controllers['startDateValue'] as DateTime,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) {
                                setState(() {
                                  controllers['startDateValue'] = date;
                                  controllers['startDate'].text =
                                      DateFormat('MMM dd, yyyy').format(date);
                                });
                              }
                            },
                          ),
                          _customTextField(
                            controller: controllers['endDate'],
                            label: 'End Date',
                            readOnly: true,
                            status: controllers['status'].text,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    controllers['endDateValue'] as DateTime,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) {
                                setState(() {
                                  controllers['endDateValue'] = date;
                                  controllers['endDate'].text =
                                      DateFormat('MMM dd, yyyy').format(date);
                                });
                              }
                            },
                          ),
                          SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton(
                              onPressed: () =>
                                  _updateSubscription(subscription.id),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue[800],
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                              ),
                              child: Text(
                                'Save Subscription',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Payments',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[900],
                            ),
                          ),
                          SizedBox(height: 8),
                          if (relatedPayments.isEmpty)
                            Text(
                              'No payments available',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ...relatedPayments.map((payment) {
                            final paymentControllers =
                                _paymentControllers[payment.id]!;
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment ID: ${payment.id}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blue[800],
                                    ),
                                  ),
                                  _customTextField(
                                    controller: paymentControllers['amount'],
                                    label: 'Amount',
                                    keyboardType: TextInputType.number,
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customDropdown<String>(
                                    value: paymentControllers['method'].text,
                                    items: [
                                      'credit_card',
                                      'paypal',
                                      'bank_transfer',
                                      'debit_card'
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        paymentControllers['method'].text =
                                            value!;
                                      });
                                    },
                                    displayText: (method) => method,
                                    label: 'Method',
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customDropdown<String>(
                                    value: paymentControllers['status'].text,
                                    items: ['success', 'pending', 'failed'],
                                    onChanged: (value) {
                                      setState(() {
                                        paymentControllers['status'].text =
                                            value!;
                                      });
                                    },
                                    displayText: (status) => status,
                                    label: 'Status',
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customTextField(
                                    controller: paymentControllers['timestamp'],
                                    label: 'Date',
                                    readOnly: true,
                                    status: paymentControllers['status'].text,
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            paymentControllers['timestampValue']
                                                as DateTime,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime(2100),
                                      );
                                      if (date != null) {
                                        final time = await showTimePicker(
                                          context: context,
                                          initialTime: TimeOfDay.fromDateTime(
                                              paymentControllers[
                                                      'timestampValue']
                                                  as DateTime),
                                        );
                                        if (time != null) {
                                          setState(() {
                                            final newTimestamp = DateTime(
                                              date.year,
                                              date.month,
                                              date.day,
                                              time.hour,
                                              time.minute,
                                            );
                                            paymentControllers[
                                                    'timestampValue'] =
                                                newTimestamp;
                                            paymentControllers['timestamp']
                                                    .text =
                                                DateFormat('MMM dd, yyyy HH:mm')
                                                    .format(newTimestamp);
                                          });
                                        }
                                      }
                                    },
                                  ),
                                  SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _updatePayment(payment.id),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue[800],
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 24, vertical: 12),
                                      ),
                                      child: Text(
                                        'Save Payment',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Divider(),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                }),
                // Unmatched Payments
                if (_subscriptions.isEmpty && _payments.isNotEmpty)
                  _neumorphicCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unmatched Payments',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[800],
                            ),
                          ),
                          SizedBox(height: 8),
                          ..._payments.map((payment) {
                            final paymentControllers =
                                _paymentControllers[payment.id]!;
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment ID: ${payment.id}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blue[800],
                                    ),
                                  ),
                                  _customTextField(
                                    controller: paymentControllers['amount'],
                                    label: 'Amount',
                                    keyboardType: TextInputType.number,
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customDropdown<String>(
                                    value: paymentControllers['method'].text,
                                    items: [
                                      'credit_card',
                                      'paypal',
                                      'bank_transfer'
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        paymentControllers['method'].text =
                                            value!;
                                      });
                                    },
                                    displayText: (method) => method,
                                    label: 'Method',
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customDropdown<String>(
                                    value: paymentControllers['status'].text,
                                    items: ['success', 'pending', 'failed'],
                                    onChanged: (value) {
                                      setState(() {
                                        paymentControllers['status'].text =
                                            value!;
                                      });
                                    },
                                    displayText: (status) => status,
                                    label: 'Status',
                                    status: paymentControllers['status'].text,
                                  ),
                                  _customTextField(
                                    controller: paymentControllers['timestamp'],
                                    label: 'Date',
                                    readOnly: true,
                                    status: paymentControllers['status'].text,
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            paymentControllers['timestampValue']
                                                as DateTime,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime(2100),
                                      );
                                      if (date != null) {
                                        final time = await showTimePicker(
                                          context: context,
                                          initialTime: TimeOfDay.fromDateTime(
                                              paymentControllers[
                                                      'timestampValue']
                                                  as DateTime),
                                        );
                                        if (time != null) {
                                          setState(() {
                                            final newTimestamp = DateTime(
                                              date.year,
                                              date.month,
                                              date.day,
                                              time.hour,
                                              time.minute,
                                            );
                                            paymentControllers[
                                                    'timestampValue'] =
                                                newTimestamp;
                                            paymentControllers['timestamp']
                                                    .text =
                                                DateFormat('MMM dd, yyyy HH:mm')
                                                    .format(newTimestamp);
                                          });
                                        }
                                      }
                                    },
                                  ),
                                  Text(
                                    'Subscription ID: ${payment.subscriptionId ?? 'None'}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _updatePayment(payment.id),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue[800],
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 24, vertical: 12),
                                      ),
                                      child: Text(
                                        'Save Payment',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Divider(),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
              ],
              if (errorMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    errorMessage,
                    style: GoogleFonts.poppins(
                      color: Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
