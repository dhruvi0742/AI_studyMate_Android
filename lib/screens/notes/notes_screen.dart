
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/notes_service.dart';

class StudyNote {
  String id;
  String title;
  String content;
  String category;
  String language;
  String topic;
  DateTime updatedAt;
  bool isPinned;
  bool isFavorite;

  StudyNote({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.language,
    required this.topic,
    required this.updatedAt,
    this.isPinned = false,
    this.isFavorite = false,
  });

  factory StudyNote.fromJson(Map<String, dynamic> json) {
    return StudyNote(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      language: json['language']?.toString() ?? 'English',
      topic: json['topic']?.toString() ?? 'General',
      updatedAt: DateTime.tryParse(
            (json['updatedAt'] ?? json['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      isPinned: json['isPinned'] == true,
      isFavorite: json['isFavorite'] == true,
    );
  }
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final Color primaryColor = const Color(0xFF7047EB);
  final NotesService notesService = NotesService();

  // Controllers owned by this screen.
  // They are disposed only when NotesScreen is disposed.
  final TextEditingController searchController =
      TextEditingController();

  final TextEditingController titleController =
      TextEditingController();

  final TextEditingController contentController =
      TextEditingController();

  final TextEditingController topicController =
      TextEditingController();

  final List<String> categories = [
    'General',
    'Programming',
    'Exam Preparation',
    'Assignments',
    'Personal',
  ];

  final List<String> languages = [
    'English',
    'Hindi',
    'Hinglish',
    'Gujarati',
  ];

  List<StudyNote> notes = [];

  String searchQuery = '';
  String selectedCategory = 'All';

  bool isLoading = true;
  bool isSaving = false;
  bool isGenerating = false;

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  @override
  void dispose() {
    searchController.dispose();
    titleController.dispose();
    contentController.dispose();
    topicController.dispose();
    super.dispose();
  }

  // Load notes from MongoDB
  Future<void> loadNotes() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final result = await notesService.getNotes();

      final loadedNotes = result
          .map((item) => StudyNote.fromJson(item))
          .where((note) => note.id.isNotEmpty)
          .toList();

      if (!mounted) return;

      setState(() {
        notes = loadedNotes;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showMessage('Unable to load notes: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Filter notes
  List<StudyNote> get filteredNotes {
    List<StudyNote> result = List.from(notes);

    if (searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase();

      result = result.where((note) {
        return note.title.toLowerCase().contains(query) ||
            note.content.toLowerCase().contains(query) ||
            note.topic.toLowerCase().contains(query) ||
            note.tagsText.toLowerCase().contains(query);
      }).toList();
    }

    if (selectedCategory != 'All') {
      result = result
          .where((note) => note.category == selectedCategory)
          .toList();
    }

    result.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });

    return result;
  }

  // Create or edit manual note
  void openNoteDialog({StudyNote? note}) {
    if (!mounted) return;

    final bool isEditing = note != null;

    // Reset controller values before opening dialog.
    titleController.text = note?.title ?? '';
    contentController.text = note?.content ?? '';

    String selectedNoteCategory = note?.category ?? 'General';
    String selectedLanguage = note?.language ?? 'English';
    String selectedTopic = note?.topic ?? 'General';

    bool saving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                isEditing ? 'Edit Note' : 'Create New Note',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Note Title',
                          hintText: 'Enter note title',
                          prefixIcon: Icon(Icons.title),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            categories.contains(selectedNoteCategory)
                                ? selectedNoteCategory
                                : 'General',
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            dialogSetState(() {
                              selectedNoteCategory = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            languages.contains(selectedLanguage)
                                ? selectedLanguage
                                : 'English',
                        decoration: const InputDecoration(
                          labelText: 'Language',
                          prefixIcon: Icon(Icons.language),
                          border: OutlineInputBorder(),
                        ),
                        items: languages.map((language) {
                          return DropdownMenuItem(
                            value: language,
                            child: Text(language),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            dialogSetState(() {
                              selectedLanguage = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: contentController,
                        maxLines: 8,
                        maxLength: 10000,
                        decoration: const InputDecoration(
                          labelText: 'Note Content',
                          hintText: 'Write your study notes here...',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          final content = contentController.text.trim();

                          if (title.isEmpty || content.isEmpty) {
                            showMessage(
                              'Please enter title and content.',
                            );
                            return;
                          }

                          dialogSetState(() => saving = true);

                          try {
                            if (isEditing) {
                              await notesService.updateNote(
                                noteId: note.id,
                                title: title,
                                content: content,
                                category: selectedNoteCategory,
                                language: selectedLanguage,
                                topic: selectedTopic,
                              );
                            } else {
                              await notesService.createNote(
                                title: title,
                                content: content,
                                category: selectedNoteCategory,
                                language: selectedLanguage,
                                topic: selectedTopic,
                              );
                            }

                            if (!mounted ||
                                !dialogContext.mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await loadNotes();

                            if (!mounted) return;

                            showMessage(
                              isEditing
                                  ? 'Note updated successfully!'
                                  : 'Note saved to MongoDB successfully!',
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) return;

                            dialogSetState(() => saving = false);
                            showMessage('Unable to save note: $e');
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditing ? 'Update Note' : 'Save Note',
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // AI note generation dialog
  void openGenerateDialog() {
    if (!mounted) return;

    String selectedAIcategory = 'Programming';
    String selectedAILanguage = 'English';

    topicController.clear();

    bool generating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  Icon(Icons.auto_awesome, color: primaryColor),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Generate AI Notes',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Enter a topic and AI will prepare study notes for you.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 18),
                      DropdownButtonFormField<String>(
                        initialValue: selectedAIcategory,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            dialogSetState(() {
                              selectedAIcategory = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: selectedAILanguage,
                        decoration: const InputDecoration(
                          labelText: 'Notes Language',
                          prefixIcon: Icon(Icons.language),
                          border: OutlineInputBorder(),
                        ),
                        items: languages.map((language) {
                          return DropdownMenuItem(
                            value: language,
                            child: Text(language),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            dialogSetState(() {
                              selectedAILanguage = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: topicController,
                        maxLength: 200,
                        decoration: const InputDecoration(
                          labelText: 'Topic',
                          hintText: 'e.g. Flutter State Management',
                          prefixIcon: Icon(Icons.topic_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: generating
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: generating
                      ? null
                      : () async {
                          final topic = topicController.text.trim();

                          if (topic.isEmpty) {
                            showMessage('Please enter a topic.');
                            return;
                          }

                          dialogSetState(() => generating = true);

                          try {
                            await notesService.generateNote(
                              category: selectedAIcategory,
                              language: selectedAILanguage,
                              topic: topic,
                            );

                            if (!mounted ||
                                !dialogContext.mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            await loadNotes();

                            if (!mounted) return;

                            showMessage(
                              'AI notes generated and saved successfully!',
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) return;

                            dialogSetState(() => generating = false);
                            showMessage('AI generation failed: $e');
                          }
                        },
                  icon: generating
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(
                    generating ? 'Generating...' : 'Generate Notes',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Delete note
  void deleteNote(StudyNote note) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Note?'),
          content: Text(
            'Are you sure you want to delete "${note.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  await notesService.deleteNote(note.id);

                  if (!mounted || !dialogContext.mounted) return;

                  Navigator.pop(dialogContext);

                  setState(() {
                    notes.removeWhere(
                      (item) => item.id == note.id,
                    );
                  });

                  showMessage('Note deleted successfully!');
                } catch (e) {
                  showMessage('Unable to delete note: $e');
                }
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Pin or unpin note
  Future<void> togglePin(StudyNote note) async {
    try {
      await notesService.togglePin(note.id);

      if (!mounted) return;

      await loadNotes();

      if (!mounted) return;

      showMessage(
        note.isPinned ? 'Note unpinned.' : 'Note pinned.',
      );
    } catch (e) {
      showMessage('Unable to update pin: $e');
    }
  }

  // Favorite or unfavorite note
  Future<void> toggleFavorite(StudyNote note) async {
    try {
      await notesService.toggleFavorite(note.id);

      if (!mounted) return;

      await loadNotes();

      if (!mounted) return;

      showMessage(
        note.isFavorite
            ? 'Removed from favorites.'
            : 'Added to favorites.',
      );
    } catch (e) {
      showMessage('Unable to update favorite: $e');
    }
  }

  // View note
  void viewNote(StudyNote note) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            note.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      Chip(
                        label: Text(note.category),
                        backgroundColor:
                            primaryColor.withValues(alpha: 0.1),
                        labelStyle: TextStyle(color: primaryColor),
                      ),
                      Chip(
                        label: Text(note.language),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    note.content,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Last updated: ${DateFormat('dd MMM yyyy, hh:mm a').format(note.updatedAt)}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                openNoteDialog(note: note);
              },
              icon: const Icon(Icons.edit, size: 17),
              label: const Text('Edit'),
            ),
          ],
        );
      },
    );
  }

  // Note card
  Widget buildNoteCard(StudyNote note) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => viewNote(note),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (note.isPinned)
                    Icon(
                      Icons.push_pin,
                      color: primaryColor,
                      size: 18,
                    ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        openNoteDialog(note: note);
                      } else if (value == 'delete') {
                        deleteNote(note);
                      } else if (value == 'pin') {
                        togglePin(note);
                      } else if (value == 'favorite') {
                        toggleFavorite(note);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined),
                            SizedBox(width: 10),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'pin',
                        child: Row(
                          children: [
                            const Icon(Icons.push_pin_outlined),
                            const SizedBox(width: 10),
                            Text(
                              note.isPinned ? 'Unpin' : 'Pin',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'favorite',
                        child: Row(
                          children: [
                            const Icon(Icons.favorite_border),
                            const SizedBox(width: 10),
                            Text(
                              note.isFavorite
                                  ? 'Remove Favorite'
                                  : 'Add Favorite',
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            SizedBox(width: 10),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                note.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black54,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 14,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      note.category,
                      style: TextStyle(
                        fontSize: 11,
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (note.isFavorite)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.favorite,
                        size: 15,
                        color: Colors.red,
                      ),
                    ),
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    DateFormat('dd MMM yyyy').format(note.updatedAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'View Note →',
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleNotes = filteredNotes;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: const Text(
          'My Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh Notes',
            onPressed: isLoading ? null : loadNotes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: isLoading
          ? null
          : FloatingActionButton.extended(
              onPressed: openNoteDialog,
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add Note'),
            ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    18, 18, 18, 10,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor,
                          const Color(0xFF9B7AF5),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.note_alt_outlined,
                          color: Colors.white,
                          size: 42,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Study Notes',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${notes.length} notes created',
                                style: const TextStyle(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // AI Generate button
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: openGenerateDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text(
                        'Generate Notes with AI',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),

                // Search
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() => searchQuery = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search notes...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() => searchQuery = '');
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Category filters
                SizedBox(
                  height: 45,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                    ),
                    children: ['All', ...categories].map((category) {
                      final isSelected =
                          selectedCategory == category;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: isSelected,
                          selectedColor: primaryColor,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              selectedCategory = category;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 10),

                // Notes list
                Expanded(
                  child: visibleNotes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(
                                searchQuery.isNotEmpty ||
                                        selectedCategory != 'All'
                                    ? Icons.search_off
                                    : Icons.note_add_outlined,
                                size: 65,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                searchQuery.isNotEmpty ||
                                        selectedCategory != 'All'
                                    ? 'No notes found'
                                    : 'No notes yet',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Create a note or generate one with AI.',
                                style: TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            18, 8, 18, 90,
                          ),
                          itemCount: visibleNotes.length,
                          itemBuilder: (context, index) {
                            return buildNoteCard(
                              visibleNotes[index],
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

extension on StudyNote {
  String get tagsText => '';
}
