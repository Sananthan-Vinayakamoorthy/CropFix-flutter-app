import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class WeedSpeciesPredictorPage extends StatefulWidget {
  @override
  _WeedSpeciesPredictorPageState createState() => _WeedSpeciesPredictorPageState();
}

class _WeedSpeciesPredictorPageState extends State<WeedSpeciesPredictorPage> {
  String _errorText = "";
  File? _selectedImage;
  String _predictedSpecies = "";
  String _confidence = "";
  String _description = "";
  List<dynamic> _controlMethods = [];
  bool _isLoading = false;
  bool _predictionCompleted = false;
  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _errorText = "";
          _predictionCompleted = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorText = "Failed to select image: ${e.toString()}";
      });
    }
  }

  Future<void> _makePredictionRequest() async {
    if (_selectedImage == null) {
      setState(() {
        _errorText = "No image selected.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = "";
      _predictionCompleted = false;
    });

    try {
      var uri = Uri.parse('http://10.0.2.2:5000/predict'); // Emulator localhost
      var request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath(
            'image',
            _selectedImage!.path,
            filename: 'weed_image_${DateTime.now().millisecondsSinceEpoch}.jpg'
        ));

      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(responseData);

        if (data['status'] == 'success') {
          setState(() {
            _predictedSpecies = data['predicted_species'].toString();
            _confidence = data['confidence'].toString() + "%";
            _description = data['description'] ?? "";
            _controlMethods = data['control_methods'] ?? [];
            _predictionCompleted = true;
            _errorText = "";
          });
        } else {
          setState(() {
            _errorText = data['error'] ?? "Prediction failed";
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

  Future<void> _saveHistory() async {
    try {
      if (!_predictionCompleted) {
        setState(() {
          _errorText = "Prediction not completed yet.";
        });
        return;
      }

      String imageReference = _selectedImage != null
          ? _selectedImage!.path
          : 'local_image';

      String userId = FirebaseAuth.instance.currentUser!.uid;
      DateTime currentDateTime = DateTime.now();

      Map<String, dynamic> historyData = {
        'user_id': userId,
        'species': _predictedSpecies,
        'confidence': _confidence,
        'description': _description,
        'control_methods': _controlMethods,
        'photo_path': imageReference,
        'date_time': currentDateTime,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('weed_species_history').add(historyData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Prediction saved to history!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving history: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildImageWidget() {
    if (_selectedImage != null) {
      return Container(
        height: 250,
        width: 250,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 10,
              offset: Offset(0, 4),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(
            _selectedImage!,
            fit: BoxFit.cover,
          ),
        ),
      );
    } else {
      return Container(
        height: 250,
        width: 250,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_camera, size: 60, color: Colors.grey.shade400),
            SizedBox(height: 15),
            Text(
              "Tap to upload image",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 5),
            Text(
              "of a weed plant",
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildResultCard() {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      padding: EdgeInsets.all(20),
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
            "🔍 Prediction Results",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E7D32),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),
          _buildResultRow("🌿 Species", _predictedSpecies),
          SizedBox(height: 15),
          _buildResultRow("📊 Confidence", _confidence),
          SizedBox(height: 20),
          if (_description.isNotEmpty) ...[
            Text(
              "ℹ️ Description",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(_description, style: TextStyle(fontSize: 15)),
            SizedBox(height: 20),
          ],
          if (_controlMethods.isNotEmpty) ...[
            Text(
              "🛠 Control Methods",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _controlMethods.map((method) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("• ", style: TextStyle(fontSize: 16, color: Colors.green)),
                    Expanded(child: Text(method, style: TextStyle(fontSize: 15))),
                  ],
                ),
              )).toList(),
            ),
          ],

        ],
      ),
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              fontSize: 16,
            ),
          ),
          Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF2E7D32),
              fontSize: 16,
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
          'Weed Identification',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFF2E7D32),
        centerTitle: true,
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
            children: [
              Center(
                child: GestureDetector(
                  onTap: _isLoading ? null : _pickImage,
                  child: _buildImageWidget(),
                ),
              ),
              SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _makePredictionRequest,
                icon: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : Icon(Icons.search, size: 22, color: Colors.white),
                label: Text(
                  _isLoading ? "Processing..." : "Identify Weed Species",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF2E7D32),
                  padding: EdgeInsets.symmetric(vertical: 18, horizontal: 24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
              SizedBox(height: 25),
              if (_predictionCompleted) _buildResultCard(),
              if (_errorText.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(18),
                  margin: EdgeInsets.only(top: 15),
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
                          style: TextStyle(color: Colors.red.shade700, fontSize: 14),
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
