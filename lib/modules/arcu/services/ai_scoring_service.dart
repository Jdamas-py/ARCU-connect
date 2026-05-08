import 'dart:math';

/// AI-Assisted Scoring Service
/// Provides intelligent scoring and recommendations for applicant evaluation
class AIScoringService {
  // Scoring criteria weights for each club type
  static const Map<String, Map<String, double>> clubCriteria = {
    'LGDC': {
      'rhythm': 0.25,
      'technique': 0.25,
      'energy': 0.25,
      'coordination': 0.25,
    },
    'Fashion Icon': {
      'posture': 0.30,
      'confidence': 0.25,
      'presentation': 0.25,
      'impression': 0.20,
    },
    'G-Cleff': {
      'pitch': 0.30,
      'tone': 0.25,
      'range': 0.20,
      'expression': 0.25,
    },
    'Himig Malaya': {
      'pitch': 0.30,
      'timing': 0.25,
      'tone': 0.25,
      'expression': 0.20,
    },
  };

  /// Calculate total score based on individual criterion scores
  static double calculateTotalScore(Map<String, double> scores, String clubType) {
    final criteria = clubCriteria[clubType];
    if (criteria == null) return 0.0;

    double total = 0.0;
    scores.forEach((criterion, score) {
      final weight = criteria[criterion] ?? 0.0;
      // Each score is 0-25, multiply by weight to get weighted contribution
      // Then multiply by 4 to scale to 100 (since 25 * 4 = 100)
      total += (score / 25) * weight * 100;
    });

    return total.clamp(0.0, 100.0);
  }

  /// Generate AI recommendation based on total score
  static String getRecommendation(double totalScore) {
    if (totalScore >= 85) {
      return 'Highly Recommended';
    } else if (totalScore >= 70) {
      return 'Recommended';
    } else if (totalScore >= 55) {
      return 'Conditionally Recommended';
    } else if (totalScore >= 40) {
      return 'For Consideration';
    } else {
      return 'Not Recommended';
    }
  }

  /// Analyze strengths and weaknesses
  static Map<String, dynamic> analyzePerformance(
    Map<String, double> scores,
    String clubType,
  ) {
    final criteria = clubCriteria[clubType];
    if (criteria == null) {
      return {
        'strengths': [],
        'weaknesses': [],
        'suggestions': [],
      };
    }

    List<String> strengths = [];
    List<String> weaknesses = [];
    List<String> suggestions = [];

    scores.forEach((criterion, score) {
      if (score >= 20) {
        strengths.add(_getCriterionLabel(criterion, clubType));
      } else if (score < 15) {
        weaknesses.add(_getCriterionLabel(criterion, clubType));
        suggestions.add(_getSuggestion(criterion, clubType));
      }
    });

    return {
      'strengths': strengths,
      'weaknesses': weaknesses,
      'suggestions': suggestions,
    };
  }

  /// Calculate confidence score (0-1) based on score consistency
  static double calculateConfidence(Map<String, double> scores) {
    if (scores.isEmpty) return 0.0;

    final values = scores.values.toList();
    final mean = values.reduce((a, b) => a + b) / values.length;
    
    // Calculate standard deviation
    double variance = 0.0;
    for (var value in values) {
      variance += pow(value - mean, 2);
    }
    variance /= values.length;
    final stdDev = sqrt(variance);

    // Lower standard deviation = higher confidence
    // Normalize to 0-1 range
    final confidence = 1 - (stdDev / 25); // 25 is max possible std dev
    return confidence.clamp(0.0, 1.0);
  }

  /// Compare applicant with others in the same club
  static Map<String, dynamic> compareWithOthers(
    double applicantScore,
    List<double> otherScores,
  ) {
    if (otherScores.isEmpty) {
      return {
        'percentile': 100.0,
        'rank': 1,
        'total': 1,
        'aboveAverage': true,
      };
    }

    final allScores = [...otherScores, applicantScore]..sort();
    final rank = allScores.length - allScores.indexOf(applicantScore);
    final percentile = (rank / allScores.length) * 100;
    
    final average = otherScores.reduce((a, b) => a + b) / otherScores.length;
    final aboveAverage = applicantScore >= average;

    return {
      'percentile': percentile.roundToDouble(),
      'rank': rank,
      'total': allScores.length,
      'aboveAverage': aboveAverage,
      'average': average.roundToDouble(),
    };
  }

