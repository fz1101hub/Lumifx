import '../song_words.dart';

/// Found anywhere, for no space parts the words; the longer first (花火 are
/// fireworks, not a flower and a fire). With their spaces, for reading.
const _things = <SongThing, String>{
  SongThing.fire: '炎 焔 火 燃え 燃や 灼熱 焚き火 ファイヤー ファイア 火山 マグマ 溶岩 火花 焦がし 焦がれ ドラゴン 竜 龍',
  SongThing.candle: '蝋燭 ろうそく ロウソク キャンドル 灯火 ランタン 提灯',
  SongThing.storm: '稲妻 雷 嵐 台風 イナズマ 雷鳴 サンダー 竜巻 暴風',
  SongThing.rain: '雨 傘 梅雨 水たまり レイニー',
  SongThing.snow: '雪 氷 冬 吹雪 凍 寒い 寒く 寒さ 冷たい 冷たく 冷たさ スノー 霜',
  SongThing.sunrise: '朝日 朝焼け 夜明け 朝 目覚め 日の出 おはよう 夜が明け',
  SongThing.sun: '太陽 陽射し 日差し 日射し 木漏れ日 サンシャイン お日様 陽だまり 日向',
  SongThing.sunset: '夕焼け 夕日 夕陽 夕暮れ 黄昏 たそがれ 夕方 日暮れ 茜',
  SongThing.moon: '月 満月 三日月 月明かり 月光 ムーン',
  SongThing.stars: '星 流星 流れ星 星空 スター 彗星 星屑',
  SongThing.space: '宇宙 銀河 ロケット 惑星 ギャラクシー 天の川 無重力 ユニバース',
  SongThing.rainbow: '虹 カラフル 七色 色とりどり 万華鏡 レインボー 彩',
  SongThing.cloud: '雲 曇 灰色 グレー',
  SongThing.smoke: '煙 霧 霞 タバコ 煙草 靄 灰',
  SongThing.wind: '風 そよ風',
  SongThing.sky: '空 青空 大空 スカイ 地平線 天空',
  SongThing.heaven: '天使 天国 楽園 パラダイス エンジェル 神様 ヘブン 女神 神 魂 祈',
  SongThing.hell: '地獄 悪魔 デビル 魔王',
  SongThing.sea: '海 波 渚 浜辺 砂浜 ビーチ 船 人魚 イルカ クジラ 鯨 サメ 魚 潮 水平線 珊瑚 貝殻 オーシャン',
  SongThing.water: '水 川 滝 湖 泉 雫 しずく 溺れ 泳 プール 泡 シャボン玉',
  SongThing.forest: '森 木々 樹 ジャングル 庭 草原 草 林 芝生 木陰 山',
  SongThing.flowers: '花 桜 薔薇 花びら 蕾 咲 春 蝶 チューリップ 花束 コスモス フラワー',
  SongThing.autumn: '秋 紅葉 枯葉 落ち葉 枯れ葉 もみじ',
  SongThing.desert: '砂漠 砂 オアシス 蜃気楼 ラクダ サハラ',
  SongThing.summer: '夏 暑い 暑く サマー 汗 熱い 熱く 熱帯 トロピカル 常夏',
  SongThing.night: '夜 闇 暗い 暗く 影 黒 ナイト ミッドナイト 電気を消 灯りを消 明かりを消',
  SongThing.light: '光 輝 きらきら キラキラ ひかり 眩し まぶし 煌 ライト 灯り 明かり 照ら ネオン 蛍 '
      'ホタル シャイン きらめ キラリ',
  SongThing.city: '街 都会 東京 渋谷 新宿 大阪 ビル シティ 摩天楼 ハリウッド',
  SongThing.road: '車 電車 列車 ドライブ ハイウェイ バイク 旅 駅 線路 自転車 汽車 高速道路 レール',
  SongThing.home: '家 帰ろう おうち ただいま',
  SongThing.fireworks: '花火',
  SongThing.explosion: '爆発 爆弾 ドカン ダイナマイト 爆 炸裂 弾け',
  SongThing.electric: '電気 電撃 エレクトリック ビリビリ 電流 ロボット 痺れ シビれ',
  SongThing.siren: 'サイレン 警報 警察 危険 救急車 パトカー アラーム',
  SongThing.photo: '写真 カメラ フラッシュ シャッター',
  SongThing.diamond: 'ダイヤ 宝石 クリスタル 水晶 真珠 鏡 ガラス 結晶 ジュエル パール',
  SongThing.crown: '王様 女王 王子 姫 お城 クイーン キング 王冠 王国 プリンセス プリンス',
  SongThing.money: 'お金 マネー 大金 金持ち 億万長者 札束',
  SongThing.magic: '魔法 マジック 奇跡 妖精 ユニコーン 呪文 おとぎ話 催眠 魔術',
  SongThing.ghost: 'お化け おばけ 幽霊 怪物 怪獣 モンスター 吸血鬼 ゾンビ 魔女 ハロウィン 悪夢 骸骨 ゴースト '
      'ヴァンパイア バンパイア',
  SongThing.poison: '毒 放射能 蛇',
  SongThing.christmas: 'クリスマス サンタ トナカイ 聖夜 聖なる夜 ジングルベル もみの木',
  SongThing.bell: '鐘 鈴 風鈴 チャイム',
  SongThing.clock: '時計 秒針 チクタク カウントダウン',
  SongThing.music: '音楽 歌 メロディ ギター ピアノ ラジオ ミュージック リズム 奏で バイオリン 太鼓 ドラム 曲 ソング '
      '合唱 オーケストラ 口笛 旋律 ハーモニー',
  SongThing.dance: 'ダンス 踊 パーティ ディスコ 祭り 誕生日 ワルツ タンゴ サンバ カーニバル 乾杯 ステップ フィーバー '
      'ダンシング',
  SongThing.jump: 'ジャンプ 跳ね 跳ぶ 跳んで 弾んで 弾む スキップ',
  SongThing.clap: '拍手 手を叩 手をたた 手拍子 クラップ 手を上げ',
  SongThing.run: '走 駆け 駆け回 逃げ 追いかけ スピード 急い 急ぐ 疾走 ダッシュ 加速',
  SongThing.fly: '飛 翼 羽ばた 羽 鳥 飛行機 風船 空飛ぶ ふわふわ 浮か 舞い上が',
  SongThing.fight: '戦 闘 剣 武器 銃 兵士 バトル 革命 勝利 敵 弾丸 ファイト ヒーロー 英雄',
  SongThing.world: '世界 地球 ワールド',
  SongThing.eyes: '瞳 眼差し まなざし 目が合 目を閉じ 見つめ 眼',
  SongThing.fall: '落ち 堕ち 転ん 転が 墜ち 崩れ',
  SongThing.rise: '昇 登 のぼ',
  SongThing.spin: '回る 回って 回れ 回り 廻 巡る まわる まわれ まわって くるくる クルクル メリーゴーランド 渦',
  SongThing.phone: '電話 ケータイ 携帯 スマホ',
  SongThing.beast: 'ライオン 獅子 虎 狼 オオカミ 獣 ケモノ 豹 恐竜 吠え',
  SongThing.breath: '息 呼吸 ため息 溜息 吐息',
  SongThing.shiver: '震え 震わせ ゾクゾク 鳥肌 地震',
  SongThing.walk: '歩 足音 足跡 散歩 行進',
  SongThing.heart: '愛 恋 ハート 好き ラブ ラヴ 惚れ 恋に落ち 恋人',
  SongThing.heartbeat: '鼓動 ドキドキ どきどき ときめ トキメ 高鳴',
  SongThing.kiss: 'キス 口づけ くちづけ 口付け キッス 唇 くちびる',
  SongThing.tears: '涙 泣 なみだ ナミダ 失恋',
  SongThing.smile:
      '笑 微笑 スマイル 幸せ 嬉し うれし しあわせ 喜び 楽しい 楽しく 楽しみ 楽しむ 楽しん 楽しそ 楽しか 楽しさ 楽しも ハッピー',
  SongThing.dream: '夢 ドリーム 眠 子守唄 子守歌 おやすみ 寝顔 枕 ユメ',
  SongThing.silence: '静か 静寂 沈黙 黙 囁 ささやき ささやく ささやい 静けさ しずか 静まり',
  SongThing.sweet: '甘い 甘く 甘え お菓子 キャンディ チョコ ケーキ ハチミツ 蜂蜜 はちみつ シュガー 砂糖 '
      'アイスクリーム キャラメル マシュマロ ハニー クッキー',
  SongThing.wine: 'ワイン シャンパン ビール お酒 カクテル 酔',
  SongThing.red: '赤 紅 血 真紅 いちご イチゴ 苺 さくらんぼ ルビー りんご 口紅',
  SongThing.yellow: '黄色 イエロー レモン 檸檬 バナナ ひまわり 向日葵 ヒマワリ マリーゴールド',
  SongThing.orange: 'オレンジ 橙 みかん 琥珀',
  SongThing.green: '緑 グリーン エメラルド 蛙 翠',
  SongThing.blue: '青 ブルー 蒼 サファイア 藍 碧 群青',
  SongThing.pink: 'ピンク 桃色 桜色 フラミンゴ',
  SongThing.purple: '紫 パープル ラベンダー スミレ すみれ ぶどう',
  SongThing.white: '白 ホワイト 純白 ミルク 白鳥',
  SongThing.silver: '銀 シルバー メタル 鋼',
  SongThing.gold: '金色 黄金 ゴールド 宝物 財宝',
};

