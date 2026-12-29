import '../song_words.dart';

const spanish = SongLanguage(
  telling: 'el los las una y yo pero muy estoy eres quiero cuando porque es '
      'soy hay conmigo contigo esta',
  things: {
    SongThing.fire: 'fuego fuegos arde arden arder ardiendo ardient* ardo '
        'ardes quem* incendi* hoguera hogueras en+llamas chispa chispas brasa '
        'brasas volcan volcanes lava antorcha* fogata candela encend* '
        'enciend* dragon dragones candente',
    SongThing.candle: 'vela velas farol faroles farolito',
    SongThing.storm: 'rayo rayos trueno truenos tormenta tormentas relampag* '
        'tempestad* huracan* tornado ciclon ciclones',
    SongThing.rain: 'lluvi* llueve llueven llueva llov* aguacero* diluvio '
        'paraguas charco charcos chaparron',
    SongThing.snow: 'nieve nieves nieva nevar nevando nevada hielo hielos '
        'frio fria frios frias invierno inviernos congel* escarcha glaciar* '
        'muneco+de+nieve',
    SongThing.sunrise: 'amanec* aurora alba madrugada* la+manana despiert* '
        'despert* buenos+dias nuevo+dia',
    SongThing.sun: 'sol soles solead* rayo+de+sol rayos+de+sol luz+del+sol',
    SongThing.sunset: 'atardecer* ocaso crepusculo anochec* puesta+de+sol '
        'puesta+del+sol',
    SongThing.moon: 'luna lunas luz+de+luna luz+de+la+luna',
    SongThing.stars: 'estrella* estrellit* constelacion* cometa cometas '
        'lucero luceros astro astros',
    SongThing.space: 'espacio espacial* astronaut* planeta* galaxi* universo '
        'universos cosmos cosmic* cohete cohetes orbita marte marcian* '
        'extraterrestre* alienigena* via+lactea gravedad ovni satelite* '
        'saturno nave+espacial',
    SongThing.rainbow: 'arcoiris arco+iris colores colorid* multicolor '
        'caleidoscopio color',
    SongThing.cloud: 'nube nubes nublad* gris grises',
    SongThing.smoke: 'humo humos fumar fumando fumo fuma fumas niebla neblina '
        'ceniza cenizas cigarro cigarros cigarrillo* bruma vapor',
    SongThing.wind: 'viento* brisa* vendaval soplo sopla soplan ventarron',
    SongThing.sky: 'cielo cielos horizonte*',
    SongThing.heaven: 'paraiso* angel angeles angelit* angelical divino '
        'divina eden celestial* aureola gloria alma almas dios rezar rezo '
        'rezando bendi* iglesia santo santa oracion oraciones',
    SongThing.hell: 'infierno* infernal diablo* diabla diablit* demonio* '
        'satanas lucifer',
    SongThing.sea: 'mar mares marea mareas ola olas oceano* playa playas '
        'orilla orillas barco barcos barca barquit* velero isla islas islita '
        'sirena sirenas delfin* ballena* tiburon* pez peces pescadit* '
        'mariner* pirata* caribe surf coral corales caracola* arrecife '
        'gaviota* naufrag* muelle malecon mediterraneo',
    SongThing.water: 'agua aguas rio rios arroyo* cascada* lago lagos gota '
        'gotas ahog* nadar nadando piscina* burbuj* mojad* mojar inundacion* '
        'manantial',
    SongThing.forest: 'bosque* selva* arbol arboles arbolit* hojas jardin* '
        'hierba cesped prado prados campos palmera* pino pinos jungla ramas '
        'raices montana montanas monte montes cerro cerros',
    SongThing.flowers: 'flor flores florec* florecit* rosas rosal margaritas '
        'petalo* primavera* maripos* tulipan* clavel* amapola* jazmin* '
        'orquidea* azucena*',
    SongThing.autumn: 'otono otonal hojas+secas hojas+muertas',
    SongThing.desert: 'desierto* arena arenas duna dunas oasis sahara '
        'camello* espejismo* cactus',
    SongThing.summer: 'verano* caliente* calor caluros* tropical* tropico '
        'sudor sudando sudar bikini vacacion* agosto julio',
    SongThing.night: 'noche noches nochecit* nocturn* oscur* medianoche '
        'sombra sombras negro negra negros negras tiniebl* eclipse '
        'apaga+la+luz apagar+la+luz apago+la+luz apaga+las+luces luz+apagada '
        'luces+apagadas apagon',
    SongThing.light: 'luz luces lucecit* brill* resplandec* resplandor '
        'destell* ilumin* alumbr* reluc* reflector* faro faros neon lampara* '
        'bombill* luciernag* laser luminos* fulgor deslumbr*',
    SongThing.city: 'ciudad* rascacielos barrio* calle calles callejon* '
        'avenida* farola* nueva+york madrid barcelona habana miami medellin '
        'bogota hollywood',
    SongThing.road: 'carretera* camino caminos autopista* coche coches carro '
        'carros moto motos manejando conducir conduciendo tren trenes viaje '
        'viajes viajar viajando viajer* rueda ruedas motor motores biciclet* '
        'bici taxi autobus camion* kilometro* ferrari lamborghini bugatti '
        'maleta* semaforo*',
    SongThing.home: 'casa casas casita hogar hogares',
    SongThing.fireworks: 'fuegos+artificiales fuego+artificial petardo* '
        'pirotecni*',
    SongThing.explosion: 'explot* explos* bomba bombas boom bum bang dinamita '
        'estall* granada* deton* revent* choque choques',
    SongThing.electric: 'electri* chispazo voltaje cortocircuito robot robots '
        'alta+tension enchuf*',
    SongThing.siren: 'alarma* policia* ambulancia* emergencia* peligro* sos '
        'bomberos patrulla* alerta',
    SongThing.photo: 'foto fotos fotograf* camara* flash selfie* polaroid '
        'retrato* paparazzi instantanea*',
    SongThing.diamond: 'diamante* cristal cristales joya joyas perla perlas '
        'gema gemas espejo espejos vidrio vidrios',
    SongThing.crown: 'corona coronas rey reyes reina reinas princes* '
        'principe* trono* castillo* reino reinos imperio emperador majestad '
        'palacio*',
    SongThing.money: 'dinero billete* dolar dolares euro euros millonari* '
        'moneda* riqueza* fortuna cash',
    SongThing.magic: 'magia magic* mago magos hechiz* embruj* encantamiento* '
        'hada hadas unicorni* milagro* varita pocion* hipnoti* abracadabra',
    SongThing.ghost: 'fantasm* monstruo* vampir* zombi zombie* zombis bruja '
        'brujas brujit* halloween esquelet* calavera* espectro* cementerio* '
        'pesadilla* hombre+lobo',
    SongThing.poison: 'veneno* venenos* envenen* toxic* radiactiv* '
        'radioactiv* serpiente* vibora* culebra* acido acida',
    SongThing.christmas: 'navidad* navide* papa+noel santa+claus reno renos '
        'trineo villancic* nochebuena pesebre reyes+magos prospero+ano',
    SongThing.bell: 'campana campanas campanad* campanit* campaner* cascabel*',
    SongThing.clock: 'reloj relojes tictac tic+tac manecillas cuenta+atras '
        'cuenta+regresiva',
    SongThing.music: 'musica* musical* cancion* canto canta cantas cantar '
        'cantando cantan cantaba* cantemos cantame cante melodi* guitarra* '
        'piano* violin* tambor* trompeta* radio ritmo* orquesta* coro coros '
        'dj rocanrol acordeon* concierto* serenata* bolero*',
    SongThing.dance: 'bail* danza danzas danzar danzando fiesta fiestas '
        'fiestero discotec* disco rumba* rumbear salsa samba tango tangos '
        'mambo merengue cumbia* bachata reggaeton regueton perreo perrear '
        'perrea cumpleanos carnaval* parranda vals celebr* menea* muevelo '
        'muevete mueve mueves sacud* zapate* gozar gozando gozadera gozalo '
        'conga',
    SongThing.jump: 'salta saltar saltando salto saltos saltan saltemos '
        'brinc* rebot*',
    SongThing.clap: 'palmas palmadas palmadit* aplaus* aplaud* manos+arriba '
        'manos+en+el+aire',
    SongThing.run: 'corre corres correr corriendo corro corren corria* '
        'corramos carrera carreras huir huyo huye huyendo huida escap* rapido '
        'rapida veloz veloces velocidad persig* persegu* prisa galop*',
    SongThing.fly: 'vuela vuelas vuelo vuelos volar volando vuelan volemos '
        'volare voland* alas pajar* aguila* paloma* golondrin* avion aviones '
        'pluma plumas globo globos colibri* ruisenor* halcon* flotar flotando '
        'paracaidas levit* papalote',
    SongThing.fight: 'guerra guerras guerrer* batalla* lucha luchas luchar '
        'luchando luchador* soldado* ejercito* espada* pistola* fusil* balas '
        'pelea* pelear peleando revolucion* rebeld* enemig* campeon* disparo '
        'disparos dispara disparan disparar disparando disparame desafio* '
        'heroe heroes heroina superheroe* superman',
    SongThing.world: 'mundo mundos',
    SongThing.eyes: 'ojos ojo mirada miradas pestan* ojitos',
    SongThing.fall: 'cae caes caer cayendo cayo caigo caen caida caidas caere '
        'tropiez* tropez* derrumb*',
    SongThing.rise: 'subir subiendo subo suben subes subimos trepar trepando '
        'escalar',
    SongThing.spin: 'gira giras girar girando giro giros giran dar+vueltas '
        'dando+vueltas da+vueltas doy+vueltas carrusel remolino*',
    SongThing.phone: 'telefon* celular* movil llamada llamadas',
    SongThing.beast: 'leon leones tigre* lobo lobos loba pantera* bestia '
        'bestias rugi* ruge dinosaurio* oso osos gorila*',
    SongThing.breath: 'respir* aliento suspir* oxigeno',
    SongThing.shiver: 'tembl* tiembl* escalofri* terremoto* estremec* '
        'estremez*',
    SongThing.walk: 'camina caminas caminar caminando caminamos caminante* '
        'caminare caminaba* pasos huella huellas paseo pasear paseando marcha '
        'marchando',
    SongThing.heart: 'corazon* amor amores amorcit* amo aman amar amarte '
        'amarme amarnos amando amaba* amado amada amados amante* enamor* '
        'te+quiero quererte quererme carino* querid* romantic* pasion* adoro '
        'adorar adorarte',
    SongThing.heartbeat: 'latid* latir laten latiendo late+mi+corazon '
        'corazon+late mi+corazon+late palpit* adrenalina pum+pum',
    SongThing.kiss: 'beso besos besit* besar* besa besas besame besan besando '
        'besaba* bese besemos besamos labio labios',
    SongThing.tears: 'lagrim* llor* llanto llantos solloz* corazon+roto '
        'corazones+rotos corazon+partio corazon+partido',
    SongThing.smile: 'sonri* rie ries reir reirme riendo risa risas carcajad* '
        'feliz felices felicidad* alegr*',
    SongThing.dream: 'sueno suenos sonar sonando sonador* sonaba* soname '
        'sonarte dormir duerm* dormid* durm* almohad* buenas+noches '
        'cancion+de+cuna',
    SongThing.silence: 'silencio* callad* calla callas callar callate callan '
        'susurr* murmull* en+voz+baja',
    SongThing.sweet: 'dulce dulces dulzur* dulcecit* azucar* miel caramel* '
        'chocolat* pastel* bombon* helado helados galleta* vainilla mermelada '
        'canela turron piruleta*',
    SongThing.wine: 'copa+de+vino copas+de+vino vino+tinto el+vino champan '
        'champana tinto tequila ron whisky vodka cerveza* borrach* '
        'aguardiente mezcal',
    SongThing.red: 'rojo roja rojos rojas sangr* escarlata rubi rubies cereza '
        'cerezas fresa fresas carmesi tomate* carmin sonroj*',
    SongThing.yellow: 'amarill* limon limones limonada banana* girasol* '
        'canario pollito* abeja*',
    SongThing.orange: 'naranj* anaranjad* ambar melocoton* calabaza* '
        'mandarin* zanahoria*',
    SongThing.green: 'verde* esmerald* rana ranas ranita cocodril* menta jade '
        'trebol*',
    SongThing.blue: 'azul azules azulad* azulit* celeste celestes zafir* '
        'turquesa* anil pitufo*',
    SongThing.pink: 'rosa rosad* rosita fucsia color+de+rosa',
    SongThing.purple: 'morad* violeta* purpura lila lilas lavanda uva uvas '
        'amatista',
    SongThing.white: 'blanc* leche marfil cisne*',
    SongThing.silver: 'plata platead* metal metales metalic* acero hierro '
        'platino',
    SongThing.gold: 'oro dorad* tesoro tesoros',
  },
  feelings: {
    SongFeeling.joy: 'divert* disfrut* gozo content* libre libres libertad '
        'maravill* fantastic* viva vivan que+viva increibl* genial '
        'pasarla+bien pasarlo+bien vida+loca ole chevere jugar jugando juega '
        'suerte animo optimis* reirse vivir+mi+vida amigo amigos amiga amigas '
        'parrandear vacilon',
    SongFeeling.sorrow: 'triste* tristez* soledad solitari* sin+ti sin+mi '
        'sin+tu sin+ella estoy+solo estoy+sola adios dolor* doler duel* dolio '
        'herid* hiere* sufr* te+extran* extranarte extranando extrano '
        'haces+falta hace+falta echo+de+menos perdi perdid* perder* morir '
        'muero muere* muerte muerto muerta vacio vacia nostalg* melancol* '
        'arrepent* olvid* fracas* miedo* rota rotos rotas desilusi* te+fuiste '
        'te+vas se+fue me+dejaste abandon* culpa amargo amarga amargura '
        'cicatri* pena penas angustia* desesper* despedida* negarme lament* '
        'mentira mentiras mentiros* perdoname perdon hace+mal hace+dano dano '
        'celos lejos',
    SongFeeling.love: 'juntos juntas junto+a+ti abraz* caricia* acarici* '
        'tiern* ternura contigo a+tu+lado por+ti para+ti para+siempre '
        'por+siempre hermos* mi+vida mi+cielo boda casarme casarte casarnos '
        'te+necesito bonit* linda eterno eterna eternamente tu+y+yo tu+boca '
        'me+gustas me+gusta+tu tu+cuerpo tu+piel hermosura preciosa precioso '
        'deseo deseos desear deseando',
    SongFeeling.energy: 'fuerza fuerte* poderos* grita gritar gritando grito '
        'gritos gritan gritemos rabia furi* loco loca locos locas locura* '
        'enloquec* energia salvaj* invencibl* dale vamos arriba duro dura '
        'duros odio odi* vengan* volumen potente valient* coraje sube rompe '
        'romper rompiendo gasolina zumba maldit*',
  },
  other: 'en+blanco todo+el+mundo dios+mio por+dios vale+la+pena '
      'valer+la+pena valga+la+pena valio+la+pena santo+domingo santa+marta',
  not: 'no sin nunca jamas ningun ninguna nadie ni tampoco',
  undo: 'dejes deja dejar dejo dejen pares parar paro parare olvides olvidar '
      'olvido solo solamente',
  undoNext: 'para paran',
  turn: 'pero cuando porque si mientras como donde cuanto cuanta cuantos '
      'cuantas quien',
);
