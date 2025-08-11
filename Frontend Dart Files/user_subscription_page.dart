import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:developer' as developer;

// Centralized base URL with IP address
const String baseUrl = 'http://172.19.134.49:3000';

class UserSubscriptionPage extends StatefulWidget {
  final int userId;
  final String userName;

  UserSubscriptionPage({
    required this.userId,
    required this.userName,
  });

  @override
  _UserSubscriptionPageState createState() => _UserSubscriptionPageState();
}

class _UserSubscriptionPageState extends State<UserSubscriptionPage> {
  List<Map<String, dynamic>> products = [];
  String? selectedProduct;
  List<Map<String, dynamic>> plans = [];
  String productDescription = '';
  bool isLoadingProducts = true;
  bool isLoadingPlans = false;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    try {
      var url = Uri.parse('$baseUrl/api/products');
      var response = await http.get(url);
      developer.log(
          'Products API Response: ${response.statusCode} - ${response.body}');
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            products = List<Map<String, dynamic>>.from(data);
            if (products.isNotEmpty) {
              selectedProduct = products[0]['name'];
              productDescription =
                  products[0]['description'] ?? 'No description available';
              fetchPlans(selectedProduct!);
            } else {
              productDescription = 'No products available';
            }
            isLoadingProducts = false;
          });
        } else {
          setState(() {
            products = [];
            productDescription = 'Invalid data format from API';
            isLoadingProducts = false;
          });
        }
      } else {
        setState(() {
          products = [];
          productDescription =
              'Failed to load products (Status: ${response.statusCode})';
          isLoadingProducts = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load products')),
        );
      }
    } catch (e) {
      developer.log('Products Fetch Error: $e');
      setState(() {
        products = [];
        productDescription = 'Network error: Please try again';
        isLoadingProducts = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Network error: Please try again')),
      );
    }
  }

  Future<void> fetchPlans(String productName) async {
    setState(() {
      isLoadingPlans = true;
      plans = [];
    });

    try {
      var url = Uri.parse('$baseUrl/api/plans?product=$productName');
      var response = await http.get(url);
      developer
          .log('Plans API Response: ${response.statusCode} - ${response.body}');
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            plans = List<Map<String, dynamic>>.from(data);
            isLoadingPlans = false;
          });
        } else {
          setState(() {
            plans = [];
            isLoadingPlans = false;
          });
        }
      } else {
        setState(() {
          plans = [];
          isLoadingPlans = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load plans')),
        );
      }
    } catch (e) {
      developer.log('Plans Fetch Error: $e');
      setState(() {
        plans = [];
        isLoadingPlans = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Network error: Please try again')),
      );
    }
  }

  void _showPaymentBottomSheet(
      BuildContext context, Map<String, dynamic> plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return Container(
          width: MediaQuery.of(context).size.width,
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.monetization_on,
                color: Colors.green,
                size: 50,
              ),
              SizedBox(height: 10),
              Text(
                'Pay for ${plan['name']}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Amount to Pay: \$${plan['price']}',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  DateTime startDate = DateTime.now();
                  DateTime endDate =
                      startDate.add(Duration(days: plan['duration_days']));

                  try {
                    var url = Uri.parse('$baseUrl/subscribe');
                    var response = await http.post(
                      url,
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({
                        'userId': widget.userId,
                        'planId': plan['id'],
                        'startDate': startDate.toIso8601String(),
                        'endDate': endDate.toIso8601String(),
                        'amount': plan['price'],
                        'method': 'credit_card',
                      }),
                    );

                    var responseData = jsonDecode(response.body);

                    if (response.statusCode == 201 &&
                        responseData['status'] == 'success') {
                      Navigator.pop(context); // Close the bottom sheet
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (BuildContext context) {
                          return AlertDialog(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 60,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'Subscription Successful',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'You have subscribed to ${plan['name']}!',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        },
                      );

                      await Future.delayed(Duration(seconds: 2));
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context); // Close the dialog
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(responseData['message'] ??
                                'Failed to subscribe')),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Network error: Please try again')),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[900],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 15, horizontal: 30),
                ),
                child: Text(
                  'Pay Amount',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlanCard(
      Map<String, dynamic> plan, Color backgroundColor, bool isHighlighted) {
    return Container(
      width: 300,
      margin: EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (isHighlighted)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.star,
                color: Colors.yellow,
                size: 40,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  plan['name'],
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: backgroundColor == Colors.white
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  '\$${plan['price']}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: backgroundColor == Colors.white
                        ? Colors.black
                        : Colors.white,
                  ),
                ),
                Text(
                  'per user / ${plan['name'].toLowerCase().contains('weekly') ? 'week' : plan['name'].toLowerCase().contains('monthly') ? 'month' : 'year'}',
                  style: TextStyle(
                    fontSize: 16,
                    color: backgroundColor == Colors.white
                        ? Colors.grey[600]
                        : Colors.white70,
                  ),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => _showPaymentBottomSheet(context, plan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 15, horizontal: 30),
                  ),
                  child: Text(
                    'Get Started',
                    style: TextStyle(
                      color: Colors.blue[900],
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductBox(Map<String, dynamic> product) {
    bool isSelected = selectedProduct == product['name'];
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedProduct = product['name'];
          productDescription =
              product['description'] ?? 'No description available';
          fetchPlans(product['name']);
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue[700] : Colors.blue[300],
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            product['name'],
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.black),
        title: Text(
          'Select a Product',
          style: TextStyle(
            color: Colors.black,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Container(
          color: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Grid
              isLoadingProducts
                  ? Center(child: CircularProgressIndicator())
                  : products.isEmpty
                      ? Center(child: Text(productDescription))
                      : Container(
                          height: 340,
                          child: GridView.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 8,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 1,
                            ),
                            itemCount:
                                products.length > 15 ? 15 : products.length,
                            itemBuilder: (context, index) {
                              return _buildProductBox(products[index]);
                            },
                          ),
                        ),
              SizedBox(height: 20),
              // Product Description Heading and Text
              Text(
                'Product Description',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 10),
              Text(
                productDescription,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.left,
              ),
              SizedBox(height: 20),
              // Plans Display
              isLoadingPlans
                  ? Center(child: CircularProgressIndicator())
                  : plans.isEmpty
                      ? Center(
                          child: Text('No plans available for this product'))
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: plans.asMap().entries.map((entry) {
                              int index = entry.key;
                              Map<String, dynamic> plan = entry.value;
                              Color backgroundColor;
                              bool isHighlighted = false;

                              if (index == 0) {
                                backgroundColor = Colors.grey[800]!; // Weekly
                              } else if (index == 1) {
                                backgroundColor = Colors.white; // Monthly
                              } else {
                                backgroundColor = Colors.blue[900]!; // Yearly
                                isHighlighted = true;
                              }

                              return _buildPlanCard(
                                  plan, backgroundColor, isHighlighted);
                            }).toList(),
                          ),
                        ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