const _feelings = <SongFeeling, String>{
  SongFeeling.joy:
      '最高 自由 元気 はしゃ わくわく ワクワク 遊 ラッキー 素晴らし 素敵 やった 歓声 青春 友達 仲間 希望 幸福',
  SongFeeling.sorrow: '悲し 哀し 寂し 淋し 孤独 さよなら サヨナラ さようなら 痛 苦し 辛い 辛く 切な 失 別れ 傷 '
      '壊れ 独り ひとりぼっち 一人きり 怖 後悔 死 忘れ 会いたい 逢いたい 絶望 虚し 空っぽ 枯れ 嘘 疲れ 諦め 消えて 終わり',
  SongFeeling.love: '抱きしめ 抱き寄せ 君と そばに 傍に 隣 一緒 二人 ふたり 永遠 優し 温も ぬくもり 手をつな 手を繋 '
      '結婚 大切 守り 抱いて 抱く 出会 出逢 巡り会 繋 誓 運命 約束',
  SongFeeling.energy: '叫 強く 強さ 激し 怒 狂 暴れ 負けない 負けるな 行くぞ いくぞ 進め パワー エネルギー 全力 全開 '
      '壊せ 限界 覚醒 無敵 最強 本気 うるせ うっせ ヤバ 叩き 突き進',
};

