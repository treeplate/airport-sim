import 'dart:math' as math;

import 'interfaces.dart';
import 'dart:collection';

class RadioException implements Exception {
  RadioException(this.message);
  final String message;
  String toString() => message;
}

class PlaneException implements Exception {
  PlaneException(this.message, { this.planeDamaged = false });
  final String message;
  final bool planeDamaged;
  String toString() => message;
}

class FactoryException implements Exception {
  FactoryException(this.message);
  final String message;
  String toString() => message;
}

class Airport implements AirportInterface {
  Airport._(this._airfield);

  factory Airport.parse(String data) {
    return Airport._(_Airfield.parse(data));
  }

  final _Airfield _airfield;

  String get name => _airfield.name;

  Plan radioTower(PlaneInterface plane, PlanRequest plan) {
    //print('$name tower logs: received request $plan from ${plane.name}.');
    if (plane.flying) {
      switch (plan) {
        case PlanRequest.goToGate:
          final _Runway runway = _airfield.selectRunwayForLanding(plane);
          if (runway == null)
            throw RadioException('$name radio tower to ${plane.name}: there is no suitable available runway at this time, please divert to another airport.');
          final Direction direction = runway.idealLandingDirection;
          final int length = runway.lengths[direction];
          final int targetSpeed = plane.minLandSpeed;
          //print('$name tower to ${plane.name}: travel $direction at speed $targetSpeed to land on runway length $length.');
          return Plan(direction, targetSpeed);
          break;
        case PlanRequest.takeOff:
          throw RadioException('$name radio tower to ${plane.name}: you are already flying and cannot take off again until you have landed.');
          break;
      }
    } else {
      if (_airfield.have(plane)) {
        throw RadioException('$name radio tower to ${plane.name}: contact $name ground control for on-ground operations.');
      } else {
        throw RadioException('$name radio tower to ${plane.name}: you are not flying and not at our airport, please contact your own airport for instructions.');
      }
    }
  }

  Plan radioGroundControl(PlaneInterface plane, PlanRequest plan) {
    //print('$name ground control logs: received request $plan from ${plane.name}.');
    if (plane.flying)
      throw RadioException('$name ground control to ${plane.name}: contact $name tower for landing clearance.');
    if (!_airfield.have(plane))
      throw RadioException('$name ground control to ${plane.name}: you are not at our airport, please contact your own airport for instructions.');
    _AirfieldSegment target;
    int targetSpeed;
    switch (plan) {
      case PlanRequest.goToGate:
        target = _airfield.selectGate(plane);
        targetSpeed = taxiingSpeedLimit;
        break;
      case PlanRequest.takeOff:
        target = _airfield.selectRunwayForTakeOff(plane);
        targetSpeed = plane.takeOffSpeed;
        break;
    }
    if (target == null)
      throw RadioException('$name ground control to ${plane.name}: we are confused, please hold.');
    if (_airfield.planeAt(plane, target) && target is _Gate) {
      targetSpeed = 0;
    }
    Direction direction = _airfield.pathFind(plane, target);
    if (target is! _Runway || !_airfield.hasStraightLineTo(plane, target, direction))
       targetSpeed = math.min(targetSpeed, taxiingSpeedLimit);
    //print('$name ground control to ${plane.name}: travel $direction at speed $targetSpeed (heading to $target)');
    return Plan(direction, targetSpeed);
  }

  void land(PlaneInterface plane) {
    final _Runway runway = _airfield.selectRunwayForLanding(plane);
    if (runway == null)
      throw PlaneException('${plane.name} crashes at $name (tried to land with no suitable runway)', planeDamaged: true);
    _airfield.landAt(plane, runway);
  }

  void takeOff(PlaneInterface plane) {
    _airfield.takeOff(plane);
  }

  void taxi(PlaneInterface plane) {
    _airfield.taxi(plane);
  }

  void acceptPeople(Set<PersonInterface> people) {
    _airfield.distributePeople(people);
  }

  int get taxiingSpeedLimit => _airfield.taxiingSpeedLimit;

  PlaneInterface createPlane() {
    if (_airfield._factories.isEmpty)
      throw FactoryException('${name} airport does not have any manufacturing facilities.');
    List<_Factory> factories = _airfield._factories.where(_AirfieldSegment.isEmptyPredicate).toList();
    if (factories.isEmpty)
      throw FactoryException('All manufacturing facilites at ${name} airport are occupied.');
    factories.shuffle();
    PlaneInterface plane = factories.first.createPlane(this);
    factories.first.plane = plane;
    _airfield._planes[plane] = factories.first;
    return plane;
  }

