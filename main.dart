import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// --- MODEL DATA ---

/// Model data untuk setiap tugas (To-Do Item)
class TodoItem {
  String id;
  String title;
  String description;
  bool isDone;

  TodoItem({
    required this.id,
    required this.title,
    required this.description,
    this.isDone = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'isDone': isDone,
  };

  // Membuat objek TodoItem dari Map (saat dibaca dari penyimpanan)
  factory TodoItem.fromJson(Map<String, dynamic> json) => TodoItem(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    isDone: json['isDone'],
  );

  static String generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }
}

void main() {
  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color darkGreenPrimary = Color(0xFF004D40);

    return MaterialApp(
      title: 'Aplikasi To-Do List',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: darkGreenPrimary,
          foregroundColor: Colors.white,
        ),
        colorScheme: ColorScheme.fromSwatch(
          primarySwatch: Colors.green,
        ).copyWith(
          primary: darkGreenPrimary,
          secondary: darkGreenPrimary,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const TodoListPage(),
        '/add_edit': (context) => const TodoAddEditPage(),
      },
    );
  }
}

class TodoService {
  static const _key = 'todoList';

  // Mengambil daftar tugas yang tersimpan secara lokal
  Future<List<TodoItem>> loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);

    if (jsonString != null) {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => TodoItem.fromJson(json)).toList();
    }
    return [];
  }

  // Menyimpan daftar tugas ke penyimpanan lokal
  Future<void> saveTodos(List<TodoItem> todos) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = json.encode(todos.map((todo) => todo.toJson()).toList());
    await prefs.setString(_key, jsonString);
  }
}

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  final TodoService _todoService = TodoService();
  List<TodoItem> _todos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    setState(() {
      _isLoading = true;
    });
    final loadedTodos = await _todoService.loadTodos();
    setState(() {
      _todos = loadedTodos;
      _isLoading = false;
    });
  }

  Future<void> _deleteTodo(TodoItem todo) async {
    setState(() {
      _todos.removeWhere((item) => item.id == todo.id);
    });
    await _todoService.saveTodos(_todos);
    _showSnackBar(context, 'Tugas "${todo.title}" berhasil dihilangkan!');
  }

  Future<void> _toggleDone(TodoItem todo) async {
    setState(() {
      todo.isDone = !todo.isDone;
    });
    await _todoService.saveTodos(_todos);
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Navigasi ke halaman Tambah/Edit
  void _navigateToAddEdit({TodoItem? todo}) async {
    final result = await Navigator.pushNamed(
      context,
      '/add_edit',
      arguments: todo,
    );

    if (result == true) {
      _loadTodos();
      _showSnackBar(context, todo == null ? 'Tugas baru berhasil ditambahkan.' : 'Tugas berhasil diperbarui.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Hal Yang Harus Dilakukan'),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _todos.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 10),
            Text(
              'Wih, semua tugas sudah beres! Mau nambah?',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: _todos.length,
        itemBuilder: (context, index) {
          final todo = _todos[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.symmetric(vertical: 6.0),
            child: ListTile(
              leading: Checkbox(
                value: todo.isDone,
                onChanged: (bool? value) {
                  _toggleDone(todo);
                },
                activeColor: primaryColor,
              ),
              title: Text(
                todo.title, // Field 'title' untuk judul Tugas
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: todo.isDone ? TextDecoration.lineThrough : TextDecoration.none,
                  color: todo.isDone ? Colors.grey : Colors.black87,
                ),
              ),
              subtitle: Text(
                todo.description, // Field 'description' untuk detail tugas
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  decoration: todo.isDone ? TextDecoration.lineThrough : TextDecoration.none,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tombol Edit
                  IconButton(
                    icon: Icon(Icons.edit, color: primaryColor.withOpacity(0.8)),
                    onPressed: () => _navigateToAddEdit(todo: todo),
                    tooltip: 'Ganti Tugas',
                  ),
                  // Tombol Hapus
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () => _deleteTodo(todo),
                    tooltip: 'Hapus Saja',
                  ),
                ],
              ),
              onTap: () => _toggleDone(todo),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEdit(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        tooltip: 'Tambahkan Tugas Baru',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TodoAddEditPage extends StatefulWidget {
  const TodoAddEditPage({super.key});

  @override
  State<TodoAddEditPage> createState() => _TodoAddEditPageState();
}

class _TodoAddEditPageState extends State<TodoAddEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final TodoService _todoService = TodoService();
  TodoItem? _editingTodo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is TodoItem) {
      _editingTodo = args;
      _titleController.text = _editingTodo!.title; // Mengisi Judul dari field 'title'
      _descriptionController.text = _editingTodo!.description; // Mengisi Deskripsi dari field 'description'
    }
  }

  Future<void> _saveTodo() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      // Muat semua tugas yang ada
      final existingTodos = await _todoService.loadTodos();

      if (_editingTodo == null) {
        final newTodo = TodoItem(
          id: TodoItem.generateId(),
          title: _titleController.text,
          description: _descriptionController.text,
          isDone: false,
        );
        existingTodos.add(newTodo);
      } else {
        final index = existingTodos.indexWhere((item) => item.id == _editingTodo!.id);
        if (index != -1) {
          existingTodos[index] = TodoItem(
            id: _editingTodo!.id,
            title: _titleController.text,
            description: _descriptionController.text,
            isDone: _editingTodo!.isDone,
          );
        }
      }

      // Simpan seluruh daftar
      await _todoService.saveTodos(existingTodos);
      // Kembali ke halaman utama
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isEditing = _editingTodo != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah Rencana' : 'Tambahkan Tugas Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Input Judul Tugas
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Judul Tugas (Contoh: Beli Kopi)',
                  hintText: 'Apa yang harus dilakukan?',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: Icon(Icons.list_alt, color: primaryColor),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Judul tugas tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // Input Deskripsi Tugas
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Catatan Detail (Opsional)',
                  hintText: 'Kapan, di mana, atau hal penting lainnya...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: Icon(Icons.description, color: primaryColor),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 30.0),

              // Tombol Simpan
              ElevatedButton.icon(
                onPressed: _saveTodo,
                icon: const Icon(Icons.save),
                label: Text(
                  isEditing ? 'Simpan Perubahan' : 'Masukkan ke Daftar',
                  style: const TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