  /// Get criterion label for display
  static String _getCriterionLabel(String criterion, String clubType) {
    final labels = {
      'LGDC': {
        'rhythm': 'Rhythm & Timing',
        'technique': 'Dance Technique',
        'energy': 'Energy & Expression',
        'coordination': 'Body Coordination',
      },
      'Fashion Icon': {
        'posture': 'Posture & Walk',
        'confidence': 'Confidence & Presence',
        'presentation': 'Overall Presentation',
        'impression': 'First Impression',
      },
      'G-Cleff': {
        'pitch': 'Pitch Accuracy',
        'tone': 'Tone Quality',
        'range': 'Vocal Range',
        'expression': 'Emotional Expression',
      },
      'Himig Malaya': {
        'pitch': 'Pitch Accuracy',
        'timing': 'Timing & Rhythm',
        'tone': 'Tone Quality',
        'expression': 'Musical Expression',
      },
    };

    return labels[clubType]?[criterion] ?? criterion;
  }

  /// Get improvement suggestion for criterion
  static String _getSuggestion(String criterion, String clubType) {
    final suggestions = {
      'LGDC': {
        'rhythm': 'Practice with metronome to improve timing',
        'technique': 'Focus on proper form and execution',
        'energy': 'Work on stage presence and facial expressions',
        'coordination': 'Practice body isolation exercises',
      },
      'Fashion Icon': {
        'posture': 'Practice walking with books on head',
        'confidence': 'Work on eye contact and stage presence',
        'presentation': 'Study professional runway techniques',
        'impression': 'Focus on first 10 seconds of performance',
      },
      'G-Cleff': {
        'pitch': 'Practice scales and pitch matching exercises',
        'tone': 'Work on breath support and resonance',
        'range': 'Gradually expand vocal range with exercises',
        'expression': 'Connect emotionally with the lyrics',
      },
      'Himig Malaya': {
        'pitch': 'Use tuning apps for pitch training',
        'timing': 'Practice with backing tracks',
        'tone': 'Focus on proper breathing technique',
        'expression': 'Study the song\'s meaning and context',
      },
    };

    return suggestions[clubType]?[criterion] ?? 'Continue practicing';
  }

  /// Get scoring criteria for a club type
  static List<Map<String, dynamic>> getCriteriaForClub(String clubType) {
    final criteria = clubCriteria[clubType];
    if (criteria == null) return [];

    return criteria.entries.map((entry) {
      return {
        'key': entry.key,
        'label': _getCriterionLabel(entry.key, clubType),
        'weight': entry.value,
        'maxScore': 25.0,
      };
    }).toList();
  }

  /// Validate scores
  static bool validateScores(Map<String, double> scores) {
    return scores.values.every((score) => score >= 0 && score <= 25);
  }

  /// Generate detailed report
  static Map<String, dynamic> generateReport(
    Map<String, double> scores,
    String clubType,
    List<double> otherScores,
  ) {
    final totalScore = calculateTotalScore(scores, clubType);
    final recommendation = getRecommendation(totalScore);
    final analysis = analyzePerformance(scores, clubType);
    final confidence = calculateConfidence(scores);
    final comparison = compareWithOthers(totalScore, otherScores);

    return {
      'totalScore': totalScore.roundToDouble(),
      'recommendation': recommendation,
      'confidence': confidence,
      'strengths': analysis['strengths'],
      'weaknesses': analysis['weaknesses'],
      'suggestions': analysis['suggestions'],
      'percentile': comparison['percentile'],
      'rank': comparison['rank'],
      'total': comparison['total'],
      'aboveAverage': comparison['aboveAverage'],
      'average': comparison['average'],
    };
  }
}
