import '../song_words.dart';

/// "ß" is folded to one s: "Kuß" is `kus`, "heiß" is `heis`.
const german = SongLanguage(
  telling: 'und ich nicht du der ist ein eine mit auf dich mich wir sie dir '
      'mir wie auch noch wenn fur',
  things: {
    SongThing.fire: 'feuer feuers feurig* flamm* brenn* verbrenn* verbrannt* '
        'gebrannt glut lichterloh entflamm* entzund* vulkan* lava funken '
        'lagerfeuer fackel* drache drachen',
    SongThing.candle: 'kerze kerzen kerzenlicht kerzenschein laterne laternen',
    SongThing.storm: 'blitz blitze blitzen blitzt blitzend* '
        'blitzlichtgewitter donner donnert donnern donnerschlag donnerwetter '
        'gewitter* sturm sturme sturmisch sturmt unwetter orkan* hurrikan* '
        'tornado*',
    SongThing.rain: 'regen regnet regnen regnete regentropf* regenschirm* '
        'regentag* regenwetter verregnet* pfutz* niesel*',
    SongThing.snow: 'schnee* schneit schneien verschneit* eis eisig* eiskalt* '
        'eiszeit gefror* frier* erfrier* frost* winter* kalt kalte kalten '
        'kalter kaltes gletscher* lawin*',
    SongThing.sunrise: 'sonnenaufgang* morgenrot morgengrauen morgendammerung '
        'am+morgen jeden+morgen guten+morgen aufwach* wach+auf erwach* '
        'aufgewacht neuer+tag neuen+tag',
    SongThing.sun: 'sonne sonnen* sonnig*',
    SongThing.sunset: 'sonnenuntergang* abendrot abenddammerung dammerung '
        'abend abende abends',
    SongThing.moon: 'mond* vollmond*',
    SongThing.stars: 'stern* komet kometen gestirn*',
    SongThing.space: 'weltraum* weltall universum galaxi* planet* raket* '
        'raumschiff* astronaut* kosmos kosmisch* kosmonaut* mars alien* '
        'ausserirdisch* auserirdisch* milchstras* schwerelos* umlaufbahn '
        'satellit* schwerkraft',
    SongThing.rainbow: 'regenbog* bunt bunte bunten bunter buntes farben '
        'farbenfroh* kunterbunt* farbe',
    SongThing.cloud: 'wolke* wolkch* bewolkt* grau graue grauer graues',
    SongThing.smoke: 'rauch rauchen rauche raucht rauchst nebel* neblig* '
        'asche dunst qualm* zigarett*',
    SongThing.wind: 'wind winde winden windig* brise fohn',
    SongThing.sky: 'himmel himmels wolkenlos* horizont*',
    SongThing.heaven: 'paradies* engel engeln engels gottlich* himmlisch* '
        'heilig* seele* gott gottes beten bete betet gebet* kirche* segen '
        'gesegnet*',
    SongThing.hell: 'holle hollen hollisch* teuf* damon* satan luzifer',
    SongThing.sea: 'meer meere meeres* welle wellen ozean* strand strande '
        'kuste kusten ufer schiff schiffe boot boote segel* insel inseln '
        'meerjungfrau* delfin* delphin* wale haie haifisch* fisch fische* '
        'matros* seemann* pirat* flut fluten ebbe brandung muschel* hafen '
        'anker*',
    SongThing.water: 'wasser* fluss flusse flus tropfen ertrink* ertrunken '
        'ertrank schwimm* tauch* untertauch* seifenblas* brunnen '
        'springbrunnen nass am+see im+see haus+am+see regenwasser',
    SongThing.forest: 'wald walder* waldes baum baume baumen urwald '
        'dschungel* garten gras wiese wiesen felder felde tannen efeu eiche* '
        'wurzel* berg berge bergen gipfel*',
    SongThing.flowers: 'blum* bluhen bluht bluhend* aufbluh* erbluh* rosen '
        'fruhling* schmetterling* tulpe* knospe* vergissmeinnicht ganseblum* '
        'kirschblut* edelweis blutenblatt*',
    SongThing.autumn: 'herbst* laub bunte+blatter',
    SongThing.desert: 'die+wuste der+wuste wustensand sand sande dunen sahara '
        'oase* kamel* fata+morgana kaktus kakteen',
    SongThing.summer: 'sommer* hitze* heis heise heisen heises heiss heisse* '
        'schwitz* schweis tropisch* tropen urlaub* ferien bikini',
    SongThing.night: 'nacht nachte nachten nachts mitternacht* dunkel* dunkl* '
        'schatten* schwarz* finster* licht+aus lichter+aus licht+ausgeht '
        'umnacht* pechschwarz*',
    SongThing.light: 'licht* leucht* strahl* scheint scheinen schein funkel* '
        'glitzer* glanz* hell helle heller hellen hellste erleucht* erhell* '
        'lampe* lampen scheinwerf* neon* gluh* schimmer* blink* laser*',
    SongThing.city: 'stadt stadte stadten grosstadt* grossstadt* hochhaus* '
        'wolkenkratz* berlin hamburg munchen koln wien new+york paris '
        'metropol* gasse gassen',
    SongThing.road: 'autobahn* auto autos fahren fahre fahrt fahr der+zug '
        'im+zug zuge bahnhof* reise reisen* reist motor* koffer* bus taxi '
        'landstras* strase strasen strasse strassen kilometer porsche '
        'fahrrad* unterwegs',
    SongThing.home: 'zuhause zu+hause heim heimat* heimweh nach+haus* daheim '
        'haus hauser',
    SongThing.fireworks: 'feuerwerk* bollerschuss silvester*',
    SongThing.explosion: 'explo* bombe bomben bum bumm boom bang dynamit* '
        'knall* gesprengt granate* detoni* zerplatz* krach* crash* '
        'zerschmetter* zerspring*',
    SongThing.electric: 'elektr* elektro* strom stromschlag* kurzschluss volt '
        'roboter* steckdos* hochspannung*',
    SongThing.siren: 'sirene sirenen alarm* polizei* blaulicht* krankenwagen '
        'notruf notfall gefahr gefahrlich* sos feuerwehr*',
    SongThing.photo: 'foto* kamera* blitzlicht* selfie* polaroid* '
        'schnappschus*',
    SongThing.diamond: 'diamant* kristall* juwel* perle perlen edelstein* '
        'spiegel* glas glaser schmuck',
    SongThing.crown: 'krone* konig* prinz prinzen prinzessin* thron* '
        'schlosser palast* kaiser* ritter* majestat',
    SongThing.money: 'geld* euro euros dollar* reich reiche reicher munze* '
        'cash millionar* reichtum* knete',
    SongThing.magic: 'magi* zauber* verzauber* wunder feen einhorn* '
        'hokuspokus abrakadabra marchen* verhext* hypnoti* zaubertrank',
    SongThing.ghost: 'geister* gespenst* monster* vampir* zombie* hexe hexen '
        'halloween skelett* alptraum* albtraum* grusel* spuk* werwolf* '
        'friedhof*',
    SongThing.poison: 'gift gifte giftig* vergift* toxisch* radioaktiv* '
        'schlangen atomar',
    SongThing.christmas: 'weihnacht* nikolaus* christkind* christbaum* '
        'tannenbaum* rentier* schlitten* lametta advent* krippe stille+nacht '
        'lebkuchen*',
    SongThing.bell: 'glock* klingel* bimmel* ding+dong bim+bam',
    SongThing.clock: 'uhren die+uhr der+uhr tick+tack tickt ticken zeiger '
        'wecker* stoppuhr* sanduhr* countdown*',
    SongThing.music: 'musik* lied lieder* singen singt singe sing singst sang '
        'gesang* gesungen melodi* gitarr* klavier* geige* trommel* trompet* '
        'radio* rhythm* orchest* chor chore dj* bass sinfoni* symphoni* '
        'saxophon* konzert* rock+n+roll refrain* ohrwurm* schlager* takt',
    SongThing.dance: 'tanz* getanzt party* partys feier feiern feiert feierst '
        'feiere feierte* gefeiert disco* disko* walzer* tango* salsa samba '
        'geburtstag* karneval* fasching* polonais* club* klub* konfetti* fest '
        'feste schunkel*',
    SongThing.jump: 'spring* sprung* gesprung* hupf* gehupft hops*',
    SongThing.clap: 'klatsch* applau* hande+hoch hande+in+die+hohe '
        'hande+zum+himmel die+hande+zum+himmel',
    SongThing.run: 'rennen rennt renne renn rannte* gerannt laufen lauft '
        'laufe lauf lief liefen fliehen flieht fliehe flucht jagd jagen jagt '
        'verfolg* schnell* tempo eile* galopp* wettlauf* atemlos',
    SongThing.fly: 'flieg* geflogen flog flogen flug fluge flugel* flugzeug* '
        'vogel* adler* tauben feder federn schweb* schwalbe* nachtigall* '
        'luftballon* ballon* spatz* abheben',
    SongThing.fight: 'kampf* gekampft im+krieg der+krieg krieges krieger* '
        'soldat* armee* schwert* gewehr* waffe* pistol* schlacht* revolution* '
        'rebell* feind* sieg sieger* siegen champion* helden* faust fauste '
        'weltmeister* held superheld* superman',
    SongThing.world: 'welt welten weltweit erde',
    SongThing.eyes: 'auge augen blick blicke blicken wimper*',
    SongThing.fall: 'fallen fallt fallst falle fiel fielen sturz sturze '
        'sturzen sturzt stolper*',
    SongThing.rise: 'steig steigen steigt steige aufsteig* hinauf kletter* '
        'empor hoch hoher',
    SongThing.spin: 'dreh drehe drehen dreht drehst karussell* kreisel* '
        'wirbel* im+kreis',
    SongThing.phone: 'telefon* handy handys anruf* mailbox',
    SongThing.beast: 'lowe lowen tiger* wolf wolfe panther* brull* dinosaur* '
        'raubtier* gorilla*',
    SongThing.breath: 'atme atmen atmet atmest atem atemzug* seufz* '
        'sauerstoff',
    SongThing.shiver: 'zitter* gansehaut schauer* beben bebt bebend* erdbeben',
    SongThing.walk: 'spazier* schritt* wandern wanderst wandert wanderer '
        'marschier* fusspuren fusspur* spuren',
    SongThing.heart: 'herz* liebe lieben liebst liebt liebend* geliebt* '
        'verlieb* liebling lieblinge schatz romant* leidenschaft* amor '
        'lieb+dich',
    SongThing.heartbeat: 'herzschlag* herzklopfen herz+schlagt herz+klopft '
        'herz+rast puls* adrenalin* pocht pochen* bumm+bumm',
    SongThing.kiss: 'kuss kusse kussen kusst kus kust kussten gekusst gekust '
        'bussi* lippen* lippenstift*',
    SongThing.tears: 'trane* weine weinen weinst weint geweint weinend heul* '
        'geheult schluchz* kummer* gebrochenes+herz gebrochene+herzen '
        'herzschmerz* liebeskummer*',
    SongThing.smile: 'lach* lachel* gelacht* grins* kichern* gluck glucklich* '
        'freude* froh frohe frohen frohlich* freuen freut freu',
    SongThing.dream: 'traum* getraumt* ertraum* schlaf* geschlafen einschlaf* '
        'gute+nacht kissen',
    SongThing.silence: 'stille still leise* schweig* geschwiegen fluster* '
        'ruhe ruhig* stumm* psst lautlos*',
    SongThing.sweet: 'sus suse susen suser suses susest* suss susse sussen '
        'susser susses susigkeit* sussigkeit* zucker* honig* bonbon* schoko* '
        'kuchen* karamell* lolli* keks* vanill* marmelad* torte torten',
    SongThing.wine: 'wein+trinken rotwein* champagner* gluhwein* weinrot* '
        'glas+wein flasche+wein whisky wodka vodka tequila rum bier biere '
        'schnaps* besoffen* betrunken* betrink* cocktail*',
    SongThing.red: 'rot rote roten roter rotes rotem blut blutet blutig* '
        'blutrot* rubin* scharlach* kirsche kirschen erdbeer* himbeer* '
        'tomate* feuerrot* knallrot*',
    SongThing.yellow: 'gelb* zitron* limonad* banane* sonnenblum* kuken '
        'kanarienvogel* biene bienen*',
    SongThing.orange: 'orange orangen bernstein* aprikos* pfirsich* mandarin* '
        'karott* apfelsin* kurbis*',
    SongThing.green: 'grun grune grunen gruner grunes grunem smaragd* frosch* '
        'krokodil* minze klee kleeblatt* jade',
    SongThing.blue: 'blau* saphir* turkis* azur* ozeanblau* indigo schlumpf* '
        'himmelblau*',
    SongThing.pink: 'rosa pink* rosarot* flamingo* fuchsia',
    SongThing.purple: 'lila violett* lavendel* flieder* veilchen* purpur* '
        'amethyst* trauben',
    SongThing.white: 'weise weisen weiser weises schneeweis* weisse weissen '
        'weisser weisses milch elfenbein* schwan* kreideweis*',
    SongThing.silver: 'silber* silbern* metall* stahl* eisen* platin* chrom*',
    SongThing.gold: 'gold* vergoldet*',
  },
  feelings: {
    SongFeeling.joy: 'spas spass* lustig* wunderbar* herrlich* geil* super '
        'fantastisch* frei freie freien freiheit* unbeschwert* genies* jubel* '
        'hurra juhu zufrieden* gute+laune beste+zeit euphori* leichtigkeit* '
        'unendlichkeit juhuu hoch+auf freund freunde freunden freundin* stolz '
        'alles+gut hoffnung*',
    SongFeeling.sorrow: 'traurig* trauer* einsam* allein alleine ohne+dich '
        'ohne+mich schmerz* tut+weh tat+weh wehtut wehgetan leiden leidet '
        'leid verlor* verlier* abschied* leb+wohl lebe+wohl vermiss* '
        'fehlst+mir du+fehlst sterben stirbt stirb starb gestorben tod tot '
        'tote toten leer leere leeren angst* sehnsucht* nostalgi* melanchol* '
        'bereu* zerbroch* zerbrich* gebroch* kaputt* verzweif* enttausch* '
        'verlass* geh+nicht vorbei wunde wunden narbe* bitter* sorgen '
        'verletz* hoffnungslos* trostlos* verraten verrat luge lugen lugst '
        'zweifel* verzeih* eifersucht* geh+nicht+fort tut+mir+leid mude '
        'alleingelassen wehtun',
    SongFeeling.love: 'zusammen* lieblingsmensch* umarm* halt+mich mit+dir '
        'fur+dich bei+dir zart* sanft* streichel* meinen+armen deinen+armen '
        'fur+immer fur+ewig ewig* brauch+dich brauche+dich will+dich nur+du '
        'nur+dich du+und+ich wunderschon* hochzeit* heirat* begehr* gemeinsam '
        'perfekt perfekte deine+nahe deiner+nahe vertrau* haut+an+haut '
        'bleib+bei+mir an+meiner+seite an+deiner+seite',
    SongFeeling.energy: 'kraft* kraftig* stark starke starker starken schrei '
        'schreie schreien schreit geschrien laut lauter laute wut* zorn* '
        'verruckt* wahnsinn* wild wilde wilden wilder energi* unbesiegbar* '
        'los+geht+s auf+geht+s vollgas* power* mut mutig* gib+gas dreh+auf '
        'hart harte harter durchdreh* rock rocken rockt volle+kraft zerstor* '
        'verdammt* fieber* ausrast* ausflipp* hass hasst hasse hassen gehasst',
  },
  other: 'heute+abend oh+gott mein+gott gott+sei+dank fallt+mir',
  not: 'nicht nie niemals nimmer kein keine keinen keiner keinem keins ohne',
  notAfter: 'nicht nie niemals',
  undo: 'aufhoren hor stopp vergiss vergessen nur',
  turn: 'aber wenn weil sondern doch als denn wie was wo warum wer ob',
);
