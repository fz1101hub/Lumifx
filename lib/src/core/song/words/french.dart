import '../song_words.dart';

const french = SongLanguage(
  telling: 'je les des est pas et dans pour sur moi toi mon avec vous nous '
      'qui elle suis tout ne ca cest',
  things: {
    SongThing.fire: 'feu feux flamm* flamb* brul* incendi* braise braises '
        'volcan* etincelle etincelles torche* brasier allumer allume allumons '
        'allumez allumett* enflamm* dragon dragons',
    SongThing.candle: 'bougie bougies chandell* lantern* cierge*',
    SongThing.storm: 'foudr* tonner* eclair eclairs orag* tempet* ouragan* '
        'tornad* cyclon*',
    SongThing.rain: 'pluie pluies pluvieu* pleut pleuv* averse* paraplui* '
        'flaque* deluge bruine',
    SongThing.snow: 'neige neiges neiger neigeait glace glaces glacon* '
        'glacial* glacier* flocon* gele geler gelee hiver* froid* givre '
        'verglas congel* bonhomme+de+neige',
    SongThing.sunrise: 'aube aurore* matin matins matinee reveil* bonjour '
        'lever+du+soleil lever+du+jour nouveau+jour jour+se+leve',
    SongThing.sun: 'soleil* ensoleill* solair*',
    SongThing.sunset: 'crepuscul* soir soirs coucher+du+soleil '
        'coucher+de+soleil couchers+de+soleil soleil+couchant',
    SongThing.moon: 'lune lunes lunair* clair+de+lune',
    SongThing.stars: 'etoil* constellation* comete* astre astres '
        'etoile+filante etoiles+filantes',
    SongThing.space: 'espace fusee fusees planet* galaxi* univers cosmos '
        'cosmique* astronaut* cosmonaut* orbite extraterrestr* martien* '
        'voie+lactee apesanteur soucoup* satellit*',
    SongThing.rainbow: 'arc+en+ciel arcs+en+ciel couleurs coloree colories '
        'multicolor* kaleidoscop* couleur',
    SongThing.cloud: 'nuage nuages nuageu* gris grise grises',
    SongThing.smoke: 'fumee* fume fumer fumes brouillard* brume* cendre '
        'cendres cigarett* clope clopes vapeur*',
    SongThing.wind: 'vent vents la+brise une+brise souffle souffler souffles '
        'mistral bourrasqu* rafale*',
    SongThing.sky: 'ciel cieux horizon*',
    SongThing.heaven: 'paradis ange anges angeliq* divin divine eden celest* '
        'ame ames dieu prier prie prieres priere eglise* beni benie saint',
    SongThing.hell: 'enfer enfers infernal* diable* diaboliq* demon demons '
        'satan lucifer',
    SongThing.sea: 'mer mers maree marees vague vagues ocean* plage plages '
        'rivage* rive rives bateau* navire* voiles voilier* ile iles sirene '
        'sirenes dauphin* balein* requin* poisson* marin marins matelot* '
        'pirate* coquillag* corail ecume lagon naufrag* mouett* sous+marin',
    SongThing.water: 'eau eaux rivier* ruisseau* fleuv* cascad* lac lacs '
        'fontain* goutte gouttes noyer noie noient noye nager nage nages '
        'nageais plong* bulle bulles piscine* inond* mouill*',
    SongThing.forest: 'foret forets arbre* jungle jardin* herbe herbes '
        'prairi* les+bois campagne* chene* racines palmier* collin* vallee* '
        'feuillag* branches montagn* sommet sommets',
    SongThing.flowers: 'fleur* fleuri* roses petal* printemps papillon* '
        'marguerites tulip* bouquet* coquelicot* muguet jasmin eclore eclos* '
        'pivoin* orchide* bourgeon*',
    SongThing.autumn: 'automn* feuilles+mortes feuille+morte',
    SongThing.desert: 'desert deserts desertiq* sable sables dune dunes '
        'sahara oasis chameau* mirage* cactus',
    SongThing.summer: 'l+ete d+ete cet+ete un+ete canicul* chaleur* chaud* '
        'tropiq* tropical* vacances aout juillet sueur* bikini',
    SongThing.night: 'nuit nuits nocturn* noir noire noirs noires noirceur '
        'obscur* sombr* minuit ombre ombres tenebr* eclipse* '
        'eteins+la+lumiere eteindre+la+lumiere eteint+la+lumiere '
        'eteins+les+lumieres lumiere+eteinte lumieres+eteintes',
    SongThing.light: 'lumier* lumineu* brill* lueur* luit luire luisant* '
        'eclaire eclaires eclairer eclairent etincelant* scintill* phare '
        'phares projecteur* neon neons lampe lampes luciol* illumin* '
        'paillett* rayon rayons ebloui* laser*',
    SongThing.city: 'ville villes metropol* gratte+ciel gratte+ciels rue rues '
        'boulevard* avenue* quartier* trottoir* reverber* lampadair* paris '
        'paname marseille new+york londres bruxelles hollywood banlieu*',
    SongThing.road: 'route routes autorout* voitur* conduire conduis le+train '
        'un+train trains gare gares voyag* valis* moto motos velo velos bus '
        'taxi metro moteur* roue roues kilometr* bagnol* rouler roule roulent '
        'roulait camion* feu+rouge',
    SongThing.home: 'maison* chez+moi chez+nous chez+toi',
    SongThing.fireworks: 'feu+d+artifice feux+d+artifice petard*',
    SongThing.explosion: 'explos* bombe bombes boum boom bang dynamit* '
        'eclater eclatent grenade* deton* fracas* percut*',
    SongThing.electric: 'electri* electro* voltag* court+circuit robot robots '
        'decharg* haute+tension',
    SongThing.siren: 'alarm* polic* ambulanc* urgenc* danger* pompier* sos '
        'gyrophar* alert* flic flics',
    SongThing.photo: 'photo* camera* flash flashs flashes polaroid* selfie* '
        'paparazzi',
    SongThing.diamond: 'diamant* cristal cristaux bijou bijoux perle perles '
        'joyau* miroir* vitre vitres pierres+precieuses',
    SongThing.crown: 'couronn* roi rois reine reines princess* prince princes '
        'trone chateau* royaum* empire empires empereur majest* royal royale '
        'palais',
    SongThing.money: 'argent fric thune* billets euro euros dollar* riche '
        'riches richess* monnaie millionnair* milliardair* cash oseille',
    SongThing.magic: 'magi* enchant* fee fees licorn* miracl* potion* envout* '
        'ensorcel* hypnoti* abracadabra baguette+magique',
    SongThing.ghost: 'fantom* monstr* vampir* zombi zombie* sorcier* '
        'halloween squelett* cauchemar* spectre* cimetier* loup+garou hante '
        'hantee hanter hantent hantise',
    SongThing.poison: 'poison* venin* veneneu* toxiq* toxic radioacti* '
        'serpent* vipere* acide* empoison*',
    SongThing.christmas: 'noel noels pere+noel renne rennes traineau* sapin* '
        'creche houx guirland* reveillon petit+papa+noel',
    SongThing.bell: 'cloche cloches clochett* carillon* grelot* ding+dong '
        'din+don',
    SongThing.clock: 'horlog* tic+tac aiguilles pendul* sablier* '
        'compte+a+rebours chrono*',
    SongThing.music: 'musiq* musical* chanson* chante chanter chantes '
        'chantent chantons chantait chantais chant chants chanteu* melodi* '
        'guitar* piano* violon* tambour* trompet* radio* rythm* orchestr* '
        'choeur* chœur* refrain* dj rock+n+roll accordeon* concert* saxo* '
        'symphoni*',
    SongThing.dance: 'danse danser danses dansent dansons dansant dansante '
        'dansait dansais danseu* danserai dansera dansez fete fetes feter '
        'fetons fetard* soiree* disco discothequ* valse valses valser tango '
        'salsa samba zouk twist carnaval* anniversair* bal bals cabaret* '
        'bouge bouger bougez trinqu* celebr*',
    SongThing.jump: 'saute sauter sautes sautent sautons sautez sautill* saut '
        'sauts bondi* rebondi*',
    SongThing.clap: 'tape+des+mains tapez+des+mains tape+dans+tes+mains '
        'tapez+dans+vos+mains frappe+des+mains frappez+des+mains '
        'frappe+dans+tes+mains frappez+dans+vos+mains applaud* mains+en+l+air '
        'les+mains+en+haut',
    SongThing.run: 'courir coure courons courez courait courais courent '
        'course courses fuir fuis fuit fuyons fuite echapp* vite vitess* '
        'poursui* galop* rapid*',
    SongThing.fly: 'vole voler volent volait volais volerai volera volons '
        'envol* aile ailes oiseau* aigle* colomb* hirondel* avion* plume '
        'plumes planer ballons montgolfier* flotte flotter flottent '
        'rossignol* decoll* parachut* cerf+volant cerfs+volants',
    SongThing.fight: 'guerr* bataill* combat* lutte luttes lutter luttons '
        'soldat* armee armees epee epees fusil* pistolet* balles ennemi* '
        'revolution* rebell* revolt* victoir* champion* bagarr* duel duels '
        'heros heroine* superheros',
    SongThing.world: 'monde mondes planisphere',
    SongThing.eyes: 'yeux regard regards oeil œil prunelle*',
    SongThing.fall: 'tombe tomber tombes tombent tombait tombee tombai '
        'tombera chute chuter chutes trebuch* effondr* ecroul*',
    SongThing.rise: 'monter monte montent montons montait grimp* s+elever '
        's+eleve',
    SongThing.spin: 'tourne tourner tournes tournent tournait tournons '
        'tourbillon* manege* carrousel ronde toupie* pirouett*',
    SongThing.phone: 'telephon* portable sonnerie* repondeur',
    SongThing.beast: 'lion lions lionne tigre* loup loups louve panthere* '
        'rugi* dinosaur* fauve* ours gorille* bete+feroce',
    SongThing.breath: 'respir* soupir* oxygene haleine',
    SongThing.shiver: 'trembl* frisson* seisme*',
    SongThing.walk: 'marche marcher marches marchais marchait marchent '
        'marchons marchant pas+a+pas promen* balad* empreinte*',
    SongThing.heart: 'cœur* coeur* amour* amoureu* aime aimes aimer aiment '
        'aimons aimais aimait aimerai aimera aimee cheri cherie adore adorer '
        'adores amant amants passion* romantiq* romanc* tomber+amoureux '
        'tombe+amoureux tombee+amoureuse',
    SongThing.heartbeat: 'battement* cœur+bat coeur+bat cœur+qui+bat '
        'coeur+qui+bat cœur+battant coeur+battant palpit* pulsation* '
        'adrenalin* boum+boum',
    SongThing.kiss: 'baisers un+baiser ton+baiser bisou* embrass* levres',
    SongThing.tears: 'larme larmes pleur* sanglot* chagrin* cœur+brise '
        'coeur+brise',
    SongThing.smile: 'sourir* souri souriait sourient sourit rire rires '
        'rigol* heureu* bonheur* joie joies joyeu*',
    SongThing.dream: 'reve reves rever revais revait revons revant reveu* '
        'dormir dors dort dorment dormait dormi endor* berceus* sommeil* '
        'oreiller* bonne+nuit songe songes dodo',
    SongThing.silence: 'silenc* chut chuchot* murmur* tais+toi taire muet '
        'muette sans+bruit',
    SongThing.sweet: 'sucre sucres sucree* bonbon* miel caramel* chocolat* '
        'gateau* douceur* vanill* confitur* barbe+a+papa biscuit* macaron* '
        'sucett* cannelle',
    SongThing.wine: 'vin vins champagne bordeaux whisky vodka rhum tequila '
        'biere bieres ivre ivres ivresse cocktail*',
    SongThing.red: 'rouge rouges rougi* sang sanglant* saigne* ecarlat* rubis '
        'cerise* fraise* framboise* tomat*',
    SongThing.yellow: 'jaun* citron citrons citronnad* banan* tournesol* '
        'poussin* canari* abeill*',
    SongThing.orange: 'orange oranges ambre abricot* mandarin* carott* '
        'citrouill*',
    SongThing.green: 'vert verte verts vertes emeraud* grenouill* crocodil* '
        'menthe jade trefle* verdur*',
    SongThing.blue: 'bleu* azur* saphir* turquois* indigo schtroumpf*',
    SongThing.pink: 'rose flamant* fuchsia',
    SongThing.purple: 'violet violette violets violettes mauv* lilas lavande '
        'pourpr* amethyst* raisin*',
    SongThing.white: 'blanc blancs blanch* lait ivoire cygne*',
    SongThing.silver: 'argente argentee argentes metal metalliq* acier '
        'platine chrome',
    SongThing.gold: 'd+or en+or l+or dore doree dores dorees tresor*',
  },
  feelings: {
    SongFeeling.joy: 'amus* chouett* genial* merveill* formidabl* fantastiq* '
        'libre libres liberte insouci* belle+vie vive vivons extas* delir* '
        'jouer jouons chance hourra youpi super extraordinair* leger legere '
        'content contente contents tout+va+bien ami amis amie amies copain '
        'copains espoir* youhou',
    SongFeeling.sorrow: 'triste* tristess* seul seule seuls seules solitud* '
        'solitair* sans+toi sans+lui sans+elle sans+vous sans+nous adieu* '
        'douleur* douloureu* fait+mal fais+mal avoir+mal ai+mal si+mal '
        'souffr* blesse* tu+me+manques me+manque me+manques te+manque perdu* '
        'perdre mourir meurs meurt mort morte morts vide vides nostalgi* '
        'melancoli* regret* oubli* peur peurs detruit* desesp* tu+pars '
        't+en+vas m+en+vais es+parti est+parti es+partie quitt* abandonn* '
        'amer amere cicatri* peine peines malheur* deprim* probleme* '
        'mensonge* menteur* pardonne+moi pardon jaloux jalouse jalousie '
        'trahi* loin+de+toi',
    SongFeeling.love: 'ensemble tendr* doux douce doucement caress* tes+bras '
        'mes+bras serre+moi avec+toi pour+toi pres+de+toi contre+moi '
        'pour+toujours mariage marier epous* desir* besoin+de+toi '
        'envie+de+toi toi+et+moi eternel* eternite a+deux ton+corps ta+peau '
        'belle precieu* reste+avec+moi pres+de+moi',
    SongFeeling.energy: 'force forces fort forte forts puissan* cri cris crie '
        'crier crient crions hurl* rage enrag* coler* furieu* furie fou fous '
        'folle folles folie* dingu* energi* sauvag* invincibl* haine* detest* '
        'a+fond allez on+y+va cass* courag* brut* dur dure monte+le+son '
        'putain merde vas+y',
  },
  other: 'en+train ce+soir un+pas tout+le+monde du+monde mon+dieu '
      'vaut+la+peine a+peine pas+la+peine',
  not: 'ne n sans pas jamais aucun aucune ni',
  notAfter: 'pas',
  undo: 'arrete arreter arretes oublie oublier oublies seulement cesse cesser',
  turn: 'mais quand car si comme alors que qu combien',
);
