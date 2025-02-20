class Validator{

  static String? isName(val) {
    if (val.toString().trim().isEmpty || val) {
      return 'Please enter your name';
    }
    return null;
  }

  static String? isphone(val) {
    if (val.toString().trim().isEmpty || val) {
      return 'Please enter your phnoe';
    }
    return null;
  }

  static String? isEmail(val) {
    if (val.toString().trim().isEmpty || val == null) {
      return 'Please enter your name';
    }
    return null;
  }

  static String? isPassword(value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    } else if (value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    return null;
  }

}