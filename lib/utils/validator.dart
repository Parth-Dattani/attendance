class Validator{

  static String? isName(val) {
    if (val.toString().trim().isEmpty) {
      return 'Please enter your name';
    }
    return null;
  }


}