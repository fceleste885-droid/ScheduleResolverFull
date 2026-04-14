import 'dart:convert'; // Added for jsonEncode
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart'; // Ensure this is in pubspec.yaml
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {
  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final String _apiKey = 'YOUR_ACTUAL_API_KEY_HERE';

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apiKey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _apiKey);

      // Fixed the syntax for mapping tasks to JSON
      final tasksJson = jsonEncode(tasks.map((t) => t.toJson()).toList());

      final prompt = '''
          You are expert student scheduling assistant. The user has provided the following tasks for their day in JSON format:
          $tasksJson

          Please provide exactly 4 sections of markdown text:

          1. ### Detected Conflicts
          List any scheduling conflicts
          2. ### Ranked Tasks
          Rank which tasks need attention first
          3. ### Recommended Schedule
          Provide a revised daily timeline view adjusting the task time.
          4. ### Explanation
          Explain why this Recommendation was made.
     ''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        _currentAnalysis = _parseResponse(response.text!);
      }
    } catch (e) {
      _errorMessage = 'Failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fixed class name from SchedulingAnalysis to ScheduleAnalysis
  ScheduleAnalysis _parseResponse(String fullText) {
    String conflicts = "";
    String rankedTasks = "";
    String recommendedSchedule = "";
    String explanation = "";

    // Fixed variable name from fulltext to fullText
    final sections = fullText.split('###');

    for (var section in sections) {
      if (section.trim().startsWith('Detected Conflicts')) {
        conflicts = section.replaceFirst('Detected Conflicts', '').trim();
      } else if (section.trim().startsWith('Ranked Tasks')) {
        rankedTasks = section.replaceFirst('Ranked Tasks', '').trim();
      } else if (section.trim().startsWith('Recommended Schedule')) {
        recommendedSchedule = section.replaceFirst('Recommended Schedule', '').trim();
      } else if (section.trim().startsWith('Explanation')) {
        explanation = section.replaceFirst('Explanation', '').trim();
      }
    }

    return ScheduleAnalysis(
      conflicts: conflicts,
      rankedTasks: rankedTasks,
      recommendedSchedule: recommendedSchedule,
      explanation: explanation,
    );
  }
}