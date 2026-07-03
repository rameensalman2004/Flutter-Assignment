/// Represents the gender options available on the registration form.
enum Gender { male, female, other }

/// Adds a human-readable [label] to [Gender] for display in the UI,
/// keeping presentation concerns out of the enum's core definition.
extension GenderLabel on Gender {
  String get label {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.other:
        return 'Other';
    }
  }
}
