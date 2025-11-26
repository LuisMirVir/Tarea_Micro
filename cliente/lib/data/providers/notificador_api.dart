// -------------------------------------------------------------------------
//  Archivo: notifier_api.dart
//  Capitulo: Estilo Microservicios
//  Autor(es): Perla Velasco & Yonathan Mtz. & Jorge Solís
//  Version: 3.0.0 Febrero 2022
//  Descripción:
//
//    Ésta clase define la conexión con un Microservicio externo.
//
//    A continuación se describen los métodos que se implementaron en ésta
//    clase:
//
//                                       Métodos:
//    +------------------------+--------------------------+--------------------+
//    |         Nombre         |        Parámetros        |        Función     |
//    +------------------------+--------------------------+--------------------+
//    |   sendNotification()   | - message: mensaje a     | - Realiza el       |
//    |                        |   notificar              |   envió de la      |
//    |                        |                          |   notificación a   |
//    |                        |                          |   través del       |
//    |                        |                          |   Microservicio de |
//    |                        |                          |   notificaciones   |
//    +------------------------+--------------------------+--------------------+
//
//
// -------------------------------------------------------------------------
// ...
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class NotificadorAPI {
  final String gatewayHost = dotenv.env['GATEWAY_HOST'] ?? "localhost";
  final String gatewayPort = dotenv.env['GATEWAY_PORT'] ?? "8080";
  final Map<String, String> headers = {
    "Content-Type": "application/json", 
    "Accept": "application/json"
  };

  Future<http.Response> enviarNotificacionTelegram(String message) async {
    String endpoint = "/notificador/telegram/message";
    String baseUrl = "$gatewayHost:$gatewayPort";

    var request = http.MultipartRequest('POST', Uri.http(baseUrl, endpoint));
    
    request.fields['message'] = message;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    return response;
  }

  Future<http.Response> enviarNotificacionConDocumentoYMensaje(
      String message, 
      List<int> documentoBytes, 
      String nombreArchivo) async { 
    
    String endpoint = "/notificador/telegram/document"; 
    String baseUrl = "$gatewayHost:$gatewayPort";

    var request = http.MultipartRequest('POST', Uri.http(baseUrl, endpoint));

    request.files.add(
      http.MultipartFile.fromBytes(
        'document', 
        documentoBytes, 
        filename: nombreArchivo, 
        contentType: MediaType('application', 'pdf'), 
      ),
    );

    request.fields['message'] = message; 

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    return response;
  }
}