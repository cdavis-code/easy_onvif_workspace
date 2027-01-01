import 'package:xml/xml.dart';

abstract class XmlSerializable {
  void buildXml(XmlNodeBuilder builder, {String tag, String? namespace});
}
