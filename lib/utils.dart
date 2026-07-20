import 'package:analyzer/dart/element/element.dart';

/// 收集所有 import 檔案中，語法預期允許帶有註解的【全部 Element2】
List<Element> getAllElement(LibraryElement library) {
  final List<Element> allElement = [];

  // 全域元素
  allElement.addAll(library.children);

  // 容器元素
  final containerElements = [
    ...library.classes,
    ...library.enums,
    ...library.mixins,
    ...library.extensions,
    ...library.extensionTypes,
  ];
  for (final node in containerElements) {
    allElement.add(node);
    allElement.addAll(node.children);
  }

  return allElement;
}
