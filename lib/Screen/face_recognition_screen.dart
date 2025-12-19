import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FaceRecognitionScreen extends StatefulWidget {
  const FaceRecognitionScreen({super.key});

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen> {
  late CameraController _cameraController;
  late List<CameraDescription> _cameras;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  final FaceDetector _faceDetector = GoogleMlKit.vision.faceDetector(
    FaceDetectorOptions(
      enableContours: true,
      enableClassification: true,
      minFaceSize: 0.15,
    ),
  );

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();
    _cameraController = CameraController(
      _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      ),
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController.initialize();
    if (!mounted) return;
    setState(() => _isCameraInitialized = true);
  }

  Future<void> _processFace() async {
    if (_isProcessing) return;
    
    setState(() => _isProcessing = true);
    
    try {
      // Capturar imagem
      final XFile photo = await _cameraController.takePicture();
      final File photoFile = File(photo.path);

      print('Imagem capturada: ${photo.path}');
      
      // Processar imagem com ML Kit
      final InputImage inputImage = InputImage.fromFile(photoFile);
      print('Processando imagem para detecção facial... inputImage: $inputImage');
      final List<Face> faces = await _faceDetector.processImage(inputImage);

      print('Número de rostos detectados: ${faces.length}');
      
      if (faces.isEmpty) {
        _showError('Nenhum rosto detectado. Tente novamente.');
        setState(() => _isProcessing = false);
        return;
      }

      if (faces.length > 1) {
        _showError('Múltiplos rostos detectados. Certifique-se de que apenas você está na imagem.');
        setState(() => _isProcessing = false);
        return;
      }

      print('Rosto detectado com sucesso. ${faces.first.boundingBox}');
      print('Características do rosto: ${faces.first.headEulerAngleY}, ${faces.first.headEulerAngleZ}');
      print('Probabilidade de sorriso: ${faces.first.smilingProbability}');
      print('Photo path: ${photoFile}');
      // Aqui você enviaria a imagem ou características faciais para seu backend
      // para comparação com as imagens registradas dos funcionários
      await _sendFaceDataToServer(photoFile);
      
    } catch (e) {
      _showError('Erro ao processar imagem: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }
  
  Future<void> _sendFaceDataToServer(File photoFile) async {
    // Implementação do envio para o servidor
    // Aqui você usaria o pacote http para enviar a imagem para seu backend
    
    // Simulando resposta positiva
    _onFaceRecognized('AEM753');
  }
  
  void _onFaceRecognized(String employeeCode) {
    // Mostrar mensagem de sucesso
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rosto reconhecido com sucesso!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    // Voltar para a tela anterior com o código do funcionário
    Navigator.of(context).pop(employeeCode);
  }
  
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reconhecimento Facial'),
        backgroundColor: const Color(0xFF2D7A7B),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Visualização da câmera
                CameraPreview(_cameraController),
                
                // Overlay para guiar o usuário
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white,
                      width: 2.0,
                    ),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  width: 250,
                  height: 250,
                ),
                
                // Overlay de processamento
                if (_isProcessing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text(
                  'Posicione seu rosto dentro do círculo',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Certifique-se de que seu rosto esteja bem iluminado e visível',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isProcessing ? null : _processFace,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D7A7B),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.camera_alt),
                      SizedBox(width: 8),
                      Text('Verificar Identidade'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}