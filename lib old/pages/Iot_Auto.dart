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
  bool _isLoading = false;
  String _errorText = "";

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
        Uri.parse('http://10.0.2.2:5001/predict-watering'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'soil_moisture': soilMoisture,
          'temperature': temperature,
          'humidity': humidity,
        }),
      );

      print("API Response: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        // Safe type conversion
        setState(() {
          _predictionResult = {
            'soil_moisture': (data['soil_moisture'] as num).toDouble(),
            'temperature': (data['temperature'] as num).toDouble(),
            'humidity': (data['humidity'] as num).toDouble(),
            'watering_needed': data['watering_needed'] as bool,
            'duration_minutes': (data['duration_minutes'] as num).toDouble(),
            'recommendation': data['recommendation'] as String,
          };
        });
      } else {
        setState(() {
          _errorText = "Prediction failed: ${response.statusCode}";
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

  Color _getMoistureColor(double moisture) {
    if (moisture < 30) return Colors.orange;
    if (moisture < 60) return Colors.green;
    return Colors.blue;
  }

  Widget _buildMoistureGauge() {
    if (_predictionResult == null) return Container();

    final double moisture = _predictionResult!['soil_moisture'] as double;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              "Soil Moisture Level",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 16),
            Container(
              height: 150,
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
                        value: moisture,
                        width: 0.1,
                        sizeUnit: GaugeSizeUnit.factor,
                        cornerStyle: CornerStyle.bothCurve,
                        color: _getMoistureColor(moisture),
                      ),
                    ],
                    annotations: [
                      GaugeAnnotation(
                        positionFactor: 0.1,
                        widget: Text(
                          '${moisture.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _getMoistureColor(moisture),
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Dry", style: TextStyle(color: Colors.orange)),
                Text("Ideal", style: TextStyle(color: Colors.green)),
                Text("Wet", style: TextStyle(color: Colors.blue)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationCard() {
    if (_predictionResult == null) return Container();

    final bool wateringNeeded = _predictionResult!['watering_needed'] as bool;
    final double duration = _predictionResult!['duration_minutes'] as double;
    final String recommendation = _predictionResult!['recommendation'] as String;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              "Watering Recommendation",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 16),
            Icon(
              wateringNeeded ? Icons.water_drop : Icons.check_circle,
              size: 50,
              color: wateringNeeded ? Color(0xFF2E7D32) : Colors.green,
            ),
            SizedBox(height: 12),
            Text(
              recommendation,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
            ),
            if (wateringNeeded) ...[
              SizedBox(height: 12),
              Text(
                "Duration: ${duration.toStringAsFixed(1)} minutes",
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentInfo() {
    if (_predictionResult == null) return Container();

    final double temperature = _predictionResult!['temperature'] as double;
    final double humidity = _predictionResult!['humidity'] as double;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Environment Conditions",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoItem(Icons.thermostat, "Temperature", "${temperature.toStringAsFixed(1)}°C"),
                _buildInfoItem(Icons.water_drop, "Humidity", "${humidity.toStringAsFixed(1)}%"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 30, color: Color(0xFF4CAF50)),
        SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Watering Recommendation', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: Color(0xFF2E7D32),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4CAF50).withOpacity(0.1), Color(0xFF2E7D32).withOpacity(0.05)],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildInputField("Soil Moisture (%)", "Soil moisture percentage", _soilMoistureController),
              SizedBox(height: 12),
              _buildInputField("Temperature (°C)", "Temperature", _temperatureController),
              SizedBox(height: 12),
              _buildInputField("Humidity (%)", "Humidity percentage", _humidityController),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isLoading ? null : _predictWatering,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF2E7D32),
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading
                    ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                )
                    : Text("Get Recommendation", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
              SizedBox(height: 20),
              if (_predictionResult != null) ...[
                _buildMoistureGauge(),
                SizedBox(height: 20),
                _buildEnvironmentInfo(),
                SizedBox(height: 20),
                _buildRecommendationCard(),
              ],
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

void main() {
  runApp(MaterialApp(
    home: WateringRecommendationPage(),
    theme: ThemeData(
      primaryColor: Color(0xFF2E7D32),
      colorScheme: ColorScheme.fromSwatch().copyWith(secondary: Color(0xFF4CAF50)),
    ),
  ));
}
