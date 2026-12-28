import '../song_words.dart';

const portuguese = SongLanguage(
  telling: 'nao voce eu uma um com pra meu minha seu muito tao isso essa ela '
      'dos das foi vou em',
  things: {
    SongThing.fire: 'fogo fogueira* queim* chamas em+chamas arde ardem arder '
        'ardendo ardent* incendi* incendei* brasa brasas vulcao* vulcoes '
        'faisca* lava tocha* labareda* acend* dragao dragoes',
    SongThing.candle: 'vela velas lanterna* castica* lamparina* lampiao',
    SongThing.storm: 'raio raios trovao trovoes trovoada* tempestad* '
        'relampag* temporal temporais furacao furacoes tornado* ciclone*',
    SongThing.rain: 'chuva* chuvisc* chuvos* chove chover chovendo choveu '
        'chovia chova guarda+chuva guarda+chuvas sombrinha* aguaceiro* garoa '
        'diluvio pocas',
    SongThing.snow: 'neve neves nevar nevando nevasca gelo gelad* geada* frio '
        'fria frios frias inverno* congel* boneco+de+neve',
    SongThing.sunrise: 'amanhec* alvorad* alvorecer aurora madrugad* manha '
        'manhas acorda acordar acordei acordou acordando despert* bom+dia '
        'nascer+do+sol sol+nascer novo+dia',
    SongThing.sun: 'sol ensolarad* raio+de+sol raios+de+sol luz+do+sol',
    SongThing.sunset: 'entardec* anoitec* crepusculo* por+do+sol poente ocaso '
        'tardezinha fim+de+tarde',
    SongThing.moon: 'lua luas luar* enluarad* luz+da+lua',
    SongThing.stars: 'estrel* constelac* cometa* meteoro* astro astros',
    SongThing.space: 'espaco espacia* foguete* planeta* galaxi* universo* '
        'cosmos cosmic* astronaut* orbita* marte marcian* alienigen* '
        'extraterrestre* via+lactea gravidade disco+voador satelite*',
    SongThing.rainbow: 'arco+iris colorid* cores multicor* caleidoscopio* cor',
    SongThing.cloud: 'nuvem nuvens nublad* cinza cinzent*',
    SongThing.smoke: 'fumaca* fumar fumando nevoeiro* neblina* nevoa* cinzas '
        'cigarro* bruma* vapor',
    SongThing.wind: 'vento* ventania* brisa* vendaval* sopra sopro soprar '
        'soprando',
    SongThing.sky: 'ceu ceus horizonte*',
    SongThing.heaven: 'paraiso* anjo anjos anjinh* divino divina eden '
        'celestia* alma almas deus rezar rezo rezei rezando oracao oracoes '
        'prece preces igreja* benc* abenco* santo santa',
    SongThing.hell: 'inferno* infernal diabo* diabinh* demonio* capeta '
        'satanas lucifer',
    SongThing.sea: 'mar mares mare onda ondas oceano* praia* barco* barquinh* '
        'navio* veleiro* ilha ilhas sereia* golfinh* baleia* tubarao tubaroes '
        'peixe* peixinh* marinheir* pirata* coral corais surf surfar jangada* '
        'beira+mar beira+do+mar gaivota* caravela* concha*',
    SongThing.water: 'agua* rio rios riacho* cachoeira* lago lagos lagoa* '
        'gota gotas afog* nadar nadando nadei mergulh* bolha* piscina* '
        'molhad* molhar enchente* chafariz',
    SongThing.forest: 'florest* matas arvore* folhas selva* jardim jardins '
        'relva campos campina* palmeira* coqueir* mato bosque* galho* raizes '
        'montanha* serra serras',
    SongThing.flowers: 'flor flores florzinh* floresc* florid* rosas roseira* '
        'petala* primavera* borbolet* margaridas jasmim* orquide* tulipa* '
        'buque* desabroch*',
    SongThing.autumn: 'outono* folhas+secas',
    SongThing.desert: 'deserto* areia* duna dunas saara camelo* oasis mirage* '
        'sertao cacto*',
    SongThing.summer: 'verao veroes quente* calor* tropical tropicais '
        'tropico* suor suad* suando ferias biquini*',
    SongThing.night: 'noite* noitada* noturn* escur* sombra* sombri* preto '
        'preta pretos pretas negro negra negros treva* eclipse* breu '
        'apaga+a+luz apague+a+luz apagar+a+luz apaguei+a+luz apaga+as+luzes '
        'luz+apagada luzes+apagadas',
    SongThing.light: 'luz luzes luzinh* brilh* ilumin* reluz* resplandec* '
        'cintil* clarao clarear clareia clareou farol farois lampada* neon '
        'holofot* vagalum* vaga+lume luminos* refletor* purpurina* laser',
    SongThing.city: 'cidad* arranha+ceu arranha+ceus rua ruas bairro* favela* '
        'sao+paulo rio+de+janeiro copacabana ipanema bahia salvador nova+york',
    SongThing.road: 'estrada* caminho* carro carros carrao moto motos dirig* '
        'viag* viajar viajando viajante* trem trens rodovia* roda rodas motor '
        'motores biciclet* onibus taxi caminhao caminhoes quilometr* malas '
        'ferrari avenida* semaforo*',
    SongThing.home: 'casa casas casinh* lar lares',
    SongThing.fireworks: 'fogos+de+artificio fogo+de+artificio fogos rojao '
        'rojoes',
    SongThing.explosion: 'explo* bomba bombas bum boom bang dinamit* estour* '
        'granada* deton* colisao estilhac*',
    SongThing.electric: 'eletri* choque* voltagem robo robos curto+circuito '
        'alta+tensao',
    SongThing.siren: 'sirene* alarme* polici* ambulanci* emergenci* perigo* '
        'sos bombeir* viatura* alerta*',
    SongThing.photo: 'foto fotos fotograf* camera* flash selfie* polaroid* '
        'retrato*',
    SongThing.diamond: 'diamant* cristal cristais joia joias perola* espelh* '
        'vidro vidros',
    SongThing.crown: 'coroa* rei reis rainh* princes* principe* trono* '
        'castel* reino* imperio* imperador majestade palacio*',
    SongThing.money: 'dinheir* grana dolar dolares euro euros milionari* '
        'bilionari* moeda* riqueza* fortuna',
    SongThing.magic: 'magia* magic* mago magos feitic* encantad* fada fadas '
        'unicorni* milagr* varinh* pocao pocoes hipnoti* abracadabra',
    SongThing.ghost: 'fantasm* monstro* vampir* zumbi* bruxa* bruxinh* '
        'halloween caveira* esquelet* pesadel* cemiteri* lobisom* assombra* '
        'assombrad*',
    SongThing.poison: 'veneno* envenen* toxic* radioativ* serpente* cobra '
        'cobras vibora* acido acida',
    SongThing.christmas: 'natal natalin* papai+noel pai+natal rena renas '
        'treno presepi* santa+claus arvore+de+natal',
    SongThing.bell: 'sino sinos sininh* badal* din+don',
    SongThing.clock: 'relogi* tic+tac tique+taque ponteir* ampulhet* '
        'cronometr* contagem+regressiva despertador*',
    SongThing.music: 'music* cancao cancoes canta cantar cantando canto '
        'cantei cantam cantav* cantig* cantor* melodi* violao violoes '
        'guitarr* piano* violin* tambor* trompet* radio* ritmo* orquestr* '
        'refrao dj batuqu* batucad* sanfon* cavaquinh* viola toca+o+som',
    SongThing.dance: 'danc* festa* festej* festinh* baile* bailar bailando '
        'balada* samba* sambar sambando forro pagode* frevo* salsa tango* '
        'valsa* discotec* aniversari* carnava* comemor* celebr* rebol* '
        'requebr* mexe mexer ola',
    SongThing.jump: 'pula pular pulando pulo pulos pulei pulam pulem salta '
        'saltar salto saltos saltando saltit* quica* quicar',
    SongThing.clap: 'palmas bate+palma bate+palmas batam+palmas aplaus* '
        'aplaud* maos+pra+cima mao+pra+cima maos+para+cima maozinha+pra+cima',
    SongThing.run: 'corre corro correr correndo correu corri corrid* corria* '
        'fugir fugi foge fujo fuga* fugindo fugiu rapid* veloz* velocidad* '
        'persegu* pressa* galop* aceler*',
    SongThing.fly: 'voa voar voando voo voos voou voei voam voas voav* asas '
        'asinh* passaro passaros passarinh* passarada aguia* pomba* andorinh* '
        'aviao avioes aviaozinh* plumas balao baloes flutu* beija+flor '
        'beija+flores papagai* gaviao gavioes asa+delta decol* paraquedas',
    SongThing.fight: 'guerra* guerreir* batalh* luta lutas lutar lutando '
        'lutei lutador* soldad* exercit* espada* pistola* fuzil* balas '
        'revoluc* rebeld* inimig* campea campeao campeoes tiros duelo* heroi '
        'herois heroina* superheroi superman',
    SongThing.world: 'mundo mundos',
    SongThing.eyes: 'olhos olho olhar olhares olhinhos',
    SongThing.fall: 'cair cai caindo caiu caem caio queda quedas tombo tombos '
        'despenc* tropec* desab*',
    SongThing.rise: 'subir sobe subindo subiu subo escalar',
    SongThing.spin: 'gira girar girando giram girou rodar rodando rodopi* '
        'carrossel* redemoinho* ciranda',
    SongThing.phone: 'telefon* celular* telemovel ligacao ligacoes',
    SongThing.beast: 'leao leoes tigre* lobo lobos loba pantera* onca oncas '
        'rugi* dinossaur* urso ursos besta gorila*',
    SongThing.breath: 'respir* suspir* folego oxigenio',
    SongThing.shiver: 'tremer treme tremo tremem tremula* arrepi* calafrio* '
        'terremoto*',
    SongThing.walk: 'caminhar caminhando caminhei caminha passos passeio '
        'passear passeando marcha marchando pegada* andando',
    SongThing.heart: 'corac* amor amores amorzinh* amo amam amar amando '
        'amava* amei amou amado amada amante* apaixon* querid* paixao paixoes '
        'romantic* adoro adorar namor* carinh* gosto+de+voce gosto+de+ti',
    SongThing.heartbeat: 'batiment* coracao+bate coracao+batendo '
        'bate+o+coracao bate+coracao coracao+dispara pulsa* pulsando palpit* '
        'adrenalina tum+tum',
    SongThing.kiss: 'beij* labio labios batom',
    SongThing.tears: 'lagrim* chor* pranto* solucos soluco solucando '
        'coracao+partido coracao+quebrado',
    SongThing.smile: 'sorri* rir rindo riso* risad* gargalh* feliz* felizes '
        'felicidad* alegr* contente*',
    SongThing.dream: 'sonh* dormi* dorme durm* sono sonos adormec* '
        'travesseir* boa+noite ninar nanar cancao+de+ninar',
    SongThing.silence: 'silenci* calad* calar calo cala+a+boca cala+boca '
        'sussurr* murmur* quietinh*',
    SongThing.sweet: 'doce* docinh* docura* acucar* mel melad* caramel* '
        'chocolat* bolo bolos brigadeir* bombom bombons sorvet* biscoit* '
        'baunilh* canela* pirulit* algodao+doce',
    SongThing.wine: 'vinho* champanh* cachaca cerveja* whisky uisque tequila '
        'vodka bebad* drinque* drink drinks',
    SongThing.red: 'vermelh* sangu* sangr* escarlat* rubi* cerej* morang* '
        'tomat* encarnad*',
    SongThing.yellow: 'amarel* limao limoes limonad* banana* girassol '
        'girassois canario* pintinh* abelh*',
    SongThing.orange: 'laranj* alaranjad* ambar pessego* abobora* tangerin* '
        'cenoura*',
    SongThing.green: 'verde* esmerald* sapo* sapinh* jacare* crocodil* '
        'hortela trevo* jade',
    SongThing.blue: 'azul azuis azulad* azulzinh* anil celeste* safira* '
        'turquesa* smurf*',
    SongThing.pink: 'rosa rosad* rosinh* cor+de+rosa',
    SongThing.purple: 'rox* lilas violeta* lavand* purpura uva uvas ametist*',
    SongThing.white: 'branc* branquinh* leite* marfim cisne*',
    SongThing.silver: 'prata pratas pratead* metal metais metalic* aco ferro '
        'platina',
    SongThing.gold: 'ouro* dourad* tesour*',
  },
  feelings: {
    SongFeeling.joy: 'divert* curti* maravilh* fantastic* livre* liberdad* '
        'vida+boa viva que+bom tudo+bem brinc* delicia* animad* empolg* '
        'aproveit* sorte oba folia* bacana amigo amigos amiga amigas amizade* '
        'esperanc*',
    SongFeeling.sorrow: 'triste* tristez* sozinh* solidao sem+voce sem+ti '
        'sem+teu sem+seu saudad* adeus dor dores doi doeu doer doendo sofr* '
        'machuc* ferid* ferir perdid* perdi perder perdeu perdend* morr* '
        'morte mort* vazi* magoa* medo medos arrepend* nostalg* melancol* '
        'quebrad* destruid* foi+embora ir+embora vai+embora me+deixou '
        'abandon* despedid* desesper* amarg* cicatriz* desilus* esquec* pena '
        'penas cansad* culpa mentira* mentiros* perdao perdoa* ciume* iludid* '
        'ilusao ilusoes longe',
    SongFeeling.love: 'juntos juntinh* abrac* carici* tern* contigo com+voce '
        'ao+seu+lado ao+teu+lado do+seu+lado do+meu+lado pra+voce por+voce '
        'pra+sempre para+sempre meu+bem minha+vida casar casament* desej* '
        'so+voce eu+e+voce lind* eterno eterna eternamente preciso+de+voce '
        'quero+voce te+quero menina+linda bonit* belo bela beleza teu+corpo '
        'seu+corpo fica+comigo do+teu+lado confia*',
    SongFeeling.energy: 'forca* forte* poderos* grit* berr* raiva* furi* '
        'louc* maluc* doid* energia* selvag* invenciv* odio* odei* vinganc* '
        'corag* valent* vamos bora vamo volume pesad* arreb* agit* '
        'solta+o+som aumenta+o+som pancad* febre maldit* paredao',
  },
  other: 'todo+mundo todo+o+mundo meu+deus vale+a+pena valer+a+pena '
      'valeu+a+pena valendo+a+pena',
  not: 'nao sem nunca jamais nem nenhum nenhuma ninguem',
  undo: 'pare parar paro parei deixe deixar deixo esqueca esquecer so somente '
      'apenas',
  undoNext: 'para param',
  turn: 'mas quando porque se enquanto como onde quanto quanta quantos '
      'quantas quem',
);
