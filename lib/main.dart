import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (optional, still needed if used elsewhere)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint("🔥 Firebase initialized successfully!");

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://xgvekxvjlspxbiqpljvw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhndmVreHZqbHNweGJpcXBsanZ3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MzkwNzUsImV4cCI6MjA3NjMxNTA3NX0.GaDk3IPbLNr9R4qN-tKfinkws4NBkQPV8fuH5jHLA_w',
  );
  debugPrint("🟢 Supabase initialized successfully!");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medinova Image Upload Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const UploadScreen(),
    );
  }
}

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  XFile? _pickedImage;
  bool _loading = false;
  String? _uploadedUrl;
  String _status = "Idle";

  final picker = ImagePicker();
  final supabase = Supabase.instance.client;

  Future<void> _pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _pickedImage = pickedFile);
    }
  }

  Future<void> _uploadImage() async {
    if (_pickedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please pick an image first.')),
      );
      return;
    }

    try {
      setState(() {
        _loading = true;
        _status = "Uploading to Supabase...";
      });
      debugPrint("🟡 Upload started...");

      final fileName = 'uploads/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final fileBytes = await _pickedImage!.readAsBytes();

      // Upload to Supabase Storage
      await supabase.storage.from('medinova-bucket').uploadBinary(
            fileName,
            fileBytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      debugPrint("✅ Supabase upload complete!");

      // Get the public URL
      final publicUrl =
          supabase.storage.from('medinova-bucket').getPublicUrl(fileName);

      setState(() {
        _uploadedUrl = publicUrl;
        _status = "✅ Upload completed successfully!";
        _pickedImage = null;
      });

      // ✅ Show success notification
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("✅ Image uploaded to Supabase successfully!"),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );

      debugPrint("🌍 Supabase public URL: $publicUrl");
    } catch (e, st) {
      debugPrint("❌ ERROR uploading: $e");
      debugPrint("STACK TRACE: $st");
      setState(() => _status = "❌ Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error uploading: $e'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  Widget _buildImagePreview() {
    if (_pickedImage == null) return const Text("No image selected.");
    if (kIsWeb) {
      return Image.network(_pickedImage!.path, height: 200, fit: BoxFit.cover);
    } else {
      return Image.file(File(_pickedImage!.path),
          height: 200, fit: BoxFit.cover);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Medinova Supabase Upload")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildImagePreview(),
              const SizedBox(height: 20),
              Text(
                _status,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              if (_uploadedUrl != null)
                Column(
                  children: [
                    const Text("✅ Last uploaded image:"),
                    const SizedBox(height: 8),
                    Image.network(_uploadedUrl!, height: 150),
                    const SizedBox(height: 8),
                    SelectableText(_uploadedUrl!),
                  ],
                ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.photo_library),
                label: const Text("Pick Image"),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _loading ? null : _uploadImage,
                icon: const Icon(Icons.cloud_upload),
                label: _loading
                    ? const Text("Uploading...")
                    : const Text("Upload to Supabase"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
