import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UsuarioRepositorio {
  final _db = FirebaseFirestore.instance;

  Future<void> guardarUsuario({required String nombre, required String telefono}) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await _db.collection("usuarios").doc(uid).set({
      "nombre": nombre,
      "telefono": telefono,
      "updatedAt": FieldValue.serverTimestamp(),
      "createdAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> obtenerUsuario() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _db.collection("usuarios").doc(uid).get();
  }
}
