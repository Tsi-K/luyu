import 'dart:io';

bool isWidgetTest() => Platform.environment['FLUTTER_TEST'] == 'true';
