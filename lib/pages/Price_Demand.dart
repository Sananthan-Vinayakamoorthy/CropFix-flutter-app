import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
// import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:intl/intl.dart';

class PriceDemandForecastPage extends StatefulWidget {
  @override
  _PriceDemandForecastPageState createState() => _PriceDemandForecastPageState();
}

class _PriceDemandForecastPageState extends State<PriceDemandForecastPage> {
  List<ForecastData> _forecastData = [];
  bool _isLoading = false;
  String _errorText = "";
  int _forecastPeriod = 7;

  @override
  void initState() {
    super.initState();
    _loadForecastData();
  }

  Future<void> _loadForecastData() async {
    setState(() {
      _isLoading = true;
      _errorText = "";
    });

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:5000/forecast?periods=$_forecastPeriod'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> forecastList = data['forecast'];

        setState(() {
          _forecastData = forecastList.map((item) => ForecastData.fromJson(item)).toList();
        });
      } else {
        setState(() {
          _errorText = "Failed to load forecast data: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildForecastTable() {
    if (_forecastData.isEmpty) return Container();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [
              DataColumn(label: Text("Date", style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text("Price Forecast", style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text("Price Change %", style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text("Demand Forecast", style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text("Demand Change %", style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: _forecastData.map((data) {
              final priceChangeColor = data.priceChangePercent >= 0 ? Colors.green : Colors.red;
              final demandChangeColor = data.demandChangePercent >= 0 ? Colors.green : Colors.red;

              return DataRow(cells: [
                DataCell(Text(DateFormat('MMM dd').format(data.date))),
                DataCell(Text("\Rs ${data.priceForecast.toStringAsFixed(2)}")),
                DataCell(Text("${data.priceChangePercent.toStringAsFixed(2)}%", style: TextStyle(color: priceChangeColor, fontWeight: FontWeight.bold))),
                DataCell(Text(data.demandForecast.toStringAsFixed(2))),
                DataCell(Text("${data.demandChangePercent.toStringAsFixed(2)}%", style: TextStyle(color: demandChangeColor, fontWeight: FontWeight.bold))),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceChart() {
    if (_forecastData.isEmpty) return Container();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Price Forecast Trend",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 16),
            // Container(
            //   height: 200,
            //   child: SfCartesianChart(
            //     primaryXAxis: CategoryAxis(labelRotation: -45),
            //     primaryYAxis: NumericAxis(numberFormat: NumberFormat.simpleCurrency(decimalDigits: 0, name: 'Rs ')),
            //     series: <ChartSeries>[
            //       LineSeries<ForecastData, String>(
            //         dataSource: _forecastData,
            //         xValueMapper: (ForecastData data, _) => DateFormat('MMM dd').format(data.date),
            //         yValueMapper: (ForecastData data, _) => data.priceForecast,
            //         name: 'Price',
            //         color: Color(0xFF4CAF50),
            //         markerSettings: MarkerSettings(isVisible: true),
            //       )
            //     ],
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  Widget _buildDemandChart() {
    if (_forecastData.isEmpty) return Container();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Demand Forecast Trend",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 16),
            // Container(
            //   height: 200,
            //   child: SfCartesianChart(
            //     primaryXAxis: CategoryAxis(labelRotation: -45),
            //     primaryYAxis: NumericAxis(),
            //     series: <ChartSeries>[
            //       LineSeries<ForecastData, String>(
            //         dataSource: _forecastData,
            //         xValueMapper: (ForecastData data, _) => DateFormat('MMM dd').format(data.date),
            //         yValueMapper: (ForecastData data, _) => data.demandForecast,
            //         name: 'Demand',
            //         color: Color(0xFF4CAF50),
            //         markerSettings: MarkerSettings(isVisible: true),
            //       )
            //     ],
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Price & Demand Forecast', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: Color(0xFF2E7D32),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadForecastData),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF4CAF50).withOpacity(0.1),
              Color(0xFF2E7D32).withOpacity(0.05),
            ],
          ),
        ),
        child: _isLoading
            ? Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Section
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.trending_up, size: 50, color: Color(0xFF2E7D32)),
                      SizedBox(height: 10),
                      Text(
                        "Market Forecast",
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                      ),
                      SizedBox(height: 10),
                      Text(
                        "ARIMA-based price and demand forecasting for the next $_forecastPeriod days",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Forecast Period:"),
                          SizedBox(width: 10),
                          DropdownButton<int>(
                            value: _forecastPeriod,
                            items: [7, 14, 30].map((int value) {
                              return DropdownMenuItem<int>(
                                value: value,
                                child: Text("$value days"),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _forecastPeriod = value!;
                              });
                              _loadForecastData();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),

              // Forecast Table
              _buildForecastTable(),
              SizedBox(height: 20),

              // Price Forecast Chart
              _buildPriceChart(),
              SizedBox(height: 20),

              // Demand Forecast Chart
              _buildDemandChart(),

              // Error Message
              if (_errorText.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade100),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(child: Text(_errorText, style: TextStyle(color: Colors.red.shade700))),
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

class ForecastData {
  final DateTime date;
  final double priceForecast;
  final double priceChangePercent;
  final double demandForecast;
  final double demandChangePercent;

  ForecastData({
    required this.date,
    required this.priceForecast,
    required this.priceChangePercent,
    required this.demandForecast,
    required this.demandChangePercent,
  });

  factory ForecastData.fromJson(Map<String, dynamic> json) {
    return ForecastData(
      date: DateTime.parse(json['date']),
      priceForecast: json['price_forecast'].toDouble(),
      priceChangePercent: json['price_change%'].toDouble(),
      demandForecast: json['demand_forecast'].toDouble(),
      demandChangePercent: json['demand_change%'].toDouble(),
    );
  }
}

void main() {
  runApp(MaterialApp(
    home: PriceDemandForecastPage(),
    theme: ThemeData(
      primaryColor: Color(0xFF2E7D32),
      colorScheme: ColorScheme.fromSwatch().copyWith(secondary: Color(0xFF4CAF50)),
    ),
  ));
}
