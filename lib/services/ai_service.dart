import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AIService {
  // IMPORTANT: 
  // If you are using an Android EMULATOR, use 'http://10.0.2.2:8000'
  // If you are using a PHYSICAL Android device (like an Oppo/OnePlus), 
  // you MUST change this to your computer's local Wi-Fi IP address (e.g., 'http://192.168.1.X:8000')
  // Make sure both your phone and computer are on the same Wi-Fi network!
  static const String _backendIpAddress = 'https://floppy-carrots-shout.loca.lt'; // Set to localtunnel URL

  static String get _baseUrl {
    if (Platform.isAndroid) {
      return _backendIpAddress;
    } else {
      return 'http://127.0.0.1:8000'; // iOS Simulator
    }
  }

  static Future<Map<String, dynamic>?> identifyAnimal(File imageFile) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/analyze'),
      );
      
      request.headers['Bypass-Tunnel-Reminder'] = 'true';
      request.headers['User-Agent'] = 'curl/7.68.0'; // Sometimes helps bypass tunnels
      
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      final response = await request.send();
      final responseData = await http.Response.fromStream(response);

      debugPrint('--- AI API DEBUG ---');
      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response Body: ${responseData.body}');
      debugPrint('------------------------------');

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = jsonDecode(responseData.body);
        
        // Extract data based on the Python backend response structure
        final String name = result['animal_name'] ?? 'Unknown';
        final double confidence = result['confidence_score'] ?? 0.0;
        final double weight = result['estimated_weight_kg']?.toDouble() ?? 0.0;
        final String breed = result['breed'] ?? 'N/A';
        final String type = result['type'] ?? 'N/A';
        final String diet = result['diet'] ?? 'N/A';
        final String explanation = result['explanation'] ?? '';
        
        return {
          'name': name,
          'confidence': confidence,
          'weight': weight,
          'breed': breed,
          'type': type,
          'diet': diet,
          'explanation': explanation,
        };
      } else {
         return {
           'error': 'HTTP ${response.statusCode} - ${responseData.body}'
         };
      }
    } catch (e, stacktrace) {
      debugPrint('--- AI API ERROR ---');
      debugPrint('Exception: $e');
      debugPrint('Stacktrace: $stacktrace');
      debugPrint('------------------------------');
      return {
        'error': 'Error during analysis: $e\n(Make sure the Python backend is running!)'
      };
    }
  }
}