/// The same signs in words that mean something else: 気の毒 is a pity, not
/// a poison.
const _other = '今朝 香水 水着 風邪 風呂 風景 こんな風 そんな風 どんな風 あんな風 花嫁 面白 告白 明白 可愛 青年 赤ちゃん '
    '赤ん坊 家族 作家 画家 銀行 気の毒 消毒 真剣 海外 上海 北海 瞬間 観光 夢中 図星 必死 失礼 空気 空港 空席 走馬 '
    '波長 テキスト 眼鏡 面影 影響 曲が 曲げ 飛び込 家庭 夏目 紅茶 黒板 火曜 月曜 水曜 金曜 土曜 日曜 木曜 船酔 息子 休息 一息 遠回り 神経 精神 山手 沢山 山田 登録 登場 '
    '血液型 鏡餅 春夏秋冬 秋葉原 朝鮮 空き 空い 空け 空虚 空白 空間 曲り 林檎 草食 白状';

/// 八月, 今月: a month, not the moon.
final _months = RegExp('[0-9０-９一二三四五六七八九十何今先来毎]月(?!光|の光|明)|月日|年月');

/// "Not": 笑えない, 雨は降らない. But しかない says "only", and tears that do
/// not stop (止まらない) are tears.
final _denied = RegExp(r'^(?!.{0,6}(しか|だけ|かも))[ぁ-ん]{0,3}?'
    r'(?![止終消絶離忘尽足冷褪枯醒覚]|やま|たえ)[一-龯]?[ぁ-ん]{0,5}?'
    r'(ない|なかった|ません|なくな)');

final _all = [
  for (final word in _other.split(' '))
    if (word.isNotEmpty) (word, null),
  for (final MapEntry(:key, :value) in _things.entries)
    for (final word in value.split(' ')) (word, key as Enum?),
  for (final MapEntry(:key, :value) in _feelings.entries)
    for (final word in value.split(' ')) (word, key as Enum?),
]..sort((a, b) => b.$1.length.compareTo(a.$1.length));

/// The words listed under two meanings.
List<String> get japaneseTwice {
  final seen = <String>{};
  return [
    for (final (word, _) in _all)
      if (!seen.add(word)) word,
  ];
}

/// The things Japanese has a word for.
Iterable<SongThing> get japaneseThings => _things.keys;

/// Tells [found] each thing and feeling in [line], with its place.
void readJapanese(
  String line,
  void Function(int place, Enum meaning, {required bool denied}) found,
) {
  final taken = List.filled(line.length, false);
  for (final m in _months.allMatches(line)) {
    taken.fillRange(m.start, m.end, true);
  }
  for (final (word, meaning) in _all) {
    for (var at = line.indexOf(word);
        at >= 0;
        at = line.indexOf(word, at + word.length)) {
      final end = at + word.length;
      if (taken.getRange(at, end).contains(true)) {
        continue;
      }
      taken.fillRange(at, end, true);
      if (meaning != null) {
        found(at, meaning, denied: _denied.hasMatch(line.substring(end)));
      }
    }
  }
}