  String debugManifest() {
    StringBuffer buffer = StringBuffer();
    String title = '$this';
    buffer.writeln(title);
    buffer.writeln('=' * title.length);
    buffer.writeln();
    buffer.writeln(describe(highlights: _airfield._planes.keys.toSet()));
    buffer.writeln();
    buffer.writeln('GATES');
    for (_Gate gate in _airfield._gates)
      buffer.writeln('  ${gate._plane ?? "<empty>"}');
    buffer.writeln();
    buffer.writeln('FACTORY');
    for (_Factory factory in _airfield._factories)
      buffer.writeln('  ${factory._plane ?? "<empty>"}');
    buffer.writeln();
    buffer.writeln('PLANES');
    for (PlaneInterface plane in _airfield._planes.keys)
      buffer.writeln('  $plane at ${_airfield._planes[plane]} (going ${plane.direction} at speed ${plane.speed})');
    return buffer.toString();
  }

  String toString() => '$name airport';

  String describe({ Set<PlaneInterface> highlights = const <PlaneInterface>{}, int dim = 5 }) {
    return _airfield.describe(highlights, dim);
  }
}

class _Airfield {
  _Airfield(this.name, this._grid, this._runways, this._gates, this._factories);

  factory _Airfield.parse(String data) {
    final String name = data.substring(0, data.indexOf('\n'));
    int y = 0;
    final List<List<_AirfieldSegment>> cells = data.substring(data.indexOf('\n') + 1)
      .trimRight()
      .split('\n')
      .map<List<String>>((String line) => line.split(''))
      .map<List<_AirfieldSegment>>(
        (List<String> row) {
          y += 1;
          int x = 0;
          return row.map<_AirfieldSegment>(
            (String cell) => _AirfieldSegment.from(cell, x += 1, y),
          ).toList();
        },
      ).toList();
    final Set<_Runway> runways = <_Runway>{};
    final Set<_Gate> gates = <_Gate>{};
    final Set<_Factory> factories = <_Factory>{};
    _AirfieldSegment cell(int x, int y) {
      if (y >= cells.length)
        return null;
      if (y < 0)
        return null;
      if (x >= cells[y].length)
        return null;
      if (x < 0)
        return null;
      return cells[y][x];
    }
    for (int y = 0; y < cells.length; y += 1) {
      for (int x = 0; x < cells[y].length; x += 1) {
        _AirfieldSegment segment = cell(x, y);
        if (segment != null) {
          cell(x, y-1)?._south = segment;
          segment._north = cell(x, y-1);
          cell(x, y+1)?._north = segment;
          segment._south = cell(x, y+1);
          cell(x-1, y)?._east = segment;
          segment._west = cell(x-1, y);
          cell(x+1, y)?._west = segment;
          segment._east = cell(x+1, y);
        }
        if (segment is _Runway) {
          runways.add(segment);
        }
        if (segment is _Gate) {
          gates.add(segment);
        }
        if (segment is _Factory) {
          factories.add(segment);
        }
      }
    }
    for (_Runway runway in runways)
      runway.computeLengths();
    return _Airfield(name, cells, runways, gates, factories);
  }

  final String name;
  final List<List<_AirfieldSegment>> _grid;
  final Set<_Runway> _runways;
  final Set<_Gate> _gates;
  final Set<_Factory> _factories;
  final Map<PlaneInterface, _AirfieldSegment> _planes = <PlaneInterface, _AirfieldSegment>{};

  int get taxiingSpeedLimit => 1;

  bool have(PlaneInterface plane) {
    return _planes.containsKey(plane);
  }

  bool planeAt(PlaneInterface plane, _AirfieldSegment segment) {
    return segment._plane == plane;
  }

  void landAt(PlaneInterface plane, _AirfieldSegment segment) {
    if (!segment.isEmpty)
      throw PlaneException('${plane.name} crashes into ${segment._plane.name} at $name airport!', planeDamaged: true);
    segment.plane = plane;
    _planes[plane] = segment;
    //print('$name airport: ${plane.name} landed at speed ${plane.speed} on $segment.');
  }

  void takeOff(PlaneInterface plane) {
    _planes[plane].plane = null;
    final _AirfieldSegment segment = _planes.remove(plane);
    //print('$name airport: ${plane.name} took off at speed ${plane.speed} from $segment.');
  }

  void taxi(PlaneInterface plane) {
    for (int index = 0; index < plane.speed; index += 1) {
      moveStep(plane);
    }
  }

  void moveStep(PlaneInterface plane) {
    realAssert(have(plane));
    realAssert(_planes[plane]._plane == plane);
    _AirfieldSegment fromSegment = _planes[plane];
    _AirfieldSegment toSegment = fromSegment._inDirection(plane.direction);
    if (toSegment == null)
      throw PlaneException('${plane.name} taxis off taxiway at $name airport and crashes!', planeDamaged: true);
    if (!toSegment.isEmpty)
      throw PlaneException('${plane.name} crashes into ${toSegment._plane.name} at $name airport!', planeDamaged: true);
    fromSegment.plane = null;
    toSegment.plane = plane;
    _planes[plane] = toSegment;
    //print('$name airport: ${plane.name} taxied at speed ${plane.speed} from $fromSegment to $toSegment.');
  }

