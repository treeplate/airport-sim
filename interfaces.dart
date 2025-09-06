enum Direction { north, east, south, west }

enum PlanRequest { goToGate, takeOff }

class Plan {
  const Plan(this.direction, this.targetSpeed);
  final Direction direction;
  final int targetSpeed;
}

abstract class AirportInterface {
  // Call order:
  //  when flying: radioTower -> land -> taxiing
  //  when taxiing:
  //    radioGroundControl
  //    if fast enough to take off: takeOff -> flying
  //    otherwise: taxi -> taxiing
  Plan radioTower(PlaneInterface plane, PlanRequest plan);
  Plan radioGroundControl(PlaneInterface plane, PlanRequest plan);
  void land(PlaneInterface plane);
  void takeOff(PlaneInterface plane);
  void taxi(PlaneInterface plane);
  int get taxiingSpeedLimit;

  void acceptPeople(Set<PersonInterface> people);
}

typedef PlaneFactory = PlaneInterface Function(AirportInterface home, Direction startingDirection);

abstract class PersonInterface {
  String get name;
  void boardPlane(PlaneInterface plane);
  void deboardPlane();
  void boardAirport(AirportInterface plane);
  void deboardAirport();
}

abstract class PlaneInterface {
   String get name;
   int get speed;
   int get maxAcc;
   int get minLandSpeed;
   int get takeOffSpeed;
   Direction get direction;
   bool get flying;
   void board(List<PersonInterface> people);
   List<PersonInterface> deboard();
   static PlaneFactory create;
}