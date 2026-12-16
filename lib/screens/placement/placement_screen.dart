
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../services/placement_service.dart';

class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  static const int aiQuestionCount = 20;
  static const Color primaryColor = Color(0xFF713CE0);
  static const Color backgroundColor = Color(0xFFF7F5FC);

  final List<Map<String, dynamic>> categories = [
    {'name': 'Aptitude', 'icon': Icons.calculate, 'color': Colors.blue},
    {'name': 'Logical Reasoning', 'icon': Icons.psychology, 'color': Colors.purple},
    {'name': 'English', 'icon': Icons.menu_book, 'color': Colors.orange},
    {'name': 'Computer Knowledge', 'icon': Icons.computer, 'color': Colors.green},
    {'name': 'General Knowledge', 'icon': Icons.public, 'color': Colors.red},
  ];

  final Map<String, List<Map<String, dynamic>>> questions = {
    'Aptitude': [
      {
        'question': 'What is 20% of 250?',
        'options': ['25', '40', '50', '60'],
        'answer': 2,
        'explanation': '20% of 250 = 20/100 × 250 = 50.',
      },
      {
        'question': 'What is the square of 12?',
        'options': ['124', '144', '132', '154'],
        'answer': 1,
        'explanation': '12 × 12 = 144.',
      },
      {
        'question': 'If 5 + 5 × 2 = ?',
        'options': ['20', '15', '10', '25'],
        'answer': 1,
        'explanation': 'Multiplication is done first: 5 + 10 = 15.',
      },
    ],
    'Logical Reasoning': [
      {
        'question': 'Find the next number: 2, 4, 6, 8, ?',
        'options': ['9', '10', '12', '14'],
        'answer': 1,
        'explanation': 'Each number increases by 2.',
      },
      {
        'question': 'Which one is different?',
        'options': ['Apple', 'Mango', 'Carrot', 'Banana'],
        'answer': 2,
        'explanation': 'Carrot is a vegetable; the others are fruits.',
      },
      {
        'question': 'Find the next number: 5, 10, 15, 20, ?',
        'options': ['22', '25', '30', '35'],
        'answer': 1,
        'explanation': 'Each number increases by 5.',
      },
    ],
    'English': [
      {
        'question': 'Choose the synonym of Happy.',
        'options': ['Sad', 'Angry', 'Joyful', 'Tired'],
        'answer': 2,
        'explanation': 'Joyful means feeling happiness.',
      },
      {
        'question': 'Choose the correct spelling.',
        'options': ['Beautifull', 'Beautiful', 'Beutiful', 'Butiful'],
        'answer': 1,
        'explanation': 'Beautiful is the correct spelling.',
      },
      {
        'question': 'What is the opposite of Strong?',
        'options': ['Powerful', 'Weak', 'Active', 'Brave'],
        'answer': 1,
        'explanation': 'Weak is the opposite of strong.',
      },
    ],
    'Computer Knowledge': [
      {
        'question': 'What does CPU stand for?',
        'options': [
          'Central Processing Unit',
          'Computer Personal Unit',
          'Central Program Utility',
          'Control Processing User',
        ],
        'answer': 0,
        'explanation': 'CPU stands for Central Processing Unit.',
      },
      {
        'question': 'Which language is used for Flutter?',
        'options': ['Java', 'Python', 'Dart', 'C'],
        'answer': 2,
        'explanation': 'Flutter applications are developed using Dart.',
      },
      {
        'question': 'Which one is an operating system?',
        'options': ['HTML', 'Windows', 'MySQL', 'Flutter'],
        'answer': 1,
        'explanation': 'Windows is an operating system.',
      },
    ],
    'General Knowledge': [
      {
        'question': 'What is the capital of India?',
        'options': ['Mumbai', 'Delhi', 'Chennai', 'Kolkata'],
        'answer': 1,
        'explanation': 'New Delhi is the capital of India.',
      },
      {
        'question': 'Which planet is known as the Red Planet?',
        'options': ['Earth', 'Venus', 'Mars', 'Jupiter'],
        'answer': 2,
        'explanation': 'Mars is called the Red Planet.',
      },
      {
        'question': 'How many days are there in a leap year?',
        'options': ['365', '366', '364', '360'],
        'answer': 1,
        'explanation': 'A leap year has 366 days.',
      },
    ],
  };

  String? selectedCategory;
  List<Map<String, dynamic>> activeQuestions = [];

  int currentQuestion = 0;
  int score = 0;
  int? selectedAnswer;

  bool answered = false;
  bool quizCompleted = false;
  bool isLoading = false;
  bool usingAIQuestions = false;
  bool isSavingResult = false;

  String? saveStatus;
  bool saveSuccessful = false;

  // Resume preparation
  Map<String, dynamic>? resumeAnalysis;
  List<Map<String, dynamic>> interviewQuestions = [];

  String? resumeFileName;
  bool isResumeLoading = false;
  bool isInterviewLoading = false;
  bool showInterviewQuestions = false;

  // ==========================================
  // RESET QUIZ STATE
  // ==========================================

  void resetQuizState() {
    currentQuestion = 0;
    score = 0;
    selectedAnswer = null;
    answered = false;
    quizCompleted = false;
    isSavingResult = false;
    saveStatus = null;
    saveSuccessful = false;
  }

  // ==========================================
  // CATEGORY QUIZ
  // ==========================================

  Future<void> startQuiz(
    String category, {
    bool useAI = true,
  }) async {
    if (!useAI) {
      setState(() {
        selectedCategory = category;
        activeQuestions =
            List<Map<String, dynamic>>.from(questions[category]!);
        resetQuizState();
        isLoading = false;
        usingAIQuestions = false;
      });
      return;
    }

    setState(() {
      selectedCategory = category;
      isLoading = true;
      activeQuestions = [];
      resetQuizState();
    });

    try {
      final generatedQuestions =
          await PlacementService.generateQuestions(
        category: category,
        count: aiQuestionCount,
      );

      if (!mounted) return;

      if (generatedQuestions.length != aiQuestionCount) {
        throw Exception('AI must generate exactly 20 questions.');
      }

      setState(() {
        activeQuestions = generatedQuestions;
        resetQuizState();
        isLoading = false;
        usingAIQuestions = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI questions unavailable. Starting sample quiz.',
          ),
        ),
      );

      startQuiz(category, useAI: false);
    }
  }

  // ==========================================
  // RESUME PDF UPLOAD AND ANALYSIS
  // FILE_PICKER V13 API
  // ==========================================

  Future<void> uploadAndAnalyzeResume() async {
    try {
      // New API: FilePicker.pickFile()
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (file == null) return;

      if (!file.name.toLowerCase().endsWith('.pdf')) {
        throw Exception('Please select a PDF file.');
      }

      // New API: lengthSync() / length()
      final int? fileLength =
          file.lengthSync() ?? await file.length();

      if (fileLength == null) {
        throw Exception('Unable to determine PDF file size.');
      }

      if (fileLength > 10 * 1024 * 1024) {
        throw Exception('Resume PDF must not exceed 10 MB.');
      }

      // New API: readAsBytes()
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Unable to read the selected PDF.');
      }

      if (bytes.length < 5 ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw Exception('Invalid PDF file.');
      }

      if (!mounted) return;

      setState(() {
        isResumeLoading = true;
        resumeAnalysis = null;
        interviewQuestions = [];
        resumeFileName = file.name;
      });

      final analysis = await PlacementService.analyzeResume(
        fileName: file.name,
        fileBytes: bytes,
      );

      if (!mounted) return;

      setState(() {
        resumeAnalysis = analysis;
        isResumeLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resume analyzed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isResumeLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Resume Analysis Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==========================================
  // RESUME-BASED MCQ QUIZ
  // ==========================================

  Future<void> startResumeQuiz() async {
    if (resumeAnalysis == null) return;

    setState(() {
      selectedCategory = 'Resume-Based';
      isLoading = true;
      activeQuestions = [];
      resetQuizState();
      showInterviewQuestions = false;
    });

    try {
      final generatedQuestions =
          await PlacementService.generateResumeQuestions(
        analysis: resumeAnalysis!,
      );

      if (!mounted) return;

      if (generatedQuestions.length != aiQuestionCount) {
        throw Exception('AI must generate exactly 20 questions.');
      }

      setState(() {
        activeQuestions = generatedQuestions;
        resetQuizState();
        isLoading = false;
        usingAIQuestions = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        selectedCategory = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Resume Quiz Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==========================================
  // RESUME INTERVIEW QUESTIONS
  // ==========================================

  Future<void> generateInterviewQuestions() async {
    if (resumeAnalysis == null) return;

    setState(() {
      isInterviewLoading = true;
      showInterviewQuestions = false;
    });

    try {
      final result =
          await PlacementService.generateResumeInterviewQuestions(
        analysis: resumeAnalysis!,
      );

      if (!mounted) return;

      setState(() {
        interviewQuestions = result;
        isInterviewLoading = false;
        showInterviewQuestions = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isInterviewLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Interview Generation Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==========================================
  // ANSWER CHECKING
  // ==========================================

  void checkAnswer() {
    if (selectedAnswer == null || answered) return;

    setState(() {
      answered = true;

      final int correctAnswer =
          activeQuestions[currentQuestion]['answer'] as int;

      if (selectedAnswer == correctAnswer) {
        score++;
      }
    });
  }

  void nextQuestion() {
    if (currentQuestion < activeQuestions.length - 1) {
      setState(() {
        currentQuestion++;
        selectedAnswer = null;
        answered = false;
      });
    } else {
      completeQuiz();
    }
  }

  // ==========================================
  // SAVE RESULT TO MONGODB
  // ==========================================

  Future<void> completeQuiz() async {
    if (quizCompleted || selectedCategory == null) return;

    setState(() {
      quizCompleted = true;
      isSavingResult = true;
      saveStatus = 'Saving your result to MongoDB...';
      saveSuccessful = false;
    });

    try {
      await PlacementService.saveQuizAttempt(
        category: selectedCategory!,
        score: score,
        totalQuestions: activeQuestions.length,
      );

      if (!mounted) return;

      setState(() {
        isSavingResult = false;
        saveSuccessful = true;
        saveStatus = 'Your quiz result was saved successfully!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSavingResult = false;
        saveSuccessful = false;
        saveStatus = 'Unable to save result. Please try again.';
      });
    }
  }

  Future<void> retrySaveResult() async {
    if (selectedCategory == null || activeQuestions.isEmpty) return;

    setState(() {
      isSavingResult = true;
      saveStatus = 'Retrying result save...';
    });

    try {
      await PlacementService.saveQuizAttempt(
        category: selectedCategory!,
        score: score,
        totalQuestions: activeQuestions.length,
      );

      if (!mounted) return;

      setState(() {
        isSavingResult = false;
        saveSuccessful = true;
        saveStatus = 'Your quiz result was saved successfully!';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSavingResult = false;
        saveSuccessful = false;
        saveStatus = 'Unable to save result. Please try again.';
      });
    }
  }

  // ==========================================
  // NAVIGATION
  // ==========================================

  void goHome() {
    setState(() {
      selectedCategory = null;
      activeQuestions = [];
      resetQuizState();
      isLoading = false;
      usingAIQuestions = false;
      showInterviewQuestions = false;
    });
  }

  // ==========================================
  // MAIN BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: isLoading
            ? buildLoading()
            : showInterviewQuestions
                ? buildInterviewQuestions()
                : selectedCategory == null
                    ? buildCategories()
                    : quizCompleted
                        ? buildResult()
                        : buildQuiz(),
      ),
    );
  }

  // ==========================================
  // LOADING SCREEN
  // ==========================================

  Widget buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: primaryColor),
          SizedBox(height: 20),
          Text(
            'AI is preparing your questions...',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Please wait a moment.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CATEGORY HOME SCREEN
  // ==========================================

  Widget buildCategories() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Placement Preparation',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Improve your skills and get ready for placements.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6938D5),
                  Color(0xFF9872F0),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Practice Makes Perfect!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Practice with AI-powered questions.',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.school,
                  size: 55,
                  color: Colors.white,
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Choose a Category',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          ...categories.map((category) {
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  backgroundColor:
                      (category['color'] as Color).withOpacity(0.12),
                  child: Icon(
                    category['icon'],
                    color: category['color'],
                  ),
                ),
                title: Text(
                  category['name'],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Generate 20 AI practice questions',
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 17,
                ),
                onTap: () => startQuiz(category['name']),
              ),
            );
          }),

          const SizedBox(height: 25),
          buildResumeCard(),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  // ==========================================
  // RESUME PREPARATION CARD
  // ==========================================

  Widget buildResumeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryColor.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                backgroundColor: Color(0xFFEDE5FF),
                child: Icon(
                  Icons.description,
                  color: primaryColor,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resume-Based Preparation',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Prepare using your own resume.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          const Text(
            'Upload your resume PDF. AI will analyze your skills, '
            'education and projects to prepare personalized questions.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed:
                  isResumeLoading ? null : uploadAndAnalyzeResume,
              icon: const Icon(Icons.upload_file),
              label: Text(
                isResumeLoading
                    ? 'Analyzing Resume...'
                    : resumeAnalysis == null
                        ? 'Upload Resume PDF'
                        : 'Upload Another Resume',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                padding: const EdgeInsets.all(14),
              ),
            ),
          ),

          if (isResumeLoading) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(color: primaryColor),
            const SizedBox(height: 8),
            const Text(
              'AI is analyzing your resume. Please wait...',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
          ],

          if (resumeAnalysis != null) ...[
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      resumeFileName ?? 'Resume analyzed',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            buildResumeAnalysis(),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: startResumeQuiz,
                icon: const Icon(Icons.quiz),
                label: const Text('Start 20 Resume-Based MCQs'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isInterviewLoading
                    ? null
                    : generateInterviewQuestions,
                icon: const Icon(Icons.record_voice_over),
                label: Text(
                  isInterviewLoading
                      ? 'Generating Interview Questions...'
                      : 'Generate 20 Interview Questions',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  padding: const EdgeInsets.all(15),
                ),
              ),
            ),

            if (isInterviewLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(color: primaryColor),
            ],
          ],

          const SizedBox(height: 12),

          const Text(
            'PDF only • Maximum 10 MB',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // RESUME ANALYSIS DISPLAY
  // ==========================================

  Widget buildResumeAnalysis() {
    final analysis = resumeAnalysis!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'AI Resume Analysis',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        if (analysis['name'] != null)
          buildAnalysisItem(
            'Name',
            analysis['name'].toString(),
            Icons.person,
          ),

        if (analysis['summary'] != null)
          buildAnalysisItem(
            'Summary',
            analysis['summary'].toString(),
            Icons.info_outline,
          ),

        buildAnalysisList('Skills', analysis['skills'], Icons.star),
        buildAnalysisList(
          'Technologies',
          analysis['technologies'],
          Icons.code,
        ),
        buildAnalysisList(
          'Education',
          analysis['education'],
          Icons.school,
        ),
        buildAnalysisList(
          'Projects',
          analysis['projects'],
          Icons.folder,
        ),
        buildAnalysisList(
          'Experience',
          analysis['experience'],
          Icons.work,
        ),
      ],
    );
  }

  Widget buildAnalysisItem(
    String title,
    String value,
    IconData icon,
  ) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value),
        ],
      ),
    );
  }

  Widget buildAnalysisList(
    String title,
    dynamic values,
    IconData icon,
  ) {
    if (values == null) return const SizedBox.shrink();

    final List<dynamic> items =
        values is List ? values : [values];

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map((item) {
            final String value = item is Map
                ? item.entries
                    .map((entry) => '${entry.key}: ${entry.value}')
                    .join('\n')
                : item.toString();

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(value)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ==========================================
  // INTERVIEW QUESTIONS SCREEN
  // ==========================================

  Widget buildInterviewQuestions() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    showInterviewQuestions = false;
                  });
                },
                icon: const Icon(Icons.arrow_back),
              ),
              const Expanded(
                child: Text(
                  'Resume Interview Preparation',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Chip(
                label: Text('${interviewQuestions.length} Questions'),
              ),
            ],
          ),
        ),

        const Divider(),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: interviewQuestions.length,
            itemBuilder: (context, index) {
              final item = interviewQuestions[index];

              final question =
                  item['question']?.toString() ?? '';

              final answer =
                  item['sampleAnswer']?.toString() ??
                  'Sample answer is not available.';

              final category =
                  item['category']?.toString() ?? 'Interview';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                primaryColor.withOpacity(0.12),
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              category,
                              style: const TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        question,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: backgroundColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sample Answer',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              answer,
                              style: const TextStyle(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ==========================================
  // INTERACTIVE QUIZ SCREEN
  // ==========================================

  Widget buildQuiz() {
    if (activeQuestions.isEmpty) {
      return const Center(
        child: Text('No questions available. Please try again.'),
      );
    }

    final question = activeQuestions[currentQuestion];
    final List<dynamic> options = question['options'];
    final int correctAnswer = question['answer'] as int;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: goHome,
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  selectedCategory!,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (usingAIQuestions)
                const Chip(
                  avatar: Icon(Icons.auto_awesome, size: 16),
                  label: Text('AI Generated'),
                ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            'Question ${currentQuestion + 1} of ${activeQuestions.length}',
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 10),

          LinearProgressIndicator(
            value: (currentQuestion + 1) / activeQuestions.length,
            color: primaryColor,
            backgroundColor: Colors.deepPurple.shade50,
          ),

          const SizedBox(height: 30),

          Text(
            question['question'].toString(),
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 25),

          Expanded(
            child: ListView.builder(
              itemCount: options.length,
              itemBuilder: (context, index) {
                final isSelected = selectedAnswer == index;
                final isCorrect = correctAnswer == index;

                Color background = Colors.white;
                Color border = Colors.grey.shade300;

                if (answered && isCorrect) {
                  background = Colors.green.shade50;
                  border = Colors.green;
                } else if (answered && isSelected && !isCorrect) {
                  background = Colors.red.shade50;
                  border = Colors.red;
                } else if (isSelected) {
                  background = Colors.deepPurple.shade50;
                  border = Colors.deepPurple;
                }

                return GestureDetector(
                  onTap: answered
                      ? null
                      : () {
                          setState(() {
                            selectedAnswer = index;
                          });
                        },
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            options[index].toString(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (answered && isCorrect)
                          const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                        if (answered && isSelected && !isCorrect)
                          const Icon(
                            Icons.cancel,
                            color: Colors.red,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          if (answered)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selectedAnswer == correctAnswer
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedAnswer == correctAnswer
                        ? 'Correct Answer! Great job.'
                        : 'Incorrect Answer.',
                    style: TextStyle(
                      color: selectedAnswer == correctAnswer
                          ? Colors.green.shade800
                          : Colors.deepOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Explanation: ${question['explanation'] ?? 'Review the correct answer.'}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: answered
                  ? nextQuestion
                  : selectedAnswer != null
                      ? checkAnswer
                      : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
              child: Text(
                answered
                    ? currentQuestion == activeQuestions.length - 1
                        ? 'View Result'
                        : 'Next Question'
                    : 'Check Answer',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // RESULT SCREEN
  // ==========================================

  Widget buildResult() {
    final total = activeQuestions.length;
    final percentage =
        total == 0 ? 0 : (score / total * 100).round();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events,
              size: 90,
              color: Colors.orange,
            ),

            const SizedBox(height: 20),

            const Text(
              'Quiz Completed!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              '$score / $total',
              style: const TextStyle(
                fontSize: 42,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              'Your Score: $percentage%',
              style: const TextStyle(fontSize: 18),
            ),

            const SizedBox(height: 15),

            Text(
              percentage >= 80
                  ? 'Excellent performance!'
                  : percentage >= 50
                      ? 'Good effort! Keep practicing.'
                      : 'Keep learning and try again.',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSavingResult
                    ? Colors.blue.shade50
                    : saveSuccessful
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSavingResult
                      ? Colors.blue
                      : saveSuccessful
                          ? Colors.green
                          : Colors.orange,
                ),
              ),
              child: Row(
                children: [
                  if (isSavingResult)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  else
                    Icon(
                      saveSuccessful
                          ? Icons.check_circle
                          : Icons.info_outline,
                      color: saveSuccessful
                          ? Colors.green
                          : Colors.orange,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      saveStatus ?? 'Preparing to save result...',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (!isSavingResult && !saveSuccessful)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton.icon(
                  onPressed: retrySaveResult,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry Save'),
                ),
              ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (selectedCategory == 'Resume-Based') {
                    startResumeQuiz();
                  } else {
                    startQuiz(
                      selectedCategory!,
                      useAI: true,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                ),
                child: const Text('Generate New Questions'),
              ),
            ),

            const SizedBox(height: 10),

            OutlinedButton(
              onPressed: goHome,
              child: const Text('Back to Categories'),
            ),
          ],
        ),
      ),
    );
  }
}
