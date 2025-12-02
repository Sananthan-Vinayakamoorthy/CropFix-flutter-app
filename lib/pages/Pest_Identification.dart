import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class PestIdentificationPage extends StatefulWidget {
  @override
  _PestIdentificationPageState createState() => _PestIdentificationPageState();
}

class _PestIdentificationPageState extends State<PestIdentificationPage> {
  String _pestImagePath = "";
  String _leafImagePath = "";
  String _identifiedPest = "";
  String _confidence = "";
  String _fertilizerRecommendation = "";
  String _severityLevel = "";
  String _affectedPercent = "";
  String _affectedSpots = "";
  bool _isLoading = false;
  String _errorText = "";
  bool _identificationCompleted = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(bool isPestImage) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (pickedFile != null) {
        setState(() {
          if (isPestImage) {
            _pestImagePath = pickedFile.path;
          } else {
            _leafImagePath = pickedFile.path;
          }
          _errorText = "";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Failed to select image: ${e.toString()}";
      });
    }
  }

  Future<void> _makeIdentificationRequest() async {
    if (_pestImagePath.isEmpty || _leafImagePath.isEmpty) {
      setState(() {
        _errorText = "Please upload both pest and leaf images.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = "";
      _identificationCompleted = false;
    });

    try {
      var uri = Uri.parse('http://10.0.2.2:5000/pest/analyze');
      var request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('pest_image', _pestImagePath))
        ..files.add(await http.MultipartFile.fromPath('leaf_image', _leafImagePath));

      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(responseData);
        if (data['status'] == 'success') {
          setState(() {
            _identifiedPest = data['pest_prediction']['pest_name'] ?? "Unknown";
            _confidence = "${data['pest_prediction']['confidence_percentage'] ?? '0'}%";
            _fertilizerRecommendation = data['recommendation']['fertilizer'] ?? "No recommendation available";
            _severityLevel = data['leaf_analysis']['severity'] ?? "Unknown";
            _affectedPercent = "${data['leaf_analysis']['affected_percent']?.toString() ?? '0'}%";
            _affectedSpots = data['leaf_analysis']['affected_spots']?.toString() ?? "0";
            _identificationCompleted = true;
          });
        } else {
          setState(() {
            _errorText = data['error'] ?? "Identification failed.";
          });
        }
      } else {
        setState(() {
          _errorText = "Server error: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Connection error: ${e.toString()}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _clearResults() {
    setState(() {
      _pestImagePath = "";
      _leafImagePath = "";
      _identifiedPest = "";
      _confidence = "";
      _fertilizerRecommendation = "";
      _severityLevel = "";
      _affectedPercent = "";
      _affectedSpots = "";
      _errorText = "";
      _identificationCompleted = false;
    });
  }

  Widget _buildImageWidget(String imagePath, String label, bool isPestImage) {
    if (imagePath.isNotEmpty) {
      return GestureDetector(
        onTap: () => _pickImage(isPestImage),
        child: Container(
          height: 180,
          width: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 8,
                offset: Offset(0, 3),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Image.file(
                  File(imagePath),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    color: Colors.black54,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      return GestureDetector(
        onTap: () => _pickImage(isPestImage),
        child: Container(
          height: 180,
          width: 180,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPestImage ? Icons.bug_report : Icons.eco,
                size: 40,
                color: Colors.grey.shade400,
              ),
              SizedBox(height: 10),
              Text(
                "Upload ${isPestImage ? 'Pest' : 'Leaf'} Image",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 5),
              Text(
                "Tap to select",
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildResultCard() {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      padding: EdgeInsets.all(20),
      margin: EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "🔍 Analysis Results",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E7D32),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),

          // Pest Identification
          _buildResultRow("🐛 Pest Identified", _identifiedPest),
          SizedBox(height: 12),
          _buildResultRow("📊 Confidence", _confidence),

          SizedBox(height: 20),

          // Leaf Analysis
          Text(
            "🌿 Leaf Health Analysis",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E7D32),
            ),
          ),
          SizedBox(height: 12),
          _buildResultRow("📈 Affected Area", _affectedPercent),
          SizedBox(height: 8),
          _buildResultRow("🔴 Affected Spots", _affectedSpots),
          SizedBox(height: 8),
          _buildResultRow("⚠️ Severity Level", _severityLevel),

          SizedBox(height: 20),

          // Recommendation
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Color(0xFF4CAF50).withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.eco, color: Color(0xFF2E7D32), size: 20),
                    SizedBox(width: 8),
                    Text(
                      "Fertilizer Recommendation:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  _fertilizerRecommendation,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF2E7D32),
                fontSize: 14,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Pest & Plant Health Analysis',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        backgroundColor: Color(0xFF2E7D32),
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          if (_pestImagePath.isNotEmpty || _leafImagePath.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear),
              onPressed: _clearResults,
              tooltip: 'Clear all',
            ),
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
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Section
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.15),
                      spreadRadius: 1,
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.bug_report,
                      size: 50,
                      color: Color(0xFF2E7D32),
                    ),
                    SizedBox(height: 12),
                    Text(
                      "Comprehensive Plant Health Analysis",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Upload images of both the pest and affected leaves for complete analysis and personalized fertilizer recommendations.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 25),

              // Image Upload Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildImageWidget(_pestImagePath, "Pest Image", true),
                  _buildImageWidget(_leafImagePath, "Leaf Image", false),
                ],
              ),

              SizedBox(height: 25),

              // Analysis Button
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF2E7D32).withOpacity(0.25),
                      spreadRadius: 1,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _makeIdentificationRequest,
                  icon: _isLoading
                      ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                      : Icon(Icons.search, size: 22, color: Colors.white),
                  label: Text(
                    _isLoading ? "Analyzing..." : "Start Analysis",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF2E7D32),
                    padding: EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    disabledBackgroundColor: Colors.grey.shade400,
                  ),
                ),
              ),

              // Results Section
              if (_identificationCompleted) _buildResultCard(),

              SizedBox(height: 15),

              // Error Message
              if (_errorText.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(16),
                  margin: EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.red.shade100),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red, size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorText,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 14,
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
  }
}