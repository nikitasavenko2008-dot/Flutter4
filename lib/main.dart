import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Заметки',
      debugShowCheckedModeBanner: false,
      home: const NotesPage(),
    );
  }
}

class Note {
  Note({
    required this.id,
    required this.text,
    required this.createdAt,
    this.updatedAt,
    this.isImportant = false,
  });

  final int id;
  String text;
  final DateTime createdAt;
  DateTime? updatedAt;
  bool isImportant;

  bool get isEdited => updatedAt != null;
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  final List<Note> _notes = [];
  int _nextId = 1;
  int? _editingId;

  bool get _isEditing => _editingId != null;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startEditing(Note note) {
    setState(() {
      _editingId = note.id;
      _controller.text = note.text;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    });
    _focusNode.requestFocus();
  }

  void _cancelEditing() {
    setState(() {
      _editingId = null;
      _controller.clear();
    });
  }

  void _save() {
    final String text = _controller.text.trim();
    if (text.isEmpty) {
      _showMessage('Введите текст заметки');
      return;
    }

    setState(() {
      if (_isEditing) {
        final Note note = _notes.firstWhere((n) => n.id == _editingId);
        note
          ..text = text
          ..updatedAt = DateTime.now();
      } else {
        _notes.insert(
          0,
          Note(id: _nextId++, text: text, createdAt: DateTime.now()),
        );
      }
      _editingId = null;
      _controller.clear();
    });
    _focusNode.unfocus();
  }

  void _delete(Note note) {
    final int index = _notes.indexOf(note);
    setState(() {
      _notes.removeAt(index);
      if (_editingId == note.id) {
        _editingId = null;
        _controller.clear();
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Заметка удалена'),
          action: SnackBarAction(
            label: 'Вернуть',
            onPressed: () => setState(() => _notes.insert(index, note)),
          ),
        ),
      );
  }

  void _openNote(Note note) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note.isImportant ? '⭐️ Важная заметка' : 'Заметка'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(note.text),
              const SizedBox(height: 12),
              Text(
                '${note.isEdited ? 'Изменено' : 'Создано'}: '
                '${_formatDate(note.updatedAt ?? note.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void _markImportant(Note note) {
    if (note.isImportant) return;
    setState(() {
      note.isImportant = true;
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _formatDate(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(date.day)}.${two(date.month)}.${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Заметки'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (_isEditing)
                  Row(
                    children: [
                      const Text('Редактирование заметки'),
                      const Spacer(),
                      TextButton(
                        onPressed: _cancelEditing,
                        child: const Text('Отмена'),
                      ),
                    ],
                  ),
                CallbackShortcuts(
                  bindings: <SingleActivator, VoidCallback>{
                    const SingleActivator(LogicalKeyboardKey.enter,
                            control: true):
                        _save,
                  },
                  child: Focus(
                    focusNode: _focusNode,
                    child: TextField(
                      controller: _controller,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Текст заметки',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _save,
                    child: Text(_isEditing
                        ? 'Сохранить изменения'
                        : 'Добавить заметку'),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Всего заметок: ${_notes.length}'),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: _notes.isEmpty
                ? const Center(child: Text('Заметок пока нет'))
                : ListView.builder(
                    itemCount: _notes.length,
                    itemBuilder: (context, index) {
                      final Note note = _notes[index];
                      return Dismissible(
                        key: ValueKey(note.id),
                        direction: note.isImportant
                            ? DismissDirection.horizontal
                            : DismissDirection.endToStart,
                        background: Container(
                          color: Colors.green,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 16),
                          child: const Icon(Icons.star_border,
                              color: Colors.white),
                        ),
                        secondaryBackground: Container(
                          color: Colors.redAccent,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            setState(() {
                              note.isImportant = false;
                            });
                            return false;
                          }
                          return true;
                        },
                        onDismissed: (_) => _delete(note),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _openNote(note),
                          onDoubleTap: () => _markImportant(note),
                          onLongPress: () => _startEditing(note),
                          child: Card(
                            color: note.isImportant
                                ? Colors.amber.shade100
                                : null,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: ListTile(
                              leading: note.isImportant
                                  ? const Text(
                                      '⭐️',
                                      style: TextStyle(fontSize: 22),
                                    )
                                  : null,
                              title: Text(
                                note.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${note.isEdited ? 'Изменено' : 'Создано'}: '
                                '${_formatDate(note.updatedAt ?? note.createdAt)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: () => _startEditing(note),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete),
                                    onPressed: () => _delete(note),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}