  static T anyOf<T>(Iterable<T> list) {
    if (list.isEmpty)
      return null;
    return list.first;
  }

  _Runway selectRunwayForLanding(PlaneInterface plane) {
    int landSpeed = plane.minLandSpeed;
    int decel = -plane.maxAcc;
    int taxiSpeed = taxiingSpeedLimit;
    double time = (taxiSpeed - landSpeed) / decel;
    double distance = decel * time * time / 2.0 + landSpeed * time;
    return anyOf(_runways.where(_AirfieldSegment.isEmptyPredicate).where((_Runway runway) => runway.maxLength >= distance));
  }

  _Runway selectRunwayForTakeOff(PlaneInterface plane) {
    // TODO need to somehow find the end of the runway, not the start...
    if (_planes[plane] is _Runway)
      return _planes[plane];
    return anyOf(_runways.where(_AirfieldSegment.isEmptyPredicate));
  }
  _Gate selectGate(PlaneInterface plane) {
    if (_planes[plane] is _Gate)
      return _planes[plane];
    return anyOf(_gates.where(_AirfieldSegment.isEmptyPredicate));
  }

  bool hasStraightLineTo(PlaneInterface plane, _AirfieldSegment target, Direction direction) {
    realAssert(have(plane));
    _AirfieldSegment source = _planes[plane];
    while (source != null && source != target) {
      source = source._inDirection(direction);
    }
    return source == target;
  }

  Direction pathFind(PlaneInterface plane, _AirfieldSegment target) {
    _AirfieldSegment source = _planes[plane];
    Map<_AirfieldSegment, int> costs = <_AirfieldSegment, int>{
      target: 0,
    };
    Queue<_AirfieldSegment> queue = Queue<_AirfieldSegment>();
    queue.add(target);
    while (queue.isNotEmpty && !costs.containsKey(source)) {
      _AirfieldSegment here = queue.removeFirst();
      realAssert(here != null);
      int baseCost = costs[here];
      for (Direction direction in Direction.values) {
        _AirfieldSegment next = here._inDirection(direction);
        if (next != null && !costs.containsKey(next)) {
          costs[next] = baseCost + 1;
          queue.add(next);
        }
      }
    }
    Direction result = plane.direction;
    if (costs.containsKey(source)) {
      int min = costs[source];
      for (Direction direction in Direction.values) {
        _AirfieldSegment next = source._inDirection(direction);
        if (costs.containsKey(next)) {
          if (costs[next] < min) {
            result = direction;
            min = costs[next];
          }
        }
      }
    }
    return result;
  }

  void distributePeople(Set<PersonInterface> people) {
    List<_Gate> gates = _gates.toList()..shuffle();
    int count = 0;
    for (PersonInterface person in people) {
      gates[count % gates.length].acceptPerson(person);
      count++;
    }
  }

  String describe(Set<PlaneInterface> highlights, int dim) {
    StringBuffer buffer = StringBuffer();
    for (int y = 0; y < _grid.length; y += 1) {
      if (y > 0)
        buffer.writeln();
      List<StringBuffer> lines = <StringBuffer>[];
      if (_grid[y].length > 0) {
        for (int x = 0; x < _grid[y].length; x += 1) {
          _AirfieldSegment cell = _grid[y][x];
          List<String> cellLines;
          if (cell != null) {
            cellLines = cell.describe(highlight: !cell.isEmpty && highlights.contains(cell._plane), dim: dim).split('\n');
          } else {
            cellLines = List<String>.filled(3 + ((dim - 3) / 4).floor() + ((dim - 3) / 4).floor(), ' ' * dim);
          }
          for (int index = 0; index < cellLines.length; index += 1) {
            if (lines.length <= index)
              lines.add(StringBuffer(' ' * (dim * x)));
            lines[index].write(cellLines[index]);
          }
        }
      } else {
        lines.add(StringBuffer(''));
      }
      buffer.writeAll(lines.map<String>((StringBuffer buffer) => buffer.toString()), '\n');
    }
    return buffer.toString();
  }
}

abstract class _AirfieldSegment {
  _AirfieldSegment(this.x, this.y);

  final int x;
  final int y;

  static _AirfieldSegment from(String cell, int x, int y) {
    switch (cell) {
      case '>': return _Runway(x, y);
      case '#': return _Taxiway(x, y);
      case 'G': return _Gate(x, y);
      case 'F': return _Factory(x, y);
      case ' ': return null;
    }
    realAssert(false, 'Unknown airport cell "$cell"');
  }

