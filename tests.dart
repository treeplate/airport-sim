//Plane tests
import 'dart:io';
import 'planes.dart';
import 'airports.dart';
import 'people.dart';
import 'interfaces.dart';

void tests() {
  airfieldTests();
  interestingTest();
  print('All tests passed.');
}

void airfieldTests() {
  String data = File('simple.airport').readAsStringSync();
  Airport airport = Airport.parse(data);
}

void interestingTest() {
  String data = File('simple.airport').readAsStringSync();
  Airport airport = Airport.parse(data);
  airport.acceptPeople({Person("HelloWorld"), Person("PotatoPie"), Person("CatDogBunny")});
  Plane plane = airport.createPlane();
  Plane p2 = airport.createPlane();
  plane.name = "SimplePlane";
  p2.name = "OtherSimplePlane";
  //print(plane.airport);
  //print(airport.describe(highlights: {p2}));
  p2.takeOff();
  plane.takeOff();
  plane.landAt(airport);
  p2.landAt(airport);
  //print(airport.debugManifest());
  //print(airport.describe(highlights: {plane}));
}

void makesure(bool condition, String message) {
  if (!condition) {
    throw message;
  }
}
