import 'planes.dart';
import 'interfaces.dart';
import 'tests.dart';
import 'people.dart';
import 'dart:io';
import 'airports.dart';
void main() {
  PlaneInterface.create = (AirportInterface home, Direction startingDirection) => Plane.create(home, startingDirection);
  tests();
  Plane.reset();
  
  Person passenger = Person("Bob");
  Map<String, Airport> airports = {"AIR-1": Airport.parse(File('air1').readAsStringSync()),"AIR-2": Airport.parse(File('air2')           .readAsStringSync()),"AIR-3": Airport.parse(File('air3')           .readAsStringSync())};
  airports["AIR-2"].acceptPeople({passenger});
  passenger.boardAirport(airports["AIR-2"]);
  print("AIR-VENTURES");
  print("============");
  Plane plane = null;
  Airport airport = null;
  while(passenger.airport != airports["AIR-3"]) {
    print("Choose airport out of AIR-1, AIR-2, and AIR-3.");
    airport = airports[stdin.readLineSync()];
    while (plane == null) {
      print("A: Choose plane or B: create one.");
      plane = stdin.readLineSync() == "A" ? (){print("Choose plane"); return Plane(stdin.readLineSync());}() : airport.createPlane();
    }
    print(airport.describe(highlights: {plane}));
    print("Bring Bob from ${passenger.airport ?? passenger.plane} to ${airports["AIR-3"]}");
    print("A: land $plane on $airport and take people there or B: fly $plane to the sky.");
    stdin.readLineSync() == "A" ? plane.landAt(airport) : plane.takeOff();
  }
  print("YOU WIN!");
  //print(Airport.parse(File("air1").readAsStringSync()).describe());
}

