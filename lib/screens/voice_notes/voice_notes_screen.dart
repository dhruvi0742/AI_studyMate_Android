
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:record/record.dart';

import '../../config/api_config.dart';

class VoiceNotesScreen extends StatefulWidget {
  const VoiceNotesScreen({super.key});

  @override
  State<VoiceNotesScreen> createState() => _VoiceNotesScreenState();
}

class _VoiceNotesScreenState extends State<VoiceNotesScreen> {
  static const Color primaryColor = Color(0xFF6C35DE);
  static const Color backgroundColor = Color(0xFFF7F5FC);

  // Chrome uses localhost; Android uses the laptop's IP.
  static String get baseUrl =>
      '${ApiConfig.baseUrl}/api/voice-notes';

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<Uint8List>? _recordSubscription;
  StreamSubscription<PlayerState>? _playerSubscription;

  final List<int> _audioChunks = [];

  List<dynamic> _voiceNotes = [];

  bool _isRecording = false;
  bool _isPaused = false;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _isPlaying = false;

  String? _playingId;
  String? _errorMessage;

  Duration _recordingDuration = Duration.zero;

  Timer? _recordingTimer;

  @override
  void initState() {
    super.initState();

    _loadVoiceNotes();

    _playerSubscription =
        _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;

      setState(() {
        _isPlaying = state == PlayerState.playing;

        if (state == PlayerState.completed ||
            state == PlayerState.stopped) {
          _playingId = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _recordSubscription?.cancel();
    _playerSubscription?.cancel();

    _recorder.dispose();
    _player.dispose();

    super.dispose();
  }

  // Firebase Authentication Token
  Future<String> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to get authentication token.');
    }

    return token;
  }

  Map<String, String> _headers(String token) {
    return {
      'Authorization': 'Bearer $token',
    };
  }

  // Load saved voice notes
  Future<void> _loadVoiceNotes() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _getToken();

      final response = await http.get(
        Uri.parse(baseUrl),
        headers: _headers(token),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to load voice notes: ${response.body}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        if (decoded is List) {
          _voiceNotes = decoded;
        } else if (decoded is Map) {
          final data =
              decoded['data'] ?? decoded['voiceNotes'] ?? [];

          _voiceNotes = data is List ? data : [];
        } else {
          _voiceNotes = [];
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Start recording
  Future<void> _startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();

      if (!hasPermission) {
        _showMessage('Microphone permission is required.');
        return;
      }

      _audioChunks.clear();
      _recordingDuration = Duration.zero;

      await _player.stop();

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      _recordSubscription = stream.listen(
        (chunk) {
          _audioChunks.addAll(chunk);
        },
        onError: (error) {
          _showMessage('Recording error: $error');
        },
      );

      _recordingTimer?.cancel();

      _recordingTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (!mounted || _isPaused) return;

          setState(() {
            _recordingDuration += const Duration(seconds: 1);
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _isRecording = true;
        _isPaused = false;
      });
    } catch (e) {
      _showMessage('Unable to start recording: $e');
    }
  }

  // Pause recording
  Future<void> _pauseRecording() async {
    try {
      await _recorder.pause();

      if (!mounted) return;

      setState(() {
        _isPaused = true;
      });
    } catch (e) {
      _showMessage('Unable to pause recording: $e');
    }
  }

  // Resume recording
  Future<void> _resumeRecording() async {
    try {
      await _recorder.resume();

      if (!mounted) return;

      setState(() {
        _isPaused = false;
      });
    } catch (e) {
      _showMessage('Unable to resume recording: $e');
    }
  }

  // Stop recording
  Future<void> _stopRecording() async {
    try {
      await _recorder.stop();

      await _recordSubscription?.cancel();
      _recordSubscription = null;

      _recordingTimer?.cancel();

      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _isPaused = false;
      });

      if (_audioChunks.isEmpty) {
        _showMessage('No audio recorded.');
        return;
      }

      await _uploadRecording();
    } catch (e) {
      _showMessage('Unable to stop recording: $e');
    }
  }

  // Convert PCM audio into WAV
  Uint8List _buildWavBytes(List<int> pcmData) {
    const int sampleRate = 16000;
    const int channels = 1;
    const int bitsPerSample = 16;

    final int byteRate =
        sampleRate * channels * bitsPerSample ~/ 8;

    final int blockAlign =
        channels * bitsPerSample ~/ 8;

    final header = ByteData(44);

    void writeString(int offset, String value) {
      for (int i = 0; i < value.length; i++) {
        header.setUint8(
          offset + i,
          value.codeUnitAt(i),
        );
      }
    }

    writeString(0, 'RIFF');
    header.setUint32(
      4,
      36 + pcmData.length,
      Endian.little,
    );

    writeString(8, 'WAVE');
    writeString(12, 'fmt ');

    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);

    header.setUint32(
      24,
      sampleRate,
      Endian.little,
    );

    header.setUint32(
      28,
      byteRate,
      Endian.little,
    );

    header.setUint16(
      32,
      blockAlign,
      Endian.little,
    );

    header.setUint16(
      34,
      bitsPerSample,
      Endian.little,
    );

    writeString(36, 'data');

    header.setUint32(
      40,
      pcmData.length,
      Endian.little,
    );

    return Uint8List.fromList([
      ...header.buffer.asUint8List(),
      ...pcmData,
    ]);
  }

  // Upload recording to backend
  Future<void> _uploadRecording() async {
    if (_audioChunks.isEmpty) return;

    if (!mounted) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final token = await _getToken();

      final wavBytes = _buildWavBytes(_audioChunks);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload'),
      );

      request.headers.addAll(_headers(token));

      request.fields['title'] =
          'Voice Note ${DateTime.now().toString().substring(0, 16)}';

      request.fields['duration'] =
          _recordingDuration.inSeconds.toString();

      request.files.add(
        http.MultipartFile.fromBytes(
          'audio',
          wavBytes,
          filename:
              'voice_note_${DateTime.now().millisecondsSinceEpoch}.wav',
          contentType: MediaType('audio', 'wav'),
        ),
      );

      final streamedResponse = await request.send();

      final response =
          await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200 &&
          response.statusCode != 201) {
        throw Exception(
          'Upload failed (${response.statusCode}): ${response.body}',
        );
      }

      _audioChunks.clear();

      _showMessage(
        'Voice note uploaded successfully!',
      );

      await _loadVoiceNotes();
    } catch (e) {
      _showMessage('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  // Play recording
  Future<void> _playRecording(
    Map<String, dynamic> recording,
  ) async {
    final id = recording['_id']?.toString();

    if (id == null) return;

    try {
      if (_playingId == id && _isPlaying) {
        await _player.pause();
        return;
      }

      final token = await _getToken();

      final audioUrl = '$baseUrl/$id/audio';

      final audioResponse = await http.get(
        Uri.parse(audioUrl),
        headers: _headers(token),
      );

      if (audioResponse.statusCode != 200) {
        throw Exception(
          'Unable to download audio: ${audioResponse.statusCode}',
        );
      }

      await _player.stop();

      if (!mounted) return;

      setState(() {
        _playingId = id;
      });

      await _player.play(
        BytesSource(audioResponse.bodyBytes),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _playingId = null;
        });
      }

      _showMessage('Playback failed: $e');
    }
  }

  // Rename voice note
  Future<void> _renameNote(
    Map<String, dynamic> note,
  ) async {
    final controller = TextEditingController(
      text: note['title']?.toString() ?? 'Voice Note',
    );

    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename Voice Note'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  controller.text.trim(),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newTitle == null || newTitle.isEmpty) return;

    try {
      final token = await _getToken();

      final response = await http.patch(
        Uri.parse('$baseUrl/${note['_id']}/rename'),
        headers: {
          ..._headers(token),
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'title': newTitle,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to rename voice note: ${response.body}',
        );
      }

      _showMessage('Voice note renamed.');

      await _loadVoiceNotes();
    } catch (e) {
      _showMessage('Rename failed: $e');
    }
  }

  // Delete voice note
  Future<void> _deleteNote(
    Map<String, dynamic> note,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Voice Note?'),
          content: const Text(
            'Are you sure you want to delete this recording?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final token = await _getToken();

      final response = await http.delete(
        Uri.parse('$baseUrl/${note['_id']}'),
        headers: _headers(token),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Unable to delete voice note: ${response.body}',
        );
      }

      if (_playingId == note['_id']?.toString()) {
        await _player.stop();
        _playingId = null;
      }

      _showMessage('Voice note deleted.');

      await _loadVoiceNotes();
    } catch (e) {
      _showMessage('Delete failed: $e');
    }
  }

  // AI content section
  Widget _detailSection(
    String title,
    String content,
  ) {
    if (content.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Color(0xFF383344),
            ),
          ),
        ],
      ),
    );
  }

  // Snackbar message
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Format recording duration
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    final seconds = duration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    return '$minutes:$seconds';
  }

  // Format date
  String _formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // Recorder card
  Widget _buildRecorderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 76,
            width: 76,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isRecording
                  ? Icons.graphic_eq
                  : Icons.mic_none_rounded,
              color: primaryColor,
              size: 38,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            _isRecording
                ? (_isPaused
                    ? 'Recording Paused'
                    : 'Recording...')
                : 'Record Your Voice',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _isRecording
                ? _formatDuration(_recordingDuration)
                : 'Capture lectures, ideas and study notes.',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 22),

          if (_isUploading)
            const Column(
              children: [
                CircularProgressIndicator(
                  color: primaryColor,
                ),
                SizedBox(height: 12),
                Text(
                  'Uploading and processing your voice note...',
                  textAlign: TextAlign.center,
                ),
              ],
            )
          else if (!_isRecording)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _startRecording,
                icon: const Icon(
                  Icons.fiber_manual_record,
                ),
                label: const Text('Start Recording'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isPaused
                        ? _resumeRecording
                        : _pauseRecording,
                    icon: Icon(
                      _isPaused
                          ? Icons.play_arrow
                          : Icons.pause,
                    ),
                    label: Text(
                      _isPaused ? 'Resume' : 'Pause',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _stopRecording,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop & Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // Recording card with AI Answer, Summary and Transcript
  Widget _buildNoteCard(dynamic item) {
    if (item is! Map) {
      return const SizedBox.shrink();
    }

    final note = Map<String, dynamic>.from(item);

    final id = note['_id']?.toString() ?? '';

    final title =
        note['title']?.toString() ?? 'Untitled Voice Note';

    final duration = note['duration'] ?? 0;

    final status =
        note['status']?.toString() ?? 'completed';

    final isCurrent = _playingId == id;

    final answer =
        note['answer']?.toString() ?? '';

    final summary =
        note['summary']?.toString() ?? '';

    final transcript =
        note['transcript']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recording information
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.audio_file_rounded,
                  color: primaryColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatDate(note['createdAt'])} • ${duration}s',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Play recording',
                onPressed: () => _playRecording(note),
                icon: Icon(
                  isCurrent && _isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                  color: primaryColor,
                  size: 34,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Status and actions
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: status == 'completed'
                      ? Colors.green.withValues(alpha: 0.10)
                      : Colors.orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: status == 'completed'
                        ? Colors.green.shade700
                        : Colors.orange.shade800,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const Spacer(),

              IconButton(
                tooltip: 'Rename',
                onPressed: () => _renameNote(note),
                icon: const Icon(
                  Icons.edit_outlined,
                ),
              ),

              IconButton(
                tooltip: 'Delete',
                onPressed: () => _deleteNote(note),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ],
          ),

          // AI content directly below recording
          if (answer.isNotEmpty ||
              summary.isNotEmpty ||
              transcript.isNotEmpty) ...[
            const Divider(height: 25),

            _detailSection(
              'AI Answer',
              answer,
            ),

            _detailSection(
              'Summary',
              summary,
            ),

            _detailSection(
              'Transcript',
              transcript,
            ),
          ] else if (status == 'processing') ...[
            const Divider(height: 25),

            const Row(
              children: [
                SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: primaryColor,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Generating transcript and AI summary...',
                  ),
                ),
              ],
            ),
          ] else ...[
            const Divider(height: 25),

            Text(
              'AI content is not available for this recording.',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        title: const Text(
          'Voice Notes',
          style: TextStyle(
            color: Color(0xFF252033),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadVoiceNotes,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _loadVoiceNotes,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Recorder
            _buildRecorderCard(),

            const SizedBox(height: 25),

            // Recordings heading
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Recordings',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${_voiceNotes.length} notes',
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Loading
            if (_isLoading && _voiceNotes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: CircularProgressIndicator(
                    color: primaryColor,
                  ),
                ),
              )

            // Error
            else if (_errorMessage != null &&
                _voiceNotes.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _loadVoiceNotes,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              )

            // Empty state
            else if (_voiceNotes.isEmpty)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.mic_none_rounded,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No Voice Notes Yet',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Start recording to create your first voice note.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              )

            // Voice notes list
            else
              ..._voiceNotes.map(_buildNoteCard),
          ],
        ),
      ),
    );
  }
}
