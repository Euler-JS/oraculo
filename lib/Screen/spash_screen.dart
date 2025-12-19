import 'package:flutter/material.dart';
import 'package:oraculo/Screen/face_recognition_screen.dart';
import 'package:oraculo/Screen/qr_scanner.dart';
import 'dart:async';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class MySplashScreen extends StatefulWidget {
  const MySplashScreen({super.key});

  @override
  State<MySplashScreen> createState() => _MySplashScreenState();
}

class _MySplashScreenState extends State<MySplashScreen>
    with SingleTickerProviderStateMixin {
  // Controladores de animação
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  // Controladores para animações do botão
  bool _showQRAnimation = false;
  Timer? _qrAnimationTimer;
  
  // Controle NFC
  bool _isNfcAvailable = false;
  bool _isProcessingNfc = false;

  @override
  void initState() {
    super.initState();

    // Configurar animações
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeInAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // Iniciar a animação após um pequeno delay
    Future.delayed(const Duration(milliseconds: 200), () {
      _animationController.forward();
    });

    // Configurar timer para mostrar a animação de QR Code
    _qrAnimationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      setState(() {
        _showQRAnimation = !_showQRAnimation;
      });
    });
    
    // Inicializar NFC
    _initNfc();
  }
  
  // Inicializar sessão NFC
  Future<void> _initNfc() async {
    bool isAvailable = await NfcManager.instance.isAvailable();
    setState(() {
      _isNfcAvailable = isAvailable;
    });
    
    if (isAvailable) {
      // Iniciar sessão de leitura NFC
      NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          await _handleNfcTag(tag);
        },
      );
    }
  }
  
  // Processar tag NFC detectada
  Future<void> _handleNfcTag(NfcTag tag) async {
    if (_isProcessingNfc) return;
    
    setState(() {
      _isProcessingNfc = true;
    });
    
    try {
      // Extrair UID do cartão NFC
      String uid = '';
      
      // Tentar obter ID de diferentes tipos de tags
      if (tag.data['nfca'] != null) {
        final nfcA = tag.data['nfca'];
        final identifier = nfcA['identifier'] as List<int>?;
        if (identifier != null) {
          uid = identifier.map((e) => e.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
        }
      } else if (tag.data['nfcb'] != null) {
        final nfcB = tag.data['nfcb'];
        final identifier = nfcB['identifier'] as List<int>?;
        if (identifier != null) {
          uid = identifier.map((e) => e.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
        }
      } else if (tag.data['nfcf'] != null) {
        final nfcF = tag.data['nfcf'];
        final identifier = nfcF['identifier'] as List<int>?;
        if (identifier != null) {
          uid = identifier.map((e) => e.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
        }
      } else if (tag.data['nfcv'] != null) {
        final nfcV = tag.data['nfcv'];
        final identifier = nfcV['identifier'] as List<int>?;
        if (identifier != null) {
          uid = identifier.map((e) => e.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
        }
      }
      
      if (uid.isEmpty) {
        _showErrorDialog('Cartão NFC inválido');
        return;
      }
      
      // Mostrar feedback visual
      _showProcessingDialog(uid);
      
      // Enviar para o servidor
      await _sendNfcToServer(uid);
      
    } catch (e) {
      _showErrorDialog('Erro ao processar cartão: $e');
    } finally {
      setState(() {
        _isProcessingNfc = false;
      });
    }
  }
  
  // Enviar dados NFC para o servidor

  Future<void> _sendNfcToServer(String uid) async {
    print('UID NFC detectado: $uid');
    uid = "AEM753";
    final url = Uri.parse('https://b2152bb6e6de.ngrok-free.app/api/attendance/register'); // Use o IP local e porta correta do backend
    final body = jsonEncode({
      'employee_code': uid,
      'auth_method': 'qr',
    });
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        
        final data = jsonDecode(response.body);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Registro realizado com sucesso!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        Navigator.of(context).pop();
        final data = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Erro ao registrar ponto.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro de conexão: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
    // Future.delayed(const Duration(seconds: 3), () {
    //   Navigator.of(context).pushAndRemoveUntil(
    //     MaterialPageRoute(builder: (context) => MySplashScreen()),
    //     (route) => false,
    //   );
    //   _isRegistering = false;
    // });
      
  }
  

  Future<void> _sendNfcToServerOld(String uid) async {
    try {
      final response = await http.post(
        Uri.parse('https://b2152bb6e6de.ngrok-free.app/api/attendance/register'), // Use o IP local e porta correta do backend
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'employee_code': uid,
          'auth_method': 'qr',
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        Navigator.of(context).pop(); // Fechar diálogo de processamento
        _showSuccessDialog(data['message'] ?? 'Presença registrada com sucesso!');
      } else {
        Navigator.of(context).pop();
        _showErrorDialog('Erro ao registrar presença');
      }
    } catch (e) {
      Navigator.of(context).pop();
      _showErrorDialog('Erro de conexão: $e');
    }
  }
  
  // Mostrar diálogo de processamento
  void _showProcessingDialog(String uid) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Processando cartão...',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'ID: $uid',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
  
  // Mostrar diálogo de sucesso
  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 30),
            SizedBox(width: 10),
            Text('Sucesso!'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
  
  // Mostrar diálogo de erro
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red, size: 30),
            SizedBox(width: 10),
            Text('Erro'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _qrAnimationTimer?.cancel();
    NfcManager.instance.stopSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A1A2F), // Azul escuro do fundo do logo
              Color(0xFF102A44), // Azul intermediário
              Color(0xFF00E6FB), // Ciano do texto do logo
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Formas decorativas
              Positioned(
                top: -size.height * 0.1,
                left: -size.width * 0.2,
                child: Container(
                  height: size.width * 0.6,
                  width: size.width * 0.6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              Positioned(
                bottom: -size.height * 0.05,
                right: -size.width * 0.2,
                child: Container(
                  height: size.width * 0.5,
                  width: size.width * 0.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),

              // Conteúdo principal
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: size.height -
                            MediaQuery.of(context).padding.top -
                            MediaQuery.of(context).padding.bottom,
                      ),
                      child: Column(
                        children: [
                          // Cabeçalho com indicador de versão
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "v1.0",
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: Colors.white70,
                                        size: 16,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        "Ajuda",
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Espaçador para centralizar logo
                          const SizedBox(height: 40.0),

                          // Logo e nome do app com animações
                          FadeTransition(
                            opacity: _fadeInAnimation,
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: SlideTransition(
                                position: _slideAnimation,
                                child: Column(
                                  children: [
                                    // Logo icon animado
                                    SizedBox(
                                      height: 120,
                                      width: 120,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          // Círculo de fundo
                                          Container(
                                            height: 120,
                                            width: 120,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF102A44)
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                          // Círculo menor
                                          Container(
                                            height: 110,
                                            width: 110,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF00E6FB)
                                                  .withOpacity(0.15),
                                            ),
                                          ),
                                          // Logo imagem
                                          Image.asset(
                                            'images/oraculo.png',
                                            height: 120,
                                            width: 120,
                                            fit: BoxFit.contain,
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 20),
                                    // Nome do app
                                    // const Text(
                                    //   "Oráculo",
                                    //   style: TextStyle(
                                    //     fontSize: 42,
                                    //     fontWeight: FontWeight.w300,
                                    //     color: Colors.white,
                                    //     letterSpacing: 3,
                                    //   ),
                                    // ),

                                    // Tagline que explica o propósito do app
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      child: const Text(
                                        "Controle de Acesso Simplificado",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w300,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Ilustração contextual animada (QR Code)
                          FadeTransition(
                            opacity: _fadeInAnimation,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 30),
                              child: AnimatedCrossFade(
                                duration: const Duration(milliseconds: 600),
                                crossFadeState: _showQRAnimation
                                    ? CrossFadeState.showFirst
                                    : CrossFadeState.showSecond,
                                firstChild: Column(
                                  children: [
                                    Container(
                                      height: 70,
                                      width: 70,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.qr_code_scanner,
                                        color: const Color(0xFF2D7A7B),
                                        size: 40,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "Escaneie para registrar",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                secondChild: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.white24,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.login,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                        Container(
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          width: 15,
                                          height: 2,
                                          color: Colors.white24,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.white24,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.logout,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "Controle de entrada e saída",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 40.0),

                          // Botão para escanear QR Code em card branco
                          FadeTransition(
                            opacity: _fadeInAnimation,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 30),
                              child: Card(
                                elevation: 6,
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(32),
                                  onTap: () {
                                    _navigateWithAnimation(context);
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    height: 60,
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.qr_code_scanner,
                                            color: Color(0xFF2D7A7B)),
                                        SizedBox(width: 12),
                                        Text(
                                          "ESCANEAR QR CODE",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF2D7A7B),
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Botão de reconhecimento facial após o botão principal
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 30),
                            child: TextButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  PageRouteBuilder(
                                    pageBuilder: (context, animation,
                                            secondaryAnimation) =>
                                        const FaceRecognitionScreen(),
                                    // ... configurações de transição
                                  ),
                                );
                              },
                              icon: const Icon(Icons.face,
                                  color: Color(0xFF2D7A7B)),
                              label: const Text(
                                "USAR RECONHECIMENTO FACIAL",
                                style: TextStyle(color: Color(0xFF2D7A7B)),
                              ),
                            ),
                          ),

                          // Espaçamento inferior para evitar overflow
                          SizedBox(
                              height:
                                  MediaQuery.of(context).padding.bottom + 20),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Método para navegar com animação para o scanner de QR Code
  void _navigateWithAnimation(BuildContext context) {
    // Delay para efeito visual antes de navegar
    Future.delayed(const Duration(milliseconds: 250), () {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const QRScannerScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            var begin = const Offset(1.0, 0.0);
            var end = Offset.zero;
            var curve = Curves.easeInOutCubic;
            var tween =
                Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    });
  }
}
