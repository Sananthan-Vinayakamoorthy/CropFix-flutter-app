import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:syncfusion_flutter_gauges/gauges.dart';

class WateringRecommendationPage extends StatefulWidget {
  @override
  _WateringRecommendationPageState createState() => _WateringRecommendationPageState();
}

class _WateringRecommendationPageState extends State<WateringRecommendationPage> {
  final TextEditingController _soilMoistureController = TextEditingController();
  final TextEditingController _temperatureController = TextEditingController();
  final TextEditingController _humidityController = TextEditingController();

  Map<String, dynamic>? _predictionResult;
  Map<String, dynamic>? _sensorData;
  bool _isLoading = false;
  bool _isFetchingSensorData = false;
  String _errorText = "";
  Timer? _sensorTimer;

  // API base URL
  final String _baseUrl = 'http://10.0.2.2:5000'; // For Android emulator

  @override
  void initState() {
    super.initState();
    _fetchSensorData();
    _startSensorAutoRefresh();
  }

  @override
  void dispose() {
    _sensorTimer?.cancel();
    super.dispose();
  }

  void _startSensorAutoRefresh() {
    _sensorTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      _fetchSensorData();
    });
  }

  Future<void> _fetchSensorData() async {
    setState(() {
      _isFetchingSensorData = true;
    });

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/sensor-data'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
      );

      print("Sensor Data API Response: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['status'] == 'success' && data['sensor_data'] != null) {
          setState(() {
            _sensorData = {
              'soil_moisture': (data['sensor_data']['soil_moisture'] as num).toDouble(),
              'temperature': (data['sensor_data']['temperature'] as num).toDouble(),
              'humidity': (data['sensor_data']['humidity'] as num).toDouble(),
              'soil_temp': (data['sensor_data']['soil_temp'] as num).toDouble(),
              'motor_status': data['sensor_data']['motor_status'] as bool,
              'timestamp': data['sensor_data']['timestamp'],
            };
            _errorText = "";
          });

          _autoFillFormWithSensorData();
        } else {
          setState(() {
            _errorText = "No sensor data available from API";
          });
        }
      } else {
        setState(() {
          _errorText = "Failed to fetch sensor data: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Error fetching sensor data: $e";
      });
      print("Error details: $e");
    } finally {
      setState(() {
        _isFetchingSensorData = false;
      });
    }
  }

  void _autoFillFormWithSensorData() {
    if (_sensorData != null) {
      setState(() {
        _soilMoistureController.text = _sensorData!['soil_moisture'].toStringAsFixed(1);
        _temperatureController.text = _sensorData!['temperature'].toStringAsFixed(1);
        _humidityController.text = _sensorData!['humidity'].toStringAsFixed(1);
      });
    }
  }

  Future<void> _predictWatering() async {
    setState(() {
      _isLoading = true;
      _errorText = "";
      _predictionResult = null;
    });

    try {
      final double soilMoisture = double.tryParse(_soilMoistureController.text) ?? 0;
      final double temperature = double.tryParse(_temperatureController.text) ?? 0;
      final double humidity = double.tryParse(_humidityController.text) ?? 0;

      final response = await http.post(
        Uri.parse('$_baseUrl/predict-watering'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'soil_moisture': soilMoisture,
          'temperature': temperature,
          'humidity': humidity,
        }),
      );

      print("Prediction API Response: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['status'] == 'success') {
          setState(() {
            _predictionResult = {
              'soil_moisture': (data['soil_moisture'] as num).toDouble(),
              'temperature': (data['temperature'] as num).toDouble(),
              'humidity': (data['humidity'] as num).toDouble(),
              'soil_temp': _sensorData?['soil_temp'] ?? 0.0,
              'watering_needed': data['watering_needed'] as bool,
              'duration_minutes': (data['duration_minutes'] as num).toDouble(),
              'recommendation': data['recommendation'] as String,
              'data_source': data['data_source'] as String? ?? 'manual',
            };
          });

          _showPredictionPopup();
        } else {
          setState(() {
            _errorText = "Prediction failed: ${data['error']}";
          });
        }
      } else {
        final Map<String, dynamic> errorData = json.decode(response.body);
        setState(() {
          _errorText = "Prediction failed: ${errorData['error'] ?? 'Unknown error'}";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Error: $e";
      });
      print("Prediction error details: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _autoPredict() async {
    setState(() {
      _isLoading = true;
      _errorText = "";
      _predictionResult = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/auto-predict'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
      );

      print("Auto Predict API Response: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['status'] == 'success') {
          setState(() {
            _predictionResult = {
              'soil_moisture': (data['soil_moisture'] as num).toDouble(),
              'temperature': (data['temperature'] as num).toDouble(),
              'humidity': (data['humidity'] as num).toDouble(),
              'soil_temp': (data['soil_temp'] as num).toDouble(),
              'watering_needed': data['watering_needed'] as bool,
              'duration_minutes': (data['duration_minutes'] as num).toDouble(),
              'recommendation': data['recommendation'] as String,
              'data_source': 'auto_firebase',
            };

            _sensorData = {
              'soil_moisture': (data['soil_moisture'] as num).toDouble(),
              'temperature': (data['temperature'] as num).toDouble(),
              'humidity': (data['humidity'] as num).toDouble(),
              'soil_temp': (data['soil_temp'] as num).toDouble(),
              'motor_status': data['motor_status'] as bool,
              'timestamp': data['timestamp'],
            };

            _autoFillFormWithSensorData();
          });

          _showPredictionPopup();
        } else {
          setState(() {
            _errorText = "Auto-predict failed: ${data['error']}";
          });
        }
      } else {
        final Map<String, dynamic> errorData = json.decode(response.body);
        setState(() {
          _errorText = "Auto-predict failed: ${errorData['error'] ?? 'Unknown error'}";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Error in auto-predict: $e";
      });
      print("Auto-predict error details: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showPredictionPopup() {
    if (_predictionResult == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.9,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFF2E7D32),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.psychology, color: Colors.white, size: 28),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            "Watering Recommendation",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                _predictionResult!['watering_needed']
                                    ? Icons.water_drop
                                    : Icons.check_circle,
                                size: 60,
                                color: _predictionResult!['watering_needed']
                                    ? Color(0xFF2E7D32)
                                    : Colors.green,
                              ),
                              SizedBox(height: 16),
                              Text(
                                _predictionResult!['recommendation'],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                              if (_predictionResult!['watering_needed']) ...[
                                SizedBox(height: 12),
                                Text(
                                  "Duration: ${_predictionResult!['duration_minutes'].toStringAsFixed(1)} minutes",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          ),
                        ),

                        SizedBox(height: 20),

                        Container(
                          height: 180,
                          child: SfRadialGauge(
                            axes: [
                              RadialAxis(
                                minimum: 0,
                                maximum: 100,
                                showLabels: false,
                                showTicks: false,
                                axisLineStyle: AxisLineStyle(
                                  thickness: 0.1,
                                  cornerStyle: CornerStyle.bothCurve,
                                  color: Colors.grey.shade300,
                                ),
                                pointers: [
                                  RangePointer(
                                    value: _predictionResult!['soil_moisture'] as double,
                                    width: 0.1,
                                    sizeUnit: GaugeSizeUnit.factor,
                                    cornerStyle: CornerStyle.bothCurve,
                                    color: _getMoistureColor(_predictionResult!['soil_moisture'] as double),
                                  ),
                                ],
                                annotations: [
                                  GaugeAnnotation(
                                    positionFactor: 0.1,
                                    widget: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${(_predictionResult!['soil_moisture'] as double).toStringAsFixed(1)}%',
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: _getMoistureColor(_predictionResult!['soil_moisture'] as double),
                                          ),
                                        ),
                                        Text(
                                          'Soil Moisture',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 15),

                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                "Environment Conditions",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                              SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildPopupInfoItem(
                                    Icons.thermostat,
                                    "Air Temp",
                                    "${_predictionResult!['temperature'].toStringAsFixed(1)}°C",
                                    Colors.orange,
                                  ),
                                  _buildPopupInfoItem(
                                    Icons.thermostat_outlined,
                                    "Soil Temp",
                                    "${_predictionResult!['soil_temp'].toStringAsFixed(1)}°C",
                                    Colors.brown,
                                  ),
                                  _buildPopupInfoItem(
                                    Icons.water_drop,
                                    "Humidity",
                                    "${_predictionResult!['humidity'].toStringAsFixed(1)}%",
                                    Colors.blue,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 15),

                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _predictionResult!['watering_needed']
                                ? Colors.orange.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _predictionResult!['watering_needed']
                                  ? Colors.orange.shade200
                                  : Colors.green.shade200,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _predictionResult!['watering_needed']
                                        ? Icons.power
                                        : Icons.power_off,
                                    size: 24,
                                    color: _predictionResult!['watering_needed']
                                        ? Colors.orange
                                        : Colors.green,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    "Motor Status",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Text(
                                _predictionResult!['watering_needed']
                                    ? "Motor set to run for ${_predictionResult!['duration_minutes'].toStringAsFixed(1)} minutes"
                                    : "Motor set to OFF - No watering required",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _predictionResult!['watering_needed']
                                      ? Colors.orange.shade800
                                      : Colors.green.shade800,
                                ),
                              ),
                              if (_predictionResult!['watering_needed']) ...[
                                SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: 1.0,
                                  backgroundColor: Colors.grey.shade300,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.grey.shade700,
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            child: Text(
                              "Close",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF2E7D32),
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            child: Text(
                              "OK",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPopupInfoItem(IconData icon, String label, String value, Color color) {
    return Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 30, color: color),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInputField(String label, String hint, TextEditingController controller) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 8),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: hint,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorDataDashboard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "🌱 Live Sensor Data",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.autorenew, size: 14, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            "5s",
                            style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: IconButton(
                        icon: Icon(_isFetchingSensorData ? Icons.refresh : Icons.refresh_outlined, color: Colors.white),
                        onPressed: _isFetchingSensorData ? null : _fetchSensorData,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            SizedBox(height: 20),

            if (_sensorData != null) ...[
              // First Row - Soil Metrics
              Row(
                children: [
                  Expanded(
                    child: _buildSensorCard(
                      "Soil Moisture",
                      "${_sensorData!['soil_moisture'].toStringAsFixed(1)}%",
                      Icons.grass,
                      Color(0xFF4CAF50),
                      _getMoistureColor(_sensorData!['soil_moisture']),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildSensorCard(
                      "Soil Temperature",
                      "${_sensorData!['soil_temp'].toStringAsFixed(1)}°C",
                      Icons.thermostat_outlined,
                      Color(0xFFFF9800),
                      Colors.orange,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12),

              // Second Row - Air Metrics
              Row(
                children: [
                  Expanded(
                    child: _buildSensorCard(
                      "Air Temperature",
                      "${_sensorData!['temperature'].toStringAsFixed(1)}°C",
                      Icons.thermostat,
                      Color(0xFF2196F3),
                      Colors.blue,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildSensorCard(
                      "Humidity",
                      "${_sensorData!['humidity'].toStringAsFixed(1)}%",
                      Icons.water_drop,
                      Color(0xFF03A9F4),
                      Colors.lightBlue,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12),

              // Third Row - Motor Status (Full Width)
              _buildMotorStatusCard(),
            ] else if (_isFetchingSensorData) ...[
              Center(
                child: Column(
                  children: [
                    SizedBox(height: 40),
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2E7D32)),
                    ),
                    SizedBox(height: 16),
                    Text(
                      "Fetching sensor data...",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Center(
                child: Column(
                  children: [
                    SizedBox(height: 40),
                    Icon(Icons.sensors_off, color: Colors.orange, size: 60),
                    SizedBox(height: 16),
                    Text(
                      "No sensor data available",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _fetchSensorData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF2E7D32),
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: Icon(Icons.refresh, color: Colors.white),
                      label: Text(
                        "Retry Connection",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSensorCard(String title, String value, IconData icon, Color iconColor, Color valueColor) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
          SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotorStatusCard() {
    if (_sensorData == null) return SizedBox();

    bool isMotorOn = _sensorData!['motor_status'];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isMotorOn ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMotorOn ? Colors.green.shade200 : Colors.grey.shade300,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isMotorOn ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isMotorOn ? Icons.power : Icons.power_off,
                  color: isMotorOn ? Colors.green : Colors.grey,
                  size: 24,
                ),
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Water Pump",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  Text(
                    isMotorOn ? "Currently Running" : "Currently Off",
                    style: TextStyle(
                      fontSize: 14,
                      color: isMotorOn ? Colors.green.shade700 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isMotorOn ? Colors.green : Colors.grey,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isMotorOn ? "ACTIVE" : "INACTIVE",
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getMoistureColor(double moisture) {
    if (moisture < 30) return Colors.orange;
    if (moisture < 60) return Colors.green;
    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Irrigation', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: Color(0xFF2E7D32),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.auto_awesome, color: Colors.white),
            onPressed: _isLoading ? null : _autoPredict,
            tooltip: 'Auto Predict',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8F5E8),
              Color(0xFFF1F8E9),
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSensorDataDashboard(),
              SizedBox(height: 24),

              // Prediction Section
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "💧 Watering Prediction",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Manual Input (or use sensor data above)",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildInputField("Soil Moisture (%)", "Enter soil moisture", _soilMoistureController),
                      SizedBox(height: 12),
                      _buildInputField("Temperature (°C)", "Enter temperature", _temperatureController),
                      SizedBox(height: 12),
                      _buildInputField("Humidity (%)", "Enter humidity", _humidityController),
                      SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _predictWatering,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF2E7D32),
                          padding: EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                        child: _isLoading
                            ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                        )
                            : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.psychology, color: Colors.white),
                            SizedBox(width: 8),
                            Text("Get Watering Recommendation", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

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
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Error",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade700,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(_errorText, style: TextStyle(color: Colors.red.shade600)),
                          ],
                        ),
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

void main() {
  runApp(MaterialApp(
    home: WateringRecommendationPage(),
    theme: ThemeData(
      primaryColor: Color(0xFF2E7D32),
      colorScheme: ColorScheme.fromSwatch().copyWith(secondary: Color(0xFF4CAF50)),
    ),
  ));
}