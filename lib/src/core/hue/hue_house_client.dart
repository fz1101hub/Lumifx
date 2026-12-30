part of 'hue_bridge_client.dart';

/// Natural light, which the bridge runs by itself, the sensors, and what
/// earlier versions left there.
extension HueHouseRoutines on HueBridgeClient {
  /// What earlier versions of LumiFX left on the bridge.
  Future<List<HueLeftover>> fetchLeftovers() async {
    final found = <String, HueLeftover>{};
    // Schedules are marked in their description, rules in their name.
    for (final (path, mark) in [
      ('/schedules', 'description'),
      ('/rules', 'name'),
    ]) {
      final response =
          await _client.get(_v1(path)).timeout(HueBridgeClient._timeout);
      final body = _v1Result(response);
      if (body is! Map) {
        continue;
      }
      for (final MapEntry(key: id, :value) in body.entries) {
        final tag = value is Map ? value[mark] : null;
        if (value is! Map ||
            tag is! String ||
            !tag.startsWith(HueEffectSchedule.tag)) {
          continue;
        }
        final words = tag.substring(HueEffectSchedule.tag.length).split(':');
        final kind = words.length > 1 ? HueLeftoverKind.ofRole(words[1]) : null;
        if (kind == null) {
          continue;
        }
        final name = mark == 'name' ? null : value['name'];
        found[words.first] = HueLeftover(
          kind: kind,
          name: name is String ? name : '',
          paths: [...?found[words.first]?.paths, '$path/$id'],
        );
      }
    }
    return found.values.toList();
  }

  Future<void> deleteLeftover(HueLeftover leftover) =>
      _deleteAll(leftover.paths);

  /// The Hue motion sensors.
  Future<List<HueMotionSensor>> fetchMotionSensors() async {
    final response =
        await _client.get(_v1('/sensors')).timeout(HueBridgeClient._timeout);
    final body = _v1Result(response);
    if (body is! Map) {
      return const [];
    }
    return [
      for (final MapEntry(:key, :value) in body.entries)
        if (key is String &&
            value is Map &&
            value['type'] == 'ZLLPresence' &&
            value['name'] is String)
          HueMotionSensor(id: key, name: value['name']! as String),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Natural light in [group]: one scene per part of the day, named with
  /// [slotNames], and a smart scene that moves between them. Returns its
  /// id. Lights get the whites they can show.
  Future<String> createNaturalLight({
    required String name,
    required HueGroup group,
    required List<HueLight> lights,
    required List<String> slotNames,
  }) async {
    final members = [
      for (final light in lights)
        if (group.lightIds.contains(light.id) && light.isDimmable) light,
    ];
    if (members.isEmpty) {
      throw const HueException('No dimmable lights in this room');
    }
    final scenes = <String>[];
    try {
      for (final (i, slot) in NaturalLightSlot.day.indexed) {
        final white = LightColor.fromMirek(slot.mirek);
        scenes.add(await createScene(
          name: slotNames[i],
          group: group,
          actions: {
            for (final light in members)
              light.id: HueLightCommand(
                on: true,
                brightness: slot.brightness,
                mirek: light.supportsColorTemperature
                    ? slot.mirek.clamp(light.mirekMin, light.mirekMax)
                    : null,
                xy: !light.supportsColorTemperature && light.supportsColor
                    ? white.toXy()
                    : null,
              ),
          },
        ));
      }
      final response = await _client
          .post(
            Uri.https(host, '/clip/v2/resource/smart_scene'),
            headers: {..._headers, 'content-type': 'application/json'},
            body: jsonEncode({
              'type': 'smart_scene',
              'metadata': {'name': HueBridgeClient._clipName(name)},
              'group': {'rid': group.id, 'rtype': group.kind.name},
              'week_timeslots': [
                {
                  'timeslots': [
                    for (final (i, slot) in NaturalLightSlot.day.indexed)
                      {
                        'start_time': {
                          'kind': 'time',
                          'time': {
                            'hour': slot.hour,
                            'minute': slot.minute,
                            'second': 0,
                          },
                        },
                        'target': {'rid': scenes[i], 'rtype': 'scene'},
                      },
                  ],
                  'recurrence': const [
                    'monday',
                    'tuesday',
                    'wednesday',
                    'thursday',
                    'friday',
                    'saturday',
                    'sunday',
                  ],
                },
              ],
            }),
          )
          .timeout(HueBridgeClient._timeout);
      final body = _decode(response);
      final created = body is Map ? _list(body['data']).firstOrNull : null;
      final id = created?['rid'];
      if (id is! String) {
        throw const HueException('The bridge did not create the smart scene');
      }
      return id;
    } on Object {
      for (final id in scenes) {
        await _deleteV2('scene/$id').catchError((Object _) {});
      }
      rethrow;
    }
  }

  /// The natural lights among [ids] (the ones LumiFX made) still on the
  /// bridge.
  Future<List<HueNaturalLight>> fetchNaturalLights(Set<String> ids) async {
    if (ids.isEmpty) {
      return const [];
    }
    final scenes = await _resources('smart_scene');
    return [
      for (final json in scenes)
        if (json['id'] case final String id when ids.contains(id))
          HueNaturalLight(
            id: id,
            name: '${_map(json['metadata'])['name'] ?? ''}',
            groupId: '${_map(json['group'])['rid'] ?? ''}',
            sceneIds: [
              for (final week in _list(json['week_timeslots']))
                for (final slot in _list(week['timeslots']))
                  if (_map(slot['target'])['rid'] case final String scene)
                    scene,
            ],
            active: json['state'] == 'active',
          ),
    ];
  }

  /// Starts or stops [light] in its room.
  Future<void> setNaturalLightActive(HueNaturalLight light, bool active) =>
      setSmartSceneActive(light.id, active: active);

  /// Starts or stops the smart scene [id].
  Future<void> setSmartSceneActive(String id, {required bool active}) =>
      _put('smart_scene/$id', {
        'recall': {'action': active ? 'activate' : 'deactivate'},
      });

  /// Removes the smart scene and its scenes.
  Future<void> deleteNaturalLight(HueNaturalLight light) async {
    await _deleteV2('smart_scene/${light.id}');
    for (final scene in light.sceneIds) {
      await _deleteV2('scene/$scene').catchError((Object _) {});
    }
  }

  Future<void> _deleteV2(String path) async {
    final response = await _client
        .delete(Uri.https(host, '/clip/v2/resource/$path'), headers: _headers)
        .timeout(HueBridgeClient._timeout);
    _decode(response);
  }
}
