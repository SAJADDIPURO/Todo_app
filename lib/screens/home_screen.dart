import 'package:flutter/material.dart';
import '../models/note.dart';
import '../database/database_helper.dart';
import '../widgets/note_list.dart';
import '../widgets/loading_indicator.dart';
import 'add_edit_note_screen.dart';
import 'note_detail_screen.dart';
import 'login_sreec.dart'; // Add this import

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<Note> _notes = [];
  bool _isLoading = true;
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    try {
      final notes = await _databaseHelper.getNotes();
      await Future.delayed(const Duration(milliseconds: 300)); // efek halus
      setState(() {
        _notes = notes;
        _isLoading = false;
      });
    } catch (e) {
      _showError('Gagal memuat catatan');
      setState(() => _isLoading = false);
    }
  }

  void _addNote() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AddEditNoteScreen()),
    );

    if (result != null && mounted) {
      final newNote = Note(
        title: result['title'] ?? 'No Title',
        description: result['description'] ?? 'No Description',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        label: result['label'] ?? 'Umum',
        color: result['color'] ?? '#1565C0',
        imagePath: result['imagePath'],
      );
      await _databaseHelper.insertNote(newNote);
      await _loadNotes();
      _showSuccess('✅ Catatan berhasil ditambahkan');
    }
  }

  void _viewNote(Note note) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => NoteDetailScreen(note: note)),
    );

    if (result == 'deleted') {
      _notes.removeWhere((n) => n.id == note.id);
      _showSuccess('🗑️ Catatan dihapus');
      setState(() {});
    } else {
      await _loadNotes();
    }
  }

  void _deleteNote(Note note) async {
    await _databaseHelper.deleteNote(note.id!);
    _notes.removeWhere((n) => n.id == note.id);
    setState(() {});
    _showSuccess('🗑️ Catatan dihapus');
  }

  void _toggleComplete(Note note, bool isCompleted) async {
    final updated = Note(
      id: note.id,
      title: note.title,
      description: note.description,
      createdAt: note.createdAt,
      updatedAt: DateTime.now(),
      isCompleted: isCompleted,
      color: note.color,
      label: note.label,
      imagePath: note.imagePath,
    );
    await _databaseHelper.updateNote(updated);
    _loadNotes();
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1565C0),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const LoginScreen(),
                ),
              );
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white.withOpacity(0.8),
        centerTitle: true,
        title: const Text(
          'MyNotes Pro',
          style: TextStyle(
            color: Color(0xFF0D47A1),
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF0D47A1)),
            onPressed: _loadNotes,
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xFF0D47A1)),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE3F2FD), Color(0xFFF5F7FA)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          _isLoading
              ? const LoadingIndicator()
              : _notes.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: _loadNotes,
                      color: const Color(0xFF1565C0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: AnimatedList(
                          initialItemCount: _notes.length,
                          itemBuilder: (context, index, animation) {
                            final note = _notes[index];
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.1),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: NoteCard(
                                  note: note,
                                  onTap: () => _viewNote(note),
                                  onDelete: () => _deleteNote(note),
                                  onToggleComplete: (v) =>
                                      _toggleComplete(note, v),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1976D2), Color(0xFF512DA8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.blueAccent.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _addNote,
          backgroundColor: Colors.transparent,
          elevation: 0,
          label: const Text(
            'Tambah Catatan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
          icon: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.dashboard_outlined,
                size: 100, color: Colors.blueGrey.shade300),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Catatan',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A237E),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Mulai buat ide, rencana, atau memo profesional Anda dengan menekan tombol di bawah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.blueGrey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final Function(bool) onToggleComplete;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onDelete,
    required this.onToggleComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2.5,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white.withOpacity(0.95),
      shadowColor: Colors.blueGrey.withOpacity(0.2),
      child: ListTile(
        onTap: onTap,
        leading: Checkbox(
          value: note.isCompleted,
          onChanged: (val) => onToggleComplete(val ?? false),
          activeColor: const Color(0xFF1565C0),
        ),
        title: Text(
          note.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            decoration:
                note.isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
            color: note.isCompleted
                ? Colors.grey.shade500
                : const Color(0xFF0D47A1),
          ),
        ),
        subtitle: Text(
          note.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.grey.shade700),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          onPressed: onDelete,
        ),
      ),
    );
  }
}