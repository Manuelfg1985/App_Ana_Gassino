import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indiceActual = 0; 

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _usuarioActual = FirebaseAuth.instance.currentUser;

  // Variables de control para la calculadora
  DateTime _lunesSeleccionado = DateTime(2026, 7, 13); 
  final TextEditingController _valorHoraBaseController = TextEditingController(text: "0");
  final TextEditingController _fechaSemanaController = TextEditingController(text: "13/07/2026");

  final List<DiaRegistro> _dias = [
    DiaRegistro(dia: "Lunes", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Martes", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Miércoles", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Jueves", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Viernes", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Sábado", horas: 0.0, tarifa: 0),
    DiaRegistro(dia: "Domingo", horas: 0.0, tarifa: 0),
  ];

  double get totalHoras => _dias.fold(0.0, (sum, item) => sum + item.horas);
  double get totalAPagar => _dias.fold(0.0, (sum, item) => sum + item.pagoCalcular);

  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? seleccionado = await showDatePicker(
      context: context,
      initialDate: _lunesSeleccionado,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (seleccionado != null) {
      setState(() {
        _lunesSeleccionado = seleccionado;
        _fechaSemanaController.text = 
            "${seleccionado.day.toString().padLeft(2, '0')}/${seleccionado.month.toString().padLeft(2, '0')}/${seleccionado.year}";
      });
    }
  }

  void _procesarYAgregarSemana() {
    double tarifaActual = double.tryParse(_valorHoraBaseController.text) ?? 0.0;
    setState(() {
      for (int i = 0; i < _dias.length; i++) {
        _dias[i].tarifa = tarifaActual;
        _dias[i].horas = 0.0; 
        _dias[i].esFeriado = false;
      }
    });
  }

  void _actualizarTarifasGlobales(String valor) {
    setState(() {
      double nuevaTarifa = double.tryParse(valor) ?? 0.0;
      for (var d in _dias) { d.tarifa = nuevaTarifa; }
    });
  }

  // ENVIAR DATOS EXCLUSIVAMENTE A FIREBASE FIRESTORE
  Future<void> _guardarSemanaActual() async {
    if (totalHoras == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No puedes guardar una semana con 0 horas.'), backgroundColor: Colors.orange),
      );
      return;
    }

    if (_usuarioActual == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Usuario no autenticado.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    try {
      await _firestore.collection('pagos_semanales').add({
        "userId": _usuarioActual!.uid, 
        "semana": _fechaSemanaController.text,
        "horas": totalHoras,
        "total": totalAPagar,
        "estado": "Pagado",
        "fechaCreacion": FieldValue.serverTimestamp(), 
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Semana del ${_fechaSemanaController.text} guardada correctamente en Firebase!'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar en Firebase: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  // ELIMINAR REGISTRO DE FIREBASE
  Future<void> _eliminarHistorial(String documentId) async {
    try {
      await _firestore.collection('pagos_semanales').doc(documentId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registro eliminado con éxito.'),
            backgroundColor: Colors.black87,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  void dispose() {
    _valorHoraBaseController.dispose();
    _fechaSemanaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> vistas = [
      _construirCalculadora(),
      _construirHistorialRealtime(), 
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(_indiceActual == 0 ? 'Panel de Control' : 'Historial de Pagos'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
          )
        ],
      ),
      body: vistas[_indiceActual],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceActual,
        onTap: (index) => setState(() => _indiceActual = index),
        selectedItemColor: const Color(0xFF2563EB),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calculate), label: 'Calculadora'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
        ],
      ),
    );
  }

  Widget _construirCalculadora() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('💰', style: TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pago Semanal Honorarios (Ana Maria Gassino)',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Registrá tus horas trabajadas por día y calculá tu pago, con doble tarifa en feriados.',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Text('Valor hora (\$): ', style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 90,
                  height: 40,
                  child: TextField(
                    controller: _valorHoraBaseController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onChanged: _actualizarTarifasGlobales, 
                  ),
                ),
                const SizedBox(width: 16),
                const Text('Semana (lunes): ', style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 140,
                  height: 40,
                  child: TextField(
                    controller: _fechaSemanaController,
                    readOnly: true, 
                    onTap: () => _seleccionarFecha(context),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_month, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _procesarYAgregarSemana, 
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE2E8F0), 
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: const Text('Cargar semana'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(const Color(0xFF1E293B)),
                headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                columns: const [
                  DataColumn(label: Text('Día')),
                  DataColumn(label: Text('Horas')),
                  DataColumn(label: Text('Tarifa/hora')),
                  DataColumn(label: Text('Feriado (x2)')),
                  DataColumn(label: Text('Pago')),
                ],
                rows: _dias.map((dia) {
                  return DataRow(cells: [
                    DataCell(Text(dia.dia, style: const TextStyle(fontWeight: FontWeight.w500))),
                    DataCell(
                      SizedBox(
                        width: 80,
                        child: TextFormField(
                          key: ValueKey(dia.horas), 
                          initialValue: dia.horas == 0.0 ? "" : dia.horas.toString(),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: (val) {
                            setState(() {
                              String formateado = val.replaceAll(',', '.');
                              dia.horas = double.tryParse(formateado) ?? 0.0;
                            });
                          },
                        ),
                      ),
                    ),
                    DataCell(
                      Container(
                        alignment: Alignment.center,
                        width: 80,
                        child: Text(dia.tarifa.toStringAsFixed(0), style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                    DataCell(
                      Checkbox(
                        value: dia.esFeriado,
                        onChanged: (val) => setState(() => dia.esFeriado = val ?? false),
                      ),
                    ),
                    DataCell(
                      Text('\$${dia.pagoCalcular.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ]);
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 32,
            runSpacing: 8,
            children: [
              Text(
                'Total horas: ${totalHoras.toStringAsFixed(1).replaceAll('.0', '')}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              Text(
                'Total a pagar: \$${totalAPagar.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _guardarSemanaActual,
            icon: const Icon(Icons.save, color: Colors.white, size: 18),
            label: const Text('Guardar semana', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB), 
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          )
        ],
      ),
    );
  }

  Widget _construirHistorialRealtime() {
    if (_usuarioActual == null) {
      return const Center(child: Text('Inicia sesión para ver tu historial.'));
    }

    return StreamBuilder<QuerySnapshot>(
      // Quitamos .orderBy() de la consulta de red para evitar el error del índice compuesto
      stream: _firestore
          .collection('pagos_semanales')
          .where('userId', isEqualTo: _usuarioActual.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error al cargar datos: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final documentos = snapshot.data?.docs ?? [];

        if (documentos.isEmpty) {
          return const Center(
            child: Text('No hay registros guardados.', style: TextStyle(fontSize: 16, color: Colors.grey)),
          );
        }

        // ORDENACIÓN LOCAL EN MEMORIA (Evita exigir el Index compuesto de Firebase)
        documentos.sort((a, b) {
          final datosA = a.data() as Map<String, dynamic>;
          final datosB = b.data() as Map<String, dynamic>;
          final Timestamp? fechaA = datosA['fechaCreacion'] as Timestamp?;
          final Timestamp? fechaB = datosB['fechaCreacion'] as Timestamp?;
          
          if (fechaA == null) return 1;
          if (fechaB == null) return -1;
          return fechaB.compareTo(fechaA); // Los más nuevos arriba
        });

        return ListView.builder(
          padding: const EdgeInsets.all(24.0),
          itemCount: documentos.length,
          itemBuilder: (context, index) {
            final doc = documentos[index];
            final datos = doc.data() as Map<String, dynamic>;
            final String idDocumento = doc.id; 
            
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 12.0), 
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12), 
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF1F5F9),
                  child: Icon(Icons.receipt_long, color: Color(0xFF475569)),
                ),
                title: Text(
                  'Semana del ${datos["semana"] ?? "Sin fecha"}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                ),
                subtitle: Text('Horas acumuladas: ${datos["horas"] ?? 0} h'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min, 
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '\$${(datos["total"] ?? 0.0).toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF16A34A)),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: datos["estado"] == "Pagado" ? const Color(0xFFDCFCE7) : const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            datos["estado"] ?? "Pagado",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: datos["estado"] == "Pagado" ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                            ),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('¿Eliminar registro?'),
                            content: Text('¿Estás seguro de que quieres borrar la semana del ${datos["semana"]} de tu historial?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _eliminarHistorial(idDocumento); 
                                },
                                child: const Text('Eliminar', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class DiaRegistro {
  final String dia;
  double horas; 
  double tarifa;
  bool esFeriado;

  DiaRegistro({
    required this.dia,
    required this.horas,
    required this.tarifa,
    this.esFeriado = false,
  });

  double get pagoCalcular {
    double multiplicador = esFeriado ? 2.0 : 1.0;
    return horas * tarifa * multiplicador;
  }
}