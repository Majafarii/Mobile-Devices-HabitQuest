/// Stores all the information related to a user's habit.
class Habit {
  // Constructor with default values for optional fields.
  const Habit({
    required this.name,
    this.id,
    this.category = 'General',
    this.description = '',
    this.frequency = 'Daily',
    this.reminderTime,
    this.streak = 0,
    this.xpReward = 50,
    this.weeklyCompletions = const [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
  });

  final String? id;
  final String name;
  final String category;
  final String description;
  final String frequency;

  // A reminder is optional, so this field can be null.
  final String? reminderTime;

  final int streak;
  final int xpReward;

  // Tracks which days the habit was completed.
  // Index 0 represents Monday and index 6 represents Sunday.
  final List<bool> weeklyCompletions;

  // Creates a new Habit object with updated values.
  // If a value is not provided, the original value is kept.
  Habit copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    String? frequency,
    String? reminderTime,
    int? streak,
    int? xpReward,
    List<bool>? weeklyCompletions,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      frequency: frequency ?? this.frequency,
      reminderTime: reminderTime ?? this.reminderTime,
      streak: streak ?? this.streak,
      xpReward: xpReward ?? this.xpReward,
      weeklyCompletions: weeklyCompletions ?? this.weeklyCompletions,
    );
  }

  Map<String, dynamic> toMap() => toJson();

  // Converts the Habit object into a map of key-value pairs
  // so the data can be saved as JSON in local storage.
  Map<String, dynamic> toJson() => {
    'id': id ?? name,
    'name': name,
    'category': category,
    'description': description,
    'frequency': frequency,
    'reminderTime': reminderTime,
    'streak': streak,
    'xpReward': xpReward,
    'weeklyCompletions': weeklyCompletions,
  };

  factory Habit.fromMap(Map<String, dynamic> map) => Habit.fromJson(map);

  // Factory constructor used to create a Habit object
  // from previously saved data.
  factory Habit.fromJson(Map<String, dynamic> json) {
    // Converts the saved weekly completion values into a boolean list.
    final weekly = (json['weeklyCompletions'] as List<dynamic>? ?? const [])
        .map((value) => value == true)
        .toList();

    // Use default values when certain fields are missing.
    return Habit(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Untitled quest',
      category: json['category'] as String? ?? 'General',
      description: json['description'] as String? ?? '',
      frequency: json['frequency'] as String? ?? 'Daily',
      reminderTime: json['reminderTime'] as String?,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 50,

      // If the saved list does not have seven days,
      // start with a new list with all days incomplete.
      weeklyCompletions: weekly.length == 7
          ? weekly
          : List<bool>.filled(7, false),
    );
  }
}
