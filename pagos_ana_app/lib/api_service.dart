import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // --- MIENTRAS NO TENGAS RENDER: apuntá a tu backend local ---
  //
  // Si probás en EMULADOR Android, usá esta (10.0.2.2 = tu PC vista desde el emulador):
  // static const String baseUrl = 'http://10.0.2.2:3000';
  //
  // Si probás en tu CELULAR FÍSICO (misma WiFi que la PC), usá la IP local de tu PC:
  static const String baseUrl = 'http://192.168.1.50:3000';

  // --- CUANDO DESPLIEGUES A RENDER, reemplazá por esta línea: ---
  // static const String baseUrl = 'https://tu-app.onrender.com';

  Future<Map<String, dynamic>> obtenerSemana(String weekStart) async {
    final res = await http.get(Uri.parse('$baseUrl/api/semana/$weekStart'));
    if (res.statusCode != 200) {
      throw Exception('Error al obtener la semana');
    }
    return jsonDecode(res.body);
  }

  Future<void> guardarDia({
    required String weekStart,
    required String date,
    required String dayOfWeek,
    required String concepto,
    required double hours,
    required double hourlyRate,
    required bool isHoliday,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/dias'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'weekStart': weekStart,
        'date': date,
        'dayOfWeek': dayOfWeek,
        'concepto': concepto,
        'hours': hours,
        'hourlyRate': hourlyRate,
        'isHoliday': isHoliday,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      final body = jsonDecode(res.body);
      throw Exception(body['detalle'] ?? body['error'] ?? 'Error al guardar');
    }
  }

  Future<List<dynamic>> obtenerHistorial() async {
    final res = await http.get(Uri.parse('$baseUrl/api/semanas'));
    if (res.statusCode != 200) {
      throw Exception('Error al obtener el historial');
    }
    return jsonDecode(res.body);
  }
}
