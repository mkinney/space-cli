/// ANSI color escape codes for terminal output.
class Ansi {
  static const reset = '\x1B[0m';
  static const bold = '\x1B[1m';
  static const dim = '\x1B[2m';
  static const red = '\x1B[31m';
  static const green = '\x1B[32m';
  static const yellow = '\x1B[33m';
  static const blue = '\x1B[34m';
  static const cyan = '\x1B[36m';
  static const white = '\x1B[37m';
}

bool _colorEnabled = true;

void setColorEnabled({required bool enabled}) =>
    _colorEnabled = enabled;

String bold(String s) =>
    _colorEnabled ? '${Ansi.bold}$s${Ansi.reset}' : s;
String dim(String s) =>
    _colorEnabled ? '${Ansi.dim}$s${Ansi.reset}' : s;
String red(String s) =>
    _colorEnabled ? '${Ansi.red}$s${Ansi.reset}' : s;
String green(String s) =>
    _colorEnabled ? '${Ansi.green}$s${Ansi.reset}' : s;
String yellow(String s) =>
    _colorEnabled ? '${Ansi.yellow}$s${Ansi.reset}' : s;
String blue(String s) =>
    _colorEnabled ? '${Ansi.blue}$s${Ansi.reset}' : s;
String cyan(String s) =>
    _colorEnabled ? '${Ansi.cyan}$s${Ansi.reset}' : s;
