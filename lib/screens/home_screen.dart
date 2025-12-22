import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:google_fonts/google_fonts.dart'; // Optionnel: ajoutez google_fonts dans pubspec.yaml
import 'login_screen.dart';

enum ModelType { ann, cnn }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  ModelType _selectedModel = ModelType.cnn;

  Interpreter? _interpreter;
  List<String>? _labels;
  String _detectedFruit = "";
  double _confidence = 0.0;
  bool _isAnalyzing = false;
  bool _isModelLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  @override
  void dispose() {
    _interpreter?.close();
    super.dispose();
  }

  Future<void> _loadModel() async {
    setState(() => _isModelLoaded = false);
    try {
      final String modelPath = _selectedModel == ModelType.ann
          ? 'assets/models/model_ann.tflite'
          : 'assets/models/smartfruit_cnn.tflite';

      final String labelPath = _selectedModel == ModelType.ann
          ? 'assets/models/labels.txt'
          : 'assets/models/labels_cnn.txt';

      final labelData = await rootBundle.loadString(labelPath);
      _labels = labelData.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

      final modelData = await rootBundle.load(modelPath);
      _interpreter = Interpreter.fromBuffer(modelData.buffer.asUint8List());

      setState(() => _isModelLoaded = true);
    } catch (e) {
      debugPrint("Erreur chargement: $e");
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? file = await _picker.pickImage(source: source);
    if (file != null) {
      setState(() {
        _selectedImage = File(file.path);
        _detectedFruit = "";
        _confidence = 0.0;
      });
    }
  }

  Future<void> _processAnalysis() async {
    if (_selectedImage == null || !_isModelLoaded) return;
    setState(() => _isAnalyzing = true);

    try {
      final bytes = await _selectedImage!.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return;

      int inputSize = _selectedModel == ModelType.ann ? 64 : 224;
      img.Image resized = img.copyResize(image, width: inputSize, height: inputSize);

      var input = List.generate(1, (_) => List.generate(inputSize, (_) => List.generate(inputSize, (_) => List.filled(3, 0.0))));

      for (var y = 0; y < inputSize; y++) {
        for (var x = 0; x < inputSize; x++) {
          final pixel = resized.getPixel(x, y);
          input[0][y][x][0] = pixel.r.toDouble() / 255.0;
          input[0][y][x][1] = pixel.g.toDouble() / 255.0;
          input[0][y][x][2] = pixel.b.toDouble() / 255.0;
        }
      }

      var output = List<double>.filled(_labels!.length, 0).reshape([1, _labels!.length]);
      _interpreter!.run(input, output);

      List<double> results = List<double>.from(output[0]);
      int maxIdx = 0;
      double maxVal = -1.0;

      for (int j = 0; j < results.length; j++) {
        if (results[j] > maxVal) {
          maxVal = results[j];
          maxIdx = j;
        }
      }

      setState(() {
        _detectedFruit = _labels![maxIdx];
        _confidence = maxVal;
        _isAnalyzing = false;
      });
    } catch (e) {
      debugPrint("Erreur analyse: $e");
      setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        centerTitle: true,
        title: Text("SMART FRUIT", style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: Colors.green[800], letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              icon: CircleAvatar(backgroundColor: Colors.red[50], child: const Icon(Icons.logout, color: Colors.red, size: 20)),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _buildWelcomeHeader(),
            const SizedBox(height: 25),
            _buildImageCard(),
            const SizedBox(height: 25),
            if (_isAnalyzing) const LinearProgressIndicator(color: Colors.green, backgroundColor: Color(0xFFE0E0E0)),
            if (_detectedFruit.isNotEmpty && !_isAnalyzing) _buildResultCard(),
            const SizedBox(height: 30),
            _buildSectionTitle("Intelligence Artificielle"),
            _buildModelSelector(),
            const SizedBox(height: 30),
            _buildActionButtons(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text("Analyseur de Fruits", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
      Text("Précision optimisée pour vos scans", style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600])),
    ],
  );

  Widget _buildImageCard() => Container(
    height: 320,
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(32),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 30, offset: const Offset(0, 10)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: _selectedImage != null
          ? Image.file(_selectedImage!, fit: BoxFit.cover)
          : Container(
        color: Colors.green[50]?.withOpacity(0.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_rounded, size: 64, color: Colors.green[300]),
            const SizedBox(height: 12),
            Text("Importez une photo", style: GoogleFonts.poppins(color: Colors.green[700], fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    ),
  );

  Widget _buildResultCard() => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_detectedFruit.toUpperCase(), style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              Text("Score de confiance: ${(_confidence * 100).toStringAsFixed(1)}%", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildSectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black54)),
  );

  Widget _buildModelSelector() => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(18)),
    child: Row(
      children: [
        _buildToggleItem("ANN (Vitesse)", ModelType.ann),
        _buildToggleItem("CNN (Précision)", ModelType.cnn),
      ],
    ),
  );

  Widget _buildToggleItem(String label, ModelType type) {
    bool isSelected = _selectedModel == type;
    return Expanded(
      child: GestureDetector(
        onTap: () { setState(() => _selectedModel = type); _loadModel(); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)] : [],
          ),
          child: Center(child: Text(label, style: GoogleFonts.poppins(color: isSelected ? Colors.green[800] : Colors.grey[600], fontWeight: FontWeight.bold, fontSize: 13))),
        ),
      ),
    );
  }

  Widget _buildActionButtons() => Row(
    children: [
      _roundIconButton(Icons.image_search_rounded, () => _pickImage(ImageSource.gallery)),
      const SizedBox(width: 12),
      Expanded(child: _mainActionButton("CAMÉRA", Icons.camera_rounded, Colors.black, () => _pickImage(ImageSource.camera))),
      const SizedBox(width: 12),
      Expanded(child: _mainActionButton("ANALYSER", Icons.psychology_rounded, Colors.green[700]!, _processAnalysis)),
    ],
  );

  Widget _roundIconButton(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey[200]!)),
      child: Icon(icon, color: Colors.black87),
    ),
  );

  Widget _mainActionButton(String label, IconData icon, Color color, VoidCallback onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 18),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5)),
      ],
    ),
  );
}