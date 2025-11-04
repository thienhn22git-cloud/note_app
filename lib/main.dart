import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:collection'; // Để dùng UnmodifiableListView

// --- 1. Model: Dữ liệu cho một ghi chú ---
class Note {
  String id;
  String content;

  Note({required this.id, required this.content});
}

// --- 2. State Management: Lớp quản lý trạng thái ứng dụng ---
class NoteProvider extends ChangeNotifier {
  // Dùng private list để đảm bảo dữ liệu chỉ được sửa đổi thông qua các hàm
  final List<Note> _notes = [];

  // Cung cấp một view không thể sửa đổi (Unmodifiable) ra bên ngoài
  UnmodifiableListView<Note> get notes => UnmodifiableListView(_notes);

  // Hàm thêm ghi chú mới
  void addNote(String content) {
    final newNote = Note(
      // Dùng thời gian làm ID đơn giản
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
    );
    _notes.add(newNote);
    // Thông báo cho các widget đang "lắng nghe" để cập nhật UI
    notifyListeners();
  }

  // Hàm sửa ghi chú
  void editNote(String id, String newContent) {
    try {
      // Tìm ghi chú theo ID
      final note = _notes.firstWhere((note) => note.id == id);
      note.content = newContent;
      notifyListeners();
    } catch (e) {
      print("Không tìm thấy ghi chú để sửa: $e");
    }
  }

  // Hàm xóa ghi chú
  void deleteNote(String id) {
    _notes.removeWhere((note) => note.id == id);
    notifyListeners();
  }
}

// --- 3. Entry Point: Hàm main và cài đặt Provider ---
void main() {
  runApp(
    //Sử dụng ChangeNotifierProvider để cung cấp NoteProvider cho toàn bộ ứng dụng
    ChangeNotifierProvider(
      create: (context) => NoteProvider(),
      child: const MyApp(),
    ),
  );
}

// --- 4. Root Widget: Cài đặt MaterialApp ---
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Provider Notes',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.deepPurple,
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.deepPurple,
        ),
      ),
      home: const NoteListScreen(),
    );
  }
}

// --- 5. UI: Màn hình chính hiển thị danh sách ghi chú ---
class NoteListScreen extends StatelessWidget {
  const NoteListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Sử dụng context.watch<NoteProvider>() để widget này tự động
    // build lại khi notifyListeners() được gọi.
    final noteProvider = context.watch<NoteProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ghi Chú (Provider)'),
      ),
      body: noteProvider.notes.isEmpty
          ? const Center(
              child: Text('Không có ghi chú nào. Hãy thêm một ghi chú!'),
            )
          : ListView.builder(
              itemCount: noteProvider.notes.length,
              itemBuilder: (context, index) {
                final note = noteProvider.notes[index];
                return ListTile(
                  title: Text(note.content),
                  // Khi nhấn vào: Mở dialog để sửa
                  onTap: () {
                    _showNoteDialog(context, noteProvider, note: note);
                  },
                  // Nút xóa
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () {
                      // Sử dụng context.read() bên trong một callback
                      // để thực hiện hành động mà không cần "lắng nghe"
                      context.read<NoteProvider>().deleteNote(note.id);
                    },
                  ),
                );
              },
            ),
      // Nút thêm ghi chú (FloatingActionButton)
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Mở dialog để thêm mới (không truyền `note`)
          _showNoteDialog(context, context.read<NoteProvider>());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// --- 6. UI: Dialog để Thêm/Sửa ghi chú ---
void _showNoteDialog(BuildContext context, NoteProvider provider, {Note? note}) {
  // Xác định xem đây là dialog Sửa hay Thêm mới
  final bool isEditing = note != null;
  
  // Dùng TextEditingController để quản lý nội dung của TextField
  final TextEditingController controller = TextEditingController(
    text: isEditing ? note.content : '',
  );

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(isEditing ? 'Sửa Ghi Chú' : 'Thêm Ghi Chú'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nhập nội dung...'),
          maxLines: null, // Cho phép nhập nhiều dòng
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              final content = controller.text.trim();
              if (content.isNotEmpty) {
                if (isEditing) {
                  // Gọi hàm sửa
                  provider.editNote(note.id, content);
                } else {
                  // Gọi hàm thêm
                  provider.addNote(content);
                }
                Navigator.pop(context); // Đóng dialog sau khi lưu
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      );
    },
  );
}