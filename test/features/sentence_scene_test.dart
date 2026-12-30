import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/library/sentence_scene.dart';
import 'package:lumifx/src/features/library/user_scene.dart';

void main() {
  test('forest at sunset mixes both, in the order said', () {
    final scene = sceneFromSentence('Forest at sunset')!;
    expect(scene.colors, hasLength(UserScene.maxColors));
    expect(scene.colors.first, '#1E7F3A', reason: 'the forest first');
    expect(scene.colors[1], '#FF6A00', reason: 'then the sunset');
    expect(scene.motion, SceneMotion.drift);
  });

  test('the eight languages are understood', () {
    for (final sentence in [
      'bosco al tramonto',
      'Wald bei Sonnenuntergang',
      'forêt au coucher du soleil',
      'bosque al atardecer',
      'bos bij zonsondergang',
      'floresta ao pôr do sol',
      '夕焼けの森',
    ]) {
      final scene = sceneFromSentence(sentence);
      expect(scene, isNotNull, reason: sentence);
      expect(scene!.colors, containsAll(['#1E7F3A', '#FF6A00']),
          reason: sentence);
    }
  });

  test('fog is fog in every language, not a nebula or a mystery', () {
    for (final sentence in [
      'forest in the mist',
      'bosco nella nebbia',
      'Wald im Nebel',
      'forêt dans la brume',
      'bosque con niebla',
      'bos in de mist',
      'floresta com névoa',
      '霧の森',
    ]) {
      final colors = sceneFromSentence(sentence)!.colors;
      expect(colors, containsAll(['#1E7F3A', '#6E7F96']), reason: sentence);
      expect(colors, isNot(contains('#D23CFF')), reason: sentence);
    }
    final mystery = sceneFromSentence('bosco misterioso')!.colors;
    expect(mystery, isNot(contains('#6E7F96')));
    expect(sceneFromSentence('Nebelfleck')!.colors, contains('#D23CFF'));
  });

  test('motion comes from the things or from the words said', () {
    expect(sceneFromSentence('a campfire')!.motion, SceneMotion.flicker);
    expect(sceneFromSentence('notte stellata')!.motion, SceneMotion.calm);
    expect(sceneFromSentence('a lively sea')!.motion, SceneMotion.lively);
    expect(sceneFromSentence('funkelnde Sterne')!.motion, SceneMotion.flicker);
  });

  test('a longer word wins and short words must be whole', () {
    final sunset = sceneFromSentence('sunset')!;
    expect(sunset.colors, isNot(contains('#F9E04B')),
        reason: 'sunset is not the sun');
    expect(sceneFromSentence('merry christmas')!.colors,
        isNot(contains('#00B3FF')),
        reason: 'merry is not the sea');
  });

  test('unknown words give nothing', () {
    expect(sceneFromSentence('qwerty zxcv'), isNull);
    expect(sceneFromSentence(''), isNull);
  });
}
