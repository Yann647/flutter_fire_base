import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  // Contrôleur pour récupérer le texte saisi
  final TextEditingController _taskController = TextEditingController();

  // --- FONCTION : Ajouter une tâche ---
  void _addTask() {
    if (_taskController.text.isEmpty) return;

    // On ajoute un document dans la collection 'todos'
    FirebaseFirestore.instance.collection('todos').add({
      'title': _taskController.text, // Le titre de la tâche
      'isDone': false, // Par défaut, pas terminée
      'createdAt': Timestamp.now(), // Pour trier par date
    });

    _taskController.clear(); // On vide le champ de texte
    Navigator.of(context).pop(); // On ferme la fenêtre de dialogue
  }

  // --- FONCTION : Supprimer une tâche ---
  void _deleteTask(String docId) {
    FirebaseFirestore.instance.collection('todos').doc(docId).delete();
  }

  // --- FONCTION : Basculer l'état (Fait / Pas fait) ---
  void _toggleTask(String docId, bool currentStatus) {
    FirebaseFirestore.instance.collection('todos').doc(docId).update({
      'isDone': !currentStatus,
    });
  }

  // --- UI : Fenêtre pour ajouter une tâche ---
  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle tâche'),
        content: TextField(
          controller: _taskController,
          decoration: const InputDecoration(hintText: "Ex: Acheter du pain"),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: _addTask,
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Tâches Firebase'),
        backgroundColor: Colors.deepPurple.shade100,
      ),
      // Le bouton flottant pour ajouter
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
      // Le corps de la page : StreamBuilder
      body: StreamBuilder<QuerySnapshot>(
        // On écoute la collection 'todos' triée par date
        stream: FirebaseFirestore.instance
            .collection('todos')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // Cas 1 : Erreur
          if (snapshot.hasError) {
            return const Center(child: Text('Une erreur est survenue'));
          }

          // Cas 2 : Chargement
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Cas 3 : Liste vide
          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Aucune tâche pour le moment !'));
          }

          // Cas 4 : Affichage de la liste
          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              // On récupère les données du document
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final String docId = doc.id; // L'ID unique généré par Firestore

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  // Checkbox pour marquer comme fait
                  leading: Checkbox(
                    value: data['isDone'] ?? false,
                    onChanged: (val) => _toggleTask(docId, data['isDone']),
                  ),
                  // Le titre de la tâche (barré si fini)
                  title: Text(
                    data['title'] ?? 'Sans titre',
                    style: TextStyle(
                      decoration: (data['isDone'] ?? false)
                          ? TextDecoration.lineThrough
                          : null,
                      color: (data['isDone'] ?? false)
                          ? Colors.grey
                          : Colors.black,
                    ),
                  ),
                  // Bouton supprimer
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () => _deleteTask(docId),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
