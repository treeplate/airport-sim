//Plane logic

import 'interfaces.dart';
import 'dart:math' show min, max;

class Plane implements PlaneInterface {
  final int id;
  String _name;
  bool get flying => airport == null;
  int _speed = 0;
  List<PersonInterface> _people = [];
  List<PersonInterface> get people => _people.toList();
  int get takeOffSpeed => 2;
  static const maxAccel = 10;
  int get maxAcc => maxAccel;
  int get speed => _speed;
  int get minLandSpeed => 2;
  Direction _dir;
  Direction get dir => _dir;
  Direction get direction => dir;
  AirportInterface _airport;
  static int _planes = 0;
  static int get planes => _planes;
  Plane.create(this._airport, this._dir) : id = planes + 1 {
    _planes++;
    _name = "FFP-$id";
    _names[name] = this;
  }
  void board(List<PersonInterface> people) {
    for (PersonInterface person in people) {
      person.boardPlane(this);
      person.deboardAirport();
    }
    _people += people;
  }
  List<PersonInterface> deboard() {
    List<PersonInterface> people = _people;
    for (PersonInterface person in people) {
      person.deboardPlane();
      person.boardAirport(airport);
    }
    _people = [];
    return people;
  }
  void landAt(AirportInterface to) {
    if (airport == null) {
      Plan plan = to.radioTower(this, PlanRequest.goToGate);
      while (dir != plan.direction) {
        turn();
      }
      while (speed != plan.targetSpeed) {
        if(plan.targetSpeed < minLandSpeed) {
          throw Exception("$this to $to: Cannot land at lower than $minLandSpeed speed");
        }
        //print("$this speed += ${min(maxAcc, max(plan.targetSpeed - speed, 0))}\n$this speed += ${max(-maxAcc, min(plan.targetSpeed - speed, 0))};");
        _speed += min(maxAcc, max(plan.targetSpeed - speed, 0));
        _speed += max(-maxAcc, min(plan.targetSpeed - speed, 0));
        plan = to.radioTower(this, PlanRequest.goToGate);
        while (dir != plan.direction) {
          turn();
        }
      }
      _airport = to;
      airport.land(this);
      plan = airport.radioGroundControl(this, PlanRequest.goToGate);
      //print("$this going ${plan.direction}");
      while (dir != plan.direction) {
        turn();
      }
      while (0 != plan.targetSpeed) {
        if(plan.targetSpeed < 0) {
          throw Exception("$this to $airport: Cannot go to gate at negative speed");
        }
        //print("$this going at speed $speed");
        //print((airport as dynamic).describe(highlights: {this}));
        airport.taxi(this);
        //print("$this taxied");
        //print("$this speed += ${min(maxAcc, max(plan.targetSpeed - speed, 0))}\n$this speed += ${max(-maxAcc, min(plan.targetSpeed - speed, 0))};");
        _speed += min(maxAcc, max(plan.targetSpeed - speed, 0));
        _speed += max(-maxAcc, min(plan.targetSpeed - speed, 0));
        plan = airport.radioGroundControl(this, PlanRequest.goToGate);
        while (dir != plan.direction) {
          turn();
        }
      }
    } else {
      throw Exception("$this tried to land at $to while at $airport");
    }
  }
  void turn() {
    switch(dir) {
      case Direction.north:
        _dir = Direction.east;
        break;
      case Direction.east:
        _dir = Direction.south;
        break; 
      case Direction.south:
        _dir = Direction.west;
        break; 
      case Direction.west:
        _dir = Direction.north;
        break; 
    }
  }
  void takeOff() {
    if(airport != null) {
      Plan plan = airport.radioGroundControl(this, PlanRequest.takeOff);
      while(dir != plan.direction) {
        turn();
      }
      while(speed != takeOffSpeed) {
        if(plan.targetSpeed < 1) {
          throw Exception("$this to $airport: Cannot take off at 0 or negative speed");
        }
        _speed += min(maxAcc, max(plan.targetSpeed - speed, 0));
        _speed += max(-maxAcc, min(plan.targetSpeed - speed, 0));
        //print("$this going at speed $speed");
        //print((airport as dynamic).describe(highlights: {this}));
        airport.taxi(this);
        plan = airport.radioGroundControl(this, PlanRequest.takeOff);
        while(dir != plan.direction) {
          turn();
        }   
      }
      airport.takeOff(this);
      _airport = null;
    }
  }
  AirportInterface get airport => _airport;
  set name(String to) {
    _name = to;
    _names[to] = this;
  }
  static void reset() {
    _names = {};
    _planes = 0;
  }
  String get officialName => "FFP-$id";
  factory Plane(String name) {
    return _names[name];
  }
  static Map<String, Plane> _names = {};
  String get name => _name;
  String toString() {
    return "$name";
  }
}