import 'interfaces.dart';
class Person implements PersonInterface{
  Person(this.name);
  final String name;
  AirportInterface _airport;
  AirportInterface get airport => _airport;
  PlaneInterface _plane;
  PlaneInterface get plane => _plane;
  void boardPlane(PlaneInterface plane) => _plane = plane;
  void deboardPlane() => _plane = null;
  void boardAirport(AirportInterface plane) => _airport = plane;
  void deboardAirport() => _airport = null;
  String toString() => "$name";
}