import '../song_words.dart';

/// With some Neapolitan, which many Italian songs are in.
const italian = SongLanguage(
  telling: 'che non gli sono piu perche questo questa nel nella della anche '
      'ho hai ci quello tutto mio mia tuo tua di io cosi',
  things: {
    SongThing.fire: 'fuoco fuochi infuocat* fiamm* bruci* brucer* incend* '
        'arde ardi ardo ardono ardere ardente ardenti falo brace braci rogo '
        'roghi lava vulcano vulcani scintilla scintille accendino infiamm* '
        'torcia torce ffuoco drago draghi',
    SongThing.candle: 'candela candele candelina candeline lanterna lanterne '
        'lume lumi lumino lumini',
    SongThing.storm: 'fulmin* lampo lampi tuono tuoni tuona tempest* '
        'temporale temporali saetta saette burrasca uragano uragani bufera '
        'bufere tornado ciclone cicloni',
    SongThing.rain: 'piogg* piov* chiove chiov* diluvio diluvia ombrello '
        'ombrelli pozzanghera pozzanghere acquazzone grandine',
    SongThing.snow: 'neve nevi nevic* nevos* innevat* ghiacci* gelo gelid* '
        'congel* freddo fredda freddi fredde inverno inverni invernal* brina '
        'fiocco+di+neve fiocchi+di+neve pupazzo+di+neve bufera+di+neve',
    SongThing.sunrise: 'alba albe aurora mattino mattina mattine mattini '
        'risveglio risvegli* svegli* buongiorno nuovo+giorno',
    SongThing.sun: 'sole solare soleggiat* assolat*',
    SongThing.sunset: 'tramont* sera sere serata serate crepuscolo imbrunire',
    SongThing.moon: 'luna lune lunare lunari plenilunio chiaro+di+luna',
    SongThing.stars: 'stella stelle stellato stellata stellati stellare '
        'stellina stelline costellazion* cometa comete meteora meteore astro '
        'astri firmamento polvere+di+stelle',
    SongThing.space: 'spazio spaziale spaziali astronav* astronaut* pianeta '
        'pianeti galassi* universo universi cosmo cosmic* razzo razzi orbita '
        'marte marzian* alieno alieni satellite satelliti gravita ufo '
        'via+lattea saturno giove',
    SongThing.rainbow: 'arcobaleno arcobaleni colori colorat* colora colorare '
        'coloriamo multicolor* caleidoscopio colore',
    SongThing.cloud: 'nuvol* nube nubi grigi*',
    SongThing.smoke: 'fumo fumi fuma fumare fumando fumiamo sigarett* nebbi* '
        'foschia vapore cenere ceneri',
    SongThing.wind: 'vento brezza soffio soffia soffiano scirocco maestrale '
        'tramontana ventata',
    SongThing.sky: 'cielo cieli orizzont*',
    SongThing.heaven: 'paradis* angelo angeli angelic* aureola divin* eden '
        'celestial* anima anime dio dea preghier* pregare signore madonna '
        'santo santa santi chiesa chiese benedi*',
    SongThing.hell: 'inferno inferni infernal* diavolo diavoli diavola demone '
        'demoni demonio satana',
    SongThing.sea: 'mare mari onda onde oceano oceani spiaggia spiagge riva '
        'rive scogli* marea maree nave navi barca barche barchetta vele '
        'marinai* isola isole sirena sirenetta delfin* balen* squalo squali '
        'pesce pesci pesciolin* conchigli* pirata pirati naufrag* tsunami '
        'laguna molo salsedine gabbian* mar',
    SongThing.water: 'acqua acque fiume fiumi ruscell* cascata cascate lago '
        'laghi fontan* goccia gocce anneg* affogo affogare affogato nuoto '
        'nuota nuotare nuotando tuffo tuffi tuffa* tuffi* bolla bolle piscina '
        'bagnat* sorgente torrente rugiada alluvione',
    SongThing.forest: 'foresta foreste bosco boschi giungla albero alberi '
        'foglia foglie prato prati giardin* erba erbe campi collin* pini '
        'querci* valle valli ulivi rami radici cespugli* edera savana '
        'montagn* monte monti',
    SongThing.flowers: 'fiore fiori fior fiorellin* fioris* fiorir* fiorit* '
        'sbocci* rose margherite petalo petali tulipan* primaver* farfall* '
        'papaver* ginestra gigli giglio orchide* gelsomin* mimosa mimose '
        'ciliegi sciure mughetto',
    SongThing.autumn: 'autunn* foglie+secche foglie+morte foglie+gialle '
        'castagne',
    SongThing.desert: 'desert* sabbi* sahara duna dune cammell* oasi miraggi* '
        'cactus',
    SongThing.summer: 'estate estati estiv* caldo calda caldi calde calore '
        'ferragosto afa bollent* ombrellon* sudore sudat* tropical* tropici '
        'bikini vacanz* luglio agosto',
    SongThing.night: 'nott* nuttata buio bui buia buie oscur* mezzanotte '
        'ombra ombre nero nera neri nere tenebr* scuro scura scuri scure '
        'eclissi blackout spegni+la+luce spegni+le+luci spengo+la+luce '
        'spegnere+la+luce luci+spente luce+spenta a+luci+spente',
    SongThing.light: 'luce luci brill* splende splendi splendono splendere '
        'splendev* splendente splendenti illumin* lampad* baglior* luccic* '
        'scintill* raggio raggi fari riflettor* neon abbagli* lucciol* '
        'lucent* luminos* glitter laser',
    SongThing.city: 'citta metropoli grattaciel* lampion* quartiere quartieri '
        'palazzi milano roma napoli torino venezia palermo parigi londra '
        'new+york hollywood',
    SongThing.road: 'strada strade autostrad* macchina macchine automobil* '
        'moto motorino vespa guidare guidando guido treno treni binari* '
        'stazion* viaggio viaggi viaggiar* viaggiando viaggiamo autobus taxi '
        'ruota ruote motore motori biciclett* bici valigi* semafor* ferrari '
        'lamborghini traffico chilometri camion corriera',
    SongThing.home: 'casa case casetta focolare',
    SongThing.fireworks: 'fuochi+d+artificio fuoco+d+artificio '
        'fuochi+artificiali petardo petardi',
    SongThing.explosion: 'esplod* esplos* bomba bombe boom bum bang dinamite '
        'scoppi* granata granate detona* eruzion* schiant* frantum* tritolo '
        'mina mine',
    SongThing.electric: 'elettri* elettro* scossa scosse cortocircuit* '
        'corto+circuito voltaggio volt robot alta+tensione',
    SongThing.siren: 'sirene allarm* polizi* carabinier* ambulanz* emergenz* '
        'pericol* sos pompier*',
    SongThing.photo: 'foto fotograf* polaroid istantane* flash selfie '
        'paparazz* telecamer*',
    SongThing.diamond: 'diamant* cristall* gioiell* perla perle gemme vetro '
        'vetri specchi* specchio',
    SongThing.crown: 'corona corone il+re un+re mio+re regina regine '
        'principess* principe principi trono castell* regno regni imperator* '
        'impero maesta cavalier* reggia',
    SongThing.money: 'soldi denaro euro dollar* ricco ricca ricchi ricche '
        'ricchezz* monet* milionari* miliardari* contanti banconot* lire '
        'quattrini portafogl*',
    SongThing.magic: 'magia magie magic* mago maghi maga incantesim* incanto '
        'incanta incantat* fata fatina unicorn* miracol* fiaba fiabe favola '
        'favole sortilegi* abracadabra abra+cadabra ipnoti* pozion*',
    SongThing.ghost: 'fantasm* mostro mostri mostruos* vampir* zombie strega '
        'streghe stregat* halloween scheletr* incubo incubi spettro spettri '
        'cimiter* teschi* lupo+mannaro uomo+nero',
    SongThing.poison: 'veleno veleni velenos* avvelen* tossic* radioattiv* '
        'serpente serpenti vipera vipere acido acida',
    SongThing.christmas: 'natale natali natalizi* renna renne slitta presepe '
        'vischio befana panettone santa+claus albero+di+natale',
    SongThing.bell: 'campana campane campanell* campanil* rintocc* din+don',
    SongThing.clock: 'orologi* lancett* tic tac tic+tac clessidra '
        'conto+alla+rovescia',
    SongThing.music: 'musica musiche musical* canzon* canta canti cantare '
        'cantando cantiamo cantano cantav* canter* cantami canto melodi* '
        'chitarr* pianoforte violin* tambur* sassofono tromba trombe radio '
        'orchestr* ritmo ritmi coro cori ritornell* stereo dj suona suono '
        'suoni suonare suonano suonando concert* fisarmonic* mandolin* '
        'armonica serenat* rock+n+roll rock+and+roll',
    SongThing.dance: 'balla balli ballo ballare ballando balliamo ballano '
        'ballero ballav* balleremo ballerin* ballato ballami balera danza '
        'danze danzare danzando danzano danziamo festa feste festeggi* '
        'discotec* disco party complean* carneval* tango valzer samba salsa '
        'mambo rumba twist tarant* bachata reggaeton coriandoli brindiamo '
        'brindare scaten*',
    SongThing.jump: 'salta salti salto saltare saltando saltiamo saltano '
        'saltell* rimbalz* balza balzo balzi',
    SongThing.clap: 'batti+le+mani battete+le+mani battiamo+le+mani '
        'battere+le+mani applaus* applaud* mani+in+alto su+le+mani '
        'batti+un+cinque',
    SongThing.run: 'corri corro corre corrono correre correndo corriamo '
        'correv* corsa corse scapp* fuga fugge fuggi fuggo fuggire fuggono '
        'insegu* veloc* rincorr* galopp* sfrecci*',
    SongThing.fly: 'vola voli volo volare volando voliamo volano volava* '
        'volavo volavi volato volero volera voleremo volai ali piuma piume '
        'uccell* rondin* aquila aquile colomb* aereo aerei aeroplan* aquilon* '
        'mongolfier* palloncin* decoll* paracadut* falco falchi usignol* '
        'passerott* libellul*',
    SongThing.fight: 'guerra guerre guerrier* battagli* lotta lotte lottare '
        'lottando lottiamo combatt* soldat* esercit* spada spade pistol* '
        'fucil* proiettil* rivoluzion* ribell* nemico nemici nemica pugno '
        'pugni vittori* campion* sfida sfide sparo sparare cannoni trincea '
        'eroe eroi eroina supereroe supereroi superman',
    SongThing.world: 'mondo mondi mappamondo',
    SongThing.eyes: 'occhi occhio sguard* ciglia occhiat*',
    SongThing.fall: 'cade cadi cado cadere cadono cadendo caddi cadde caduto '
        'caduta caduti cadute cadro cadra precipit* croll* inciamp*',
    SongThing.rise: 'salire salgo salgono salendo saliamo salita arrampic*',
    SongThing.spin: 'gira giri girare giro girano girando giriamo girotondo '
        'giostr* trottol* vortic* capriol*',
    SongThing.phone: 'telefon* cellular* squill* messaggi messaggio',
    SongThing.beast: 'leone leoni leonessa tigre tigri lupo lupi pantera '
        'pantere leopard* dinosaur* ruggi* bestie belve orso orsi gorilla',
    SongThing.breath: 'respir* fiato ossigeno sospir*',
    SongThing.shiver: 'brivid* tremo trema tremi tremano tremare tremando '
        'tremant* tremav* terremot* pelle+d+oca',
    SongThing.walk: 'cammin* passeggi* passi marcia marciare marciando orme '
        'impront* vagabond* passo+dopo+passo',
    SongThing.heart: 'cuore cuori cuoricin* core amore amori ammore amor amo '
        'ama amano amarti amarsi amarmi amarci amarla amarlo amata amato '
        'amati amando amav* amiamo amero amerai amera ameremo innamor* '
        'nnammur* ti+amo tesoro amante amanti passion* romantic* '
        'san+valentino affetto',
    SongThing.heartbeat: 'batticuore battito battiti palpit* pulsa pulsazion* '
        'cuore+batte cuore+che+batte cuore+mi+batte batte+il+cuore '
        'batte+il+mio+cuore cuori+che+battono adrenalina batte+forte',
    SongThing.kiss: 'baci* bacer* labbra',
    SongThing.tears: 'lacrim* piang* pianto pianti piansi singhiozz* chiagn* '
        'cuore+infranto cuore+spezzato cuori+infranti',
    SongThing.smile: 'sorri* ridere rido ridi ride ridono ridendo ridiamo '
        'ridev* risat* felic* gioia gioie allegr*',
    SongThing.dream: 'sogn* dormi dormire dormo dorme dormono dormiamo '
        'dormendo dormiv* dormiro addorment* ninna+nanna buonanotte sonno '
        'sonni cuscin*',
    SongThing.silence: 'silenzi* zitto zitta zitti zitte sussurr* bisbigli* '
        'sottovoce tace tacere tacciono',
    SongThing.sweet: 'dolce dolci dolcezz* dolcissim* zuccher* caramell* '
        'cioccolat* miele torta torte gelato gelati biscott* marmellat* '
        'vaniglia nutella cannella lecca+lecca pasticcin* panna+montata',
    SongThing.wine: 'vino vini champagne spumante prosecco calice calici '
        'whisky vodka tequila rum birra birre gin cocktail* ubriac* spritz',
    SongThing.red: 'rosso rossa rossi rosse rossett* sangue sanguin* '
        'scarlatt* rubino rubini ciliegia ciliegie fragol* pomodor* '
        'peperoncin* arrossi*',
    SongThing.yellow: 'giallo gialla gialli gialle limon* banana banane '
        'girasol* canarin* pulcin* api',
    SongThing.orange: 'arancion* arancio arance arancia ambra albicocc* '
        'carota carote mandarin* zucca zucche',
    SongThing.green: 'verde verdi smerald* rana rane ranocchi* coccodrill* '
        'menta trifogli* lattuga giada',
    SongThing.blue: 'blu blue azzurr* celeste celesti zaffir* turchese '
        'turchesi turchin* indaco puffo puffi',
    SongThing.pink: 'rosa fenicotter* fucsia',
    SongThing.purple: 'viola lilla lavanda glicine ametista violett* uva '
        'melanzan*',
    SongThing.white: 'bianc* candid* latte avorio cigno cigni',
    SongThing.silver: 'argent* metallo metalli metallic* acciaio ferro '
        'platino',
    SongThing.gold: 'oro dorat* tesori',
  },
  feelings: {
    SongFeeling.joy: 'divert* urra spensierat* entusias* liberta libero '
        'libera liberi leggero leggera leggeri sereno serena sereni che+bello '
        'che+bella bella+vita dolce+vita voglia+di+vivere contento contenta '
        'contenti euforia scherz* gioco giocare giochi giochiamo giocando '
        'meraviglios* fantastic* stupend* favolos* viva tutto+bene amico '
        'amici amica amiche amicizia che+meraviglia vivere+la+vita giocattol*',
    SongFeeling.sorrow: 'triste tristi tristezz* sola soli solitudin* '
        'solitari* da+solo mi+sento+solo sono+solo senza+te senza+di+te '
        'senza+di+me senza+lei senza+lui mi+manchi mi+manca mi+mancher* '
        'ti+manco manchi mancanza addio addii dolor* fa+male fai+male '
        'farmi+male farti+male faceva+male soffr* sofferen* ferit* nostalg* '
        'malincon* rimpian* rimors* perso persa persi perdut* morire muoio '
        'muori muore morto morta morti morte vuoto vuota vuoti te+ne+vai '
        'me+ne+vado se+ne+va andata+via andato+via andare+via lasciat* paur* '
        'disperat* delus* pena pene amaro amara amarezz* cicatric* crisi '
        'fallit* sconfitt* spezzat* distrutt* abbandon* infelic* noia stanco '
        'stanca lontan* dimentic* scusa scusami perdonami perdonare colpa '
        'colpe bugia bugie bugiard* gelosi* sto+male stai+male stare+male '
        'star+male sta+male prigione croce fragile fragili',
    SongFeeling.love: 'insieme abbracci* string* stretta stretto tener* '
        'carezz* accarezz* con+te accanto+a+te vicino+a+te ti+voglio '
        'voglio+te solo+te bellissim* spos* per+sempre tutta+la+vita eterno '
        'eterna eternita mano+nella+mano resta+con+me stai+con+me noi+due '
        'desider* vita+mia voglio+bene bene+a+te mi+vuoi sei+bella sei+bello '
        'quanto+sei+bella come+sei+bella bellezza prezios* sincer* fidati',
    SongFeeling.energy: 'forza forte forti potent* potenz* coraggi* grid* '
        'urla urlo urlare urlando urli urlano rabbi* arrabbi* furi* pazz* '
        'folli* folle impazz* matto matta matti casino volume energi* spacc* '
        'rompe odio odi odiare odiarti vendetta selvagg* invincibil* andiamo '
        'ring duro dura duri mitra botte spericolat* esagerat* frega fregare',
  },
  other: 'che+diavolo come+diavolo cosa+diavolo mio+dio oh+dio dio+mio '
      'in+giro signore+e+signori vale+la+pena valga+la+pena valsa+la+pena '
      'valeva+la+pena santo+domingo',
  not: 'non senza mai nessun nessuna nessuno neanche nemmeno neppure',
  undo: 'smettere smetti smetto smette smettiamo smettero fermare fermarti '
      'fermarmi fermi ferma finire finisce finira finisca dimenticare '
      'dimenticarti scordare scordarti solo soltanto spegnere spegni spegnete',
  turn: 'ma se quando perche pero mentre come quanto quanta quanti quante '
      'quant dove chi',
);
