/// Stores the information for a registered HabitQuest user.
/// A salted password hash is stored instead of the actual password.
class UserAccount {
  // Constructor used to initialize the user's account information.
  const UserAccount({
    required this.username,
    required this.displayName,
    required this.email,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  // The username is used for signing in and identifying saved user data.
  final String username;
  final String displayName;
  final String email;

  // Used to verify the user's password when signing in.
  final String passwordHash;
  final String salt;

  // Keeps track of when the account was created.
  final DateTime createdAt;

  // Converts the UserAccount object into a map of key-value pairs
  // so the account information can be saved as JSON.
  Map<String, dynamic> toJson() => {
    'username': username,
    'displayName': displayName,
    'email': email,
    'passwordHash': passwordHash,
    'salt': salt,
    'createdAt': createdAt.toIso8601String(),
  };

  // Factory constructor that creates a UserAccount object
  // using information loaded from local storage.
  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      username: json['username'] as String,

      // Use the username if a display name was not saved.
      displayName: json['displayName'] as String? ?? json['username'] as String,
      email: json['email'] as String? ?? '',
      passwordHash: json['passwordHash'] as String,
      salt: json['salt'] as String,

      // Convert the saved date string back into a DateTime object.
      // Use the current date if the saved date is missing or invalid.
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
