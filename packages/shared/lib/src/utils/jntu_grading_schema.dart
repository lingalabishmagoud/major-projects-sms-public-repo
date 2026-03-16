// JNTU Grading Schema Utility
// Supports R22 and R18 regulations for JNTUH B.Tech programs.

/// Represents one sub-component of an exam (e.g., "Part-A", "Write-up")
class JNTUComponent {
  final String key;       // machine-readable key, e.g. 'part_a'
  final String label;     // display label, e.g. 'Part-A (Objective/Quiz)'
  final double maxMarks;  // maximum marks for this component

  const JNTUComponent({
    required this.key,
    required this.label,
    required this.maxMarks,
  });
}

/// Defines one exam type's full structure
class JNTUExamSchema {
  final String key;            // 'mid', 'internal_lab', 'external_lab', 'semester'
  final String displayName;    // 'Mid Examination', 'Internal Lab Exam', etc.
  final String regulation;     // 'R22' or 'R18'
  final double totalMarks;
  final List<JNTUComponent> components;
  // Pass criteria
  final double minPassPercentage; // min % to pass (40%)
  // For SEE, there's also a separate min SEE %
  final double? minSeePercentage; // 35% for SEE components

  const JNTUExamSchema({
    required this.key,
    required this.displayName,
    required this.regulation,
    required this.totalMarks,
    required this.components,
    this.minPassPercentage = 40.0,
    this.minSeePercentage,
  });
}

class JNTUGradingSchema {
  // ─────────────────── R22 SCHEMAS ───────────────────

  static const JNTUExamSchema r22Mid = JNTUExamSchema(
    key: 'mid',
    displayName: 'Mid Examination',
    regulation: 'R22',
    totalMarks: 30,
    components: [
      JNTUComponent(key: 'part_a', label: 'Part-A (Objective/Quiz)', maxMarks: 10),
      JNTUComponent(key: 'part_b', label: 'Part-B (Descriptive)', maxMarks: 20),
    ],
    minPassPercentage: 40.0,
  );

  static const JNTUExamSchema r22InternalLab = JNTUExamSchema(
    key: 'internal_lab',
    displayName: 'Internal Lab Exam',
    regulation: 'R22',
    totalMarks: 40,
    components: [
      JNTUComponent(key: 'day_work', label: 'Day-to-Day Work / Write-up', maxMarks: 10),
      JNTUComponent(key: 'viva', label: 'Viva-voce / App Dev / Poster', maxMarks: 10),
      JNTUComponent(key: 'internal_exam', label: 'Internal Practical Examination', maxMarks: 10),
      JNTUComponent(key: 'lab_project', label: 'Lab Project / Prototype', maxMarks: 10),
    ],
    minPassPercentage: 40.0,
  );

  static const JNTUExamSchema r22ExternalLab = JNTUExamSchema(
    key: 'external_lab',
    displayName: 'External Lab Examination',
    regulation: 'R22',
    totalMarks: 60,
    components: [
      JNTUComponent(key: 'write_up', label: 'Write-up', maxMarks: 10),
      JNTUComponent(key: 'experiment', label: 'Experiment / Program Execution', maxMarks: 15),
      JNTUComponent(key: 'results', label: 'Evaluation of Results', maxMarks: 15),
      JNTUComponent(key: 'presentation', label: 'Presentation on Another Experiment', maxMarks: 10),
      JNTUComponent(key: 'viva', label: 'Viva-voce', maxMarks: 10),
    ],
    minPassPercentage: 40.0,
    minSeePercentage: 35.0,
  );

  static const JNTUExamSchema r22Semester = JNTUExamSchema(
    key: 'semester',
    displayName: 'Semester End Examination (SEE)',
    regulation: 'R22',
    totalMarks: 60,
    components: [
      JNTUComponent(key: 'part_a', label: 'Part-A (Compulsory - All Units)', maxMarks: 10),
      JNTUComponent(key: 'part_b', label: 'Part-B (5 x 10 marks, Either/Or)', maxMarks: 50),
    ],
    minPassPercentage: 40.0,
    minSeePercentage: 35.0,
  );

  // ─────────────────── R18 SCHEMAS ───────────────────

  static const JNTUExamSchema r18Mid = JNTUExamSchema(
    key: 'mid',
    displayName: 'Mid Examination',
    regulation: 'R18',
    totalMarks: 25,
    components: [
      JNTUComponent(key: 'part_a', label: 'Part-A (Short Questions)', maxMarks: 10),
      JNTUComponent(key: 'part_b', label: 'Part-B (Descriptive)', maxMarks: 15),
    ],
    minPassPercentage: 40.0,
  );