  _AirfieldSegment _north, _east, _south, _west;

  _AirfieldSegment _inDirection(Direction direction) {
    switch (direction) {
      case Direction.north: return _north;
      case Direction.east: return _east;
      case Direction.south: return _south;
      case Direction.west: return _west; 
    }
  }

  PlaneInterface get plane => _plane;
  PlaneInterface _plane;
  set plane (PlaneInterface value) {
    if (value == _plane)
      return;
    _plane = value;
    if(value != null) planeUpdated();
  }

  void planeUpdated() { }

  bool get isEmpty {
    return _plane == null;
  }

  static bool isEmptyPredicate(_AirfieldSegment segment) {
    return segment.isEmpty;
  }

  String toString() => '$x,$y';

  String describe({ bool highlight = false, int dim }) {
    assert(dim != null);
    bool n = _north != null;
    bool e = _east != null;
    bool s = _south != null;
    bool w = _west != null;
    String c = describeBackground;
    String color = highlight ? '\x1B[1;93m' : '';
    String reset = highlight ? '\x1B[0m' : '';
    String p = _plane == null ? c : '$color✈$reset';
    String t = n ? c : '$color─$reset';
    String tr = n ? e ? '$color└$reset' : '$color│$reset' : e ? '$color─$reset' : '$color┐$reset';
    String r = e ? c : '$color│$reset';
    String br = s ? e ? '$color┌$reset' : '$color│$reset' : e ? '$color─$reset' : '$color┘$reset';
    String b = s ? c : '$color─$reset';
    String bl = s ? w ? '$color┐$reset' : '$color│$reset' : w ? '$color─$reset' : '$color└$reset';
    String l = w ? c : '$color│$reset';
    String tl = n ? w ? '$color┘$reset' : '$color│$reset' : w ? '$color─$reset' : '$color┌$reset';
    return tl + (t * (dim - 2)) + tr + '\n' +
           ((l + (c * (dim - 2)) + r + '\n') * ((dim - 3) / 4).floor()) +
           (l + (c * ((dim - 3) / 2).floor()) + p + (c * ((dim - 3) / 2).ceil()) + r + '\n') +
           ((l + (c * (dim - 2)) + r + '\n') * ((dim - 3) / 4).floor()) +
           bl + (b * (dim - 2)) + br;
  }

  String get describeBackground;
}

class _Runway extends _AirfieldSegment {
  _Runway(int x, int y) : super(x, y);

  final Map<Direction, int> lengths = <Direction, int>{
    Direction.north: 0,
    Direction.east: 0,
    Direction.south: 0,
    Direction.west: 0,
  };

  int get maxLength {
    int result = 0;
    for (Direction direction in Direction.values) {
      if (lengths[direction] > result)
        result = lengths[direction];
    }
    return result;
  }

  Direction get idealLandingDirection {
    int max = 0;
    Direction result;
    for (Direction direction in Direction.values) {
      if (lengths[direction] > max) {
        max = lengths[direction];
        result = direction;
      }
    }
    return result;
  }

  void computeLengths() {
    for (Direction direction in Direction.values) {
      int count = 0;
      _AirfieldSegment segment = this;
      do {
        segment = segment._inDirection(direction);
        count += 1;
      } while (segment != null);
      realAssert(count > 0);
      lengths[direction] = count - 1;
    }
  }

  String toString() => 'Runway ${super.toString()}';

  String get describeBackground => '>';
}

class _Taxiway extends _AirfieldSegment {
  _Taxiway(int x, int y) : super(x, y);

  String toString() => 'Taxiway ${super.toString()}';

  String get describeBackground => '·';
}

class _Gate extends _AirfieldSegment {
  _Gate(int x, int y) : super(x, y);

  final Set<PersonInterface> _people = <PersonInterface>{};

  void acceptPerson(PersonInterface person) {
    _people.add(person);
  }

  void planeUpdated() {
    super.planeUpdated();
    Set<PersonInterface> deboarding = plane.deboard().toSet();
    plane.board(_people.toList());
    _people.clear();
    _people.addAll(deboarding);
  }

  String toString() => 'Gate ${super.toString()}; ${_people.length} passenger(s)';

  String get describeBackground => '•';
}

class _Factory extends _AirfieldSegment {
  _Factory(int x, int y) : super(x, y);

  PlaneInterface createPlane(Airport airport) {
    realAssert(plane == null);
    plane = PlaneInterface.create(airport, Direction.north);
    return plane;
  }

  String toString() => 'Factory ${super.toString()}';

  String get describeBackground => 'F';
}

void realAssert(bool condition, [ String message = 'Assertion failed' ]) {
  if (!condition)
    throw AssertionError(message);
}