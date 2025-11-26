// -------------------------------------------------------------------------
//  Archivo: bloc.dart
//  Capitulo: Estilo Microservicios
//  Autor(es): Perla Velasco & Yonathan Mtz. & Jorge Solís
//  Version: 3.0.0 Febrero 2022
//  Descripción:
//
//    Ésta clase define la lógica de los eventos que se pueden ejecutar en
//    una pantalla del Microservicio.
//
//    A continuación se describen los métodos que se implementaron en ésta
//    clase:
//
//                                        Métodos:
//    +-----------------------------+--------------------------+--------------------+
//    |         Nombre              |        Parámetros        |        Función     |
//    +-----------------------------+--------------------------+--------------------+
//    |     mapEventToState()       | - event: evento que se   | - Identifica el    |
//    |                             |   ejecutó en la pantalla |   evento que se    |
//    |                             |                          |   ejecutó en la    |
//    |                             |                          |   pantalla y       |
//    |                             |                          |   ejecuta la       |
//    |                             |                          |   lógica asignada  |
//    +-----------------------------+--------------------------+--------------------+
//    | _mapFetchClientsToState()   |          Ninguno         | - Realiza la       |
//    |                             |                          |   conexión con el  |
//    |                             |                          |   microservicio    |
//    |                             |                          |   API para obtener |
//    |                             |                          |   los clientes     |
//    |                             |                          |   guardados        |
//    +-----------------------------+--------------------------+--------------------+
//    | _mapDownloadPolicyToState() | - event: evento que se   | - Realiza la       |
//    |                             |   ejecutó en la pantalla |   conexión con el  |
//    |                             |                          |   microservicio    |
//    |                             |                          |   Reporter para la |
//    |                             |                          |   creación y       |
//    |                             |                          |   descarga de la   |
//    |                             |                          |   póliza de seguro |
//    +-----------------------------+--------------------------+--------------------+
//    |  _mapCreateClientToState()  |          Ninguno         | - Realiza la       |
//    |                             |                          |   conexión con el  |
//    |                             |                          |   microservicio    |
//    |                             |                          |   API para la      |
//    |                             |                          |   creación de      |
//    |                             |                          |   clientes nuevos  |
//    +-----------------------------+--------------------------+--------------------+
//    |  _mapOpenDetailsToState()   | - event: evento que se   | - Abre la ventana  |
//    |                             |   ejecutó en la pantalla |   emergente que    |
//    |                             |                          |   muestra los      |
//    |                             |                          |   detalles de un   |
//    |                             |                          |   cliente          |
//    +-----------------------------+--------------------------+--------------------+
//    | _mapRequestPaymentToState() | - event: evento que se   | - Realiza la       |
//    |                             |   ejecutó en la pantalla |   conexión con el  |
//    |                             |                          |   microservicio    |
//    |                             |                          |   Payment para la  |
//    |                             |                          |   petición del     |
//    |                             |                          |   procesamiento    |
//    |                             |                          |   del cobro de la  |
//    |                             |                          |   póliza de seguro |
//    +-----------------------------+--------------------------+--------------------+
//
//
// -------------------------------------------------------------------------
// ...
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:Cliente/data/models/cliente.dart';
import 'package:Cliente/data/models/pago.dart';
import 'package:Cliente/data/repositories/repositorio_clientes.dart';
import 'package:Cliente/data/repositories/repositorio_notificador.dart';
import 'package:Cliente/data/repositories/repositorio_pagos.dart';
import 'package:Cliente/data/repositories/repositorio_reporteador.dart';
import 'package:Cliente/logic/home/events.dart';
import 'package:Cliente/logic/home/states.dart';
import 'package:bloc/bloc.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final RepositorioClientes clientsRepository;
  final RepositorioReporteador reporterRepository;
  final RepositorioNotificador notifierRepository;
  final RepositorioPagos paymentRepository;
  List<Cliente> clients = [];
  List<Pago> payments = [];

  HomeBloc(
    this.clientsRepository,
    this.reporterRepository,
    this.notifierRepository,
    this.paymentRepository,
  ) : super(InitialState());

  @override
  Stream<HomeState> mapEventToState(HomeEvent event) async* {
    if (event is FetchClients) {
      yield* _mapFetchClientsToState();
    }
    if (event is DownloadPolicy) {
      yield* _mapDownloadPolicyToState(event);
    }
    if (event is CreateClient) {
      yield* _mapCreateClientToState();
    }
    if (event is OpenDetails) {
      yield* _mapOpenDetailsToState(event);
    }
    if (event is GetPayments) {
      yield* _mapGetPaymentsToState(event);
    }
    if (event is NotifyTelegram) {
      yield* _mapNotifyTelegramToState(event); 
    }
    if (event is NotifyTelegramWithDocument) {
      yield* _mapNotifyTelegramWithDocumentToState(event);
    }
  }

  Stream<HomeState> _mapFetchClientsToState() async* {
    yield InitialState();
    yield Loading();
    clients.clear();
    try {
      var response = await clientsRepository.obtenerClientes();
      if (response.statusCode == 200) {
        var jsonClients = jsonDecode(response.body);
        for (Map<String, dynamic> jsonClient in jsonClients) {
          Cliente clientTmp = Cliente.fromJson(jsonClient);
          clients.add(clientTmp);
        }
      } else if (response.statusCode == 500) {
        yield const ShowNotification("servicio no disponible");
      } else {
        yield const ShowNotification("error al cargar los clientes");
      }
    } on Exception catch (e) {
      yield const ShowNotification("servicio no disponible");
    }
    yield InitialState();
  }

  Stream<HomeState> _mapDownloadPolicyToState(DownloadPolicy event) async* {
    yield InitialState();
    try {
      var response = await reporterRepository.checkServiceStatus();
      if (response.statusCode == 200) {
        String urlReport = reporterRepository.downloadPolicy(event.client);
        yield const ShowNotification("poliza creado");
        yield ReportReady(urlReport);
      } else if (response.statusCode == 500) {
        yield const ShowNotification("servicio no disponible");
      } else {
        yield const ShowNotification("servicio no disponible");
      }
    } on Exception catch (e) {
      yield const ShowNotification("servicio no disponible");
    }
  }

  Stream<HomeState> _mapCreateClientToState() async* {
    yield InitialState();
    yield Loading();
    try {
      var response = await clientsRepository.crearCliente();
      if (response.statusCode == 201) {
        Map<String, dynamic> jsonClient = jsonDecode(response.body);
        Cliente client = Cliente.fromJson(jsonClient);
        clients.add(client);
        yield const ShowNotification("cliente creado");
      } else if (response.statusCode == 500) {
        yield const ShowNotification("servicio no disponible");
      } else {
        yield const ShowNotification(
            "ocurrio un error al tratar de crear el cliente");
      }
    } on Exception catch (e) {
      yield const ShowNotification("servicio no disponible");
    }
    yield InitialState();
  }

  Stream<HomeState> _mapOpenDetailsToState(OpenDetails event) async* {
    yield InitialState();
    yield DetailsDialogOpened(event.client);
  }

  Stream<HomeState> _mapGetPaymentsToState(GetPayments event) async* {
    yield InitialState();
    yield Loading();
    try {
      var paymentResponse = await paymentRepository.requestPayment();
      if (paymentResponse.statusCode == 200) {
        payments.clear();
        yield const ShowNotification("pagos obtenidos");
        yield InitialState();
        Map<String, dynamic> jsonPayment = jsonDecode(paymentResponse.body);
        if (jsonPayment.containsKey(event.client.ssn)) {
          for (Map<String, dynamic> paymentJson
              in jsonPayment[event.client.ssn]) {
            Pago payment = Pago.fromJson(paymentJson);
            payments.add(payment);
          }
        }
      } else {
        yield const ShowNotification("servicio de pagos no disponible");
      }
    } on Exception catch (e) {
      yield const ShowNotification(
          "error al interactuar con el servicio de pagos");
    }
  }


  Stream<HomeState> _mapNotifyTelegramToState(NotifyTelegram event) async* {
    yield InitialState();

    try {
      List<Pago> pagosCliente = await _obtenerPagosCliente(event.cliente.ssn);

      if (pagosCliente.isEmpty) {
        yield const ShowNotification(
          "No se encontraron pagos registrados para este cliente.");
        return;
      }

      Pago? ultimoPagoCompletado = _obtenerUltimoPagoCompletado(pagosCliente);

      if (ultimoPagoCompletado == null) {
        yield const ShowNotification(
          "No se puede enviar: no se ha realizado el ultimo pago o está pendiente.");
        return;
      }

      bool enviado = await _enviarNotificacionCliente(event.cliente);

      if (enviado) {
        yield const ShowNotification(
          "Notificación enviada exitosamente");
      } else {
        yield const ShowNotification(
          "Servicio de notificaciones no disponible");
      }

    } on Exception catch (e) {
      yield const ShowNotification(
        "Error al interactuar con el servicio de notificaciones");
    }
  }

  Stream<HomeState> _mapNotifyTelegramWithDocumentToState(NotifyTelegramWithDocument event) async* {
    yield InitialState();

    try {
      List<Pago> pagosCliente = await _obtenerPagosCliente(event.cliente.ssn);

      if (pagosCliente.isEmpty) {
        yield const ShowNotification(
          "No se encontraron pagos registrados para este cliente.");
        return;
      }

      Pago? ultimoPagoCompletado = _obtenerUltimoPagoCompletado(pagosCliente);

      if (ultimoPagoCompletado == null) {
        yield const ShowNotification(
          "No se puede enviar: no se ha realizado el ultimo pago o está pendiente.");
        return;
      }

      List<int>? pdfBytes = await reporterRepository.obtenerPdfPoliza(event.cliente);

      if (pdfBytes == null) {
        yield const ShowNotification("No se pudo obtener la póliza para enviar.");
        return;
      }

      String nombreArchivo = "poliza_${event.cliente.policy}.pdf";
      bool enviado = await _enviarNotificacionClienteConDocumento(event.cliente, pdfBytes, nombreArchivo);

      if (enviado) {
        yield const ShowNotification("Póliza enviada exitosamente");
      } else {
        yield const ShowNotification("Error al enviar la póliza");
      }

    } on Exception catch (e) {
      yield const ShowNotification("Error al interactuar con el servicio de notificaciones");
    }
  }

  Future<List<Pago>> _obtenerPagosCliente(String ssn) async {
    try {
      var response = await paymentRepository.requestPayment();

      if (response.statusCode != 200) {
        return [];
      }

      Map<String, dynamic> decoded = jsonDecode(response.body);

      if (!decoded.containsKey(ssn)) {
        return [];
      }

      List<dynamic> rawList = decoded[ssn];
      List<Pago> lista = rawList.map((p) => Pago.fromJson(p)).toList();
      return lista;
    } catch (e) {
      return [];
    }
  }

  Pago? _obtenerUltimoPagoCompletado(List<Pago> pagos) {
    if (pagos.isEmpty) return null;
    Pago ultimo = pagos.last;
    if (ultimo.status == "COMPLETED") {
      return ultimo;
    }
    return null;
  }


  Future<bool> _enviarNotificacionCliente(Cliente cliente) async {
    try {
      String msg = "Hola ${cliente.name} ${cliente.lastName}, su pago ha sido validado y su póliza ${cliente.policy} está activa.";

      var response = await notifierRepository.sendNotification(msg);
      if (response.statusCode == 200) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }
 
  Future<bool> _enviarNotificacionClienteConDocumento(Cliente cliente, List<int> pdfBytes, String nombreArchivo) async {
    try {
      String msg = "Hola ${cliente.name} ${cliente.lastName}. Envío de póliza ${cliente.policy} anexa.";

      var response = await notifierRepository.sendNotificationWithDocument(msg, pdfBytes, nombreArchivo);
      if (response.statusCode == 200) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }
}