  static const JNTUExamSchema r18InternalLab = JNTUExamSchema(
    key: 'internal_lab',
    displayName: 'Internal Lab Exam',
    regulation: 'R18',
    totalMarks: 30,
    components: [
      JNTUComponent(key: 'day_work', label: 'Day-to-Day Work / Write-up', maxMarks: 20),
      JNTUComponent(key: 'internal_exam', label: 'Internal Practical Examination', maxMarks: 10),
    ],
    minPassPercentage: 40.0,
  );

  static const JNTUExamSchema r18ExternalLab = JNTUExamSchema(
    key: 'external_lab',
    displayName: 'External Lab Examination',
    regulation: 'R18',
    totalMarks: 70,
    components: [
      JNTUComponent(key: 'write_up', label: 'Write-up', maxMarks: 10),
      JNTUComponent(key: 'experiment', label: 'Experiment / Program Execution', maxMarks: 15),
      JNTUComponent(key: 'results', label: 'Evaluation of Results', maxMarks: 15),
      JNTUComponent(key: 'presentation', label: 'Presentation on Another Experiment', maxMarks: 15),
      JNTUComponent(key: 'viva', label: 'Viva-voce', maxMarks: 15),
    ],
    minPassPercentage: 40.0,
    minSeePercentage: 35.0,
  );

  static const JNTUExamSchema r18Semester = JNTUExamSchema(
    key: 'semester',
    displayName: 'Semester End Examination (SEE)',
    regulation: 'R18',
    totalMarks: 75,
    components: [
      JNTUComponent(key: 'part_a', label: 'Part-A (10 Sub-Questions, All Compulsory)', maxMarks: 25),
      JNTUComponent(key: 'part_b', label: 'Part-B (5 Questions with Internal Choice)', maxMarks: 50),
    ],
    minPassPercentage: 40.0,
    minSeePercentage: 35.0,
  );

  /// All available schemas
  static const List<JNTUExamSchema> allSchemas = [
    r22Mid, r22InternalLab, r22ExternalLab, r22Semester,
    r18Mid, r18InternalLab, r18ExternalLab, r18Semester,
  ];

  /// Get schema by regulation and exam type key
  static JNTUExamSchema? getSchema(String regulation, String examTypeKey) {
    try {
      return allSchemas.firstWhere(
        (s) => s.regulation == regulation && s.key == examTypeKey,
      );
    } catch (_) {
      return null;
    }
  }

  /// Get schemas for a specific regulation
  static List<JNTUExamSchema> schemasForRegulation(String regulation) {
    return allSchemas.where((s) => s.regulation == regulation).toList();
  }

  // ─────────────────── GRADE CALCULATION ───────────────────

  /// Calculate JNTU letter grade from percentage (10-point absolue scale)
  static String calculateGrade(double percentage) {
    if (percentage >= 90) return 'O';
    if (percentage >= 80) return 'A+';
    if (percentage >= 70) return 'A';
    if (percentage >= 60) return 'B+';
    if (percentage >= 55) return 'B';
    if (percentage >= 50) return 'C';
    if (percentage >= 40) return 'P';
    return 'F';
  }

  /// Get grade points (for CGPA calculation)
  static double gradePoints(String grade) {
    switch (grade) {
      case 'O': return 10;
      case 'A+': return 9;
      case 'A': return 8;
      case 'B+': return 7;
      case 'B': return 6;
      case 'C': return 5;
      case 'P': return 4;
      default: return 0;
    }
  }

  /// Full descriptive name for a grade
  static String gradeDescription(String grade) {
    switch (grade) {
      case 'O': return 'Outstanding';
      case 'A+': return 'Excellent';
      case 'A': return 'Very Good';
      case 'B+': return 'Good';
      case 'B': return 'Above Average';
      case 'C': return 'Average';
      case 'P': return 'Pass';
      case 'F': return 'Fail';
      default: return 'Absent';
    }
  }

  /// Check if a given SEE score is a pass (must be ≥ 35%)
  static bool passedSEE(double score, double maxMarks) {
    if (maxMarks == 0) return false;
    return (score / maxMarks) * 100 >= 35.0;
  }

  /// Check overall pass (must be ≥ 40%)
  static bool passedOverall(double totalScore, double totalMax) {
    if (totalMax == 0) return false;
    return (totalScore / totalMax) * 100 >= 40.0;
  }

  /// Available regulations
  static const List<String> regulations = ['R22', 'R18'];

  /// Exam type keys (human-readable)
  static const Map<String, String> examTypeLabels = {
    'mid': 'Mid Examination',
    'internal_lab': 'Internal Lab Exam',
    'external_lab': 'External Lab Examination',
    'semester': 'Semester End Examination (SEE)',
  };
}
