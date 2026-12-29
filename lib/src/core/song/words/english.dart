import '../song_words.dart';

const english = SongLanguage(
  telling: 'the and you your my to of that this what with for have don just '
      'are they when it im its was she he we',
  things: {
    SongThing.fire: 'fire fires fiery flame flames flaming burn burns burning '
        'burnin burned burnt blaze blazing wildfire ember embers bonfire '
        'campfire fireplace torch torches spark sparks ignite ignites ignited '
        'lava volcano volcanoes volcanic heat inferno dragon dragons blazin '
        'fireball*',
    SongThing.candle: 'candle candles candlelight lantern lanterns',
    SongThing.storm: 'lightning lightnin thunder thunders thunderin '
        'thunderbolt* thunderstorm* thunderstruck storm storms stormy '
        'hurricane hurricanes tornado tornadoes tempest cyclone typhoon',
    SongThing.rain: 'rain rains raining rainin rainy rained raindrop* '
        'rainfall downpour drizzle umbrella umbrellas puddle puddles monsoon',
    SongThing.snow: 'snow snows snowing snowin snowy snowed snowflake* '
        'snowman snowfall snowball* ice icy icicle* frozen freeze freezing '
        'frost frosty frostbite winter winters wintertime cold colder coldest '
        'blizzard avalanche glacier*',
    SongThing.sunrise: 'sunrise sunrises dawn dawning daybreak daylight '
        'morning mornings mornin wake+up wake+me+up woke+up new+day',
    SongThing.sun: 'sun suns sunshine sunlight sunny sunlit sunbeam*',
    SongThing.sunset: 'sunset sunsets sundown dusk twilight evening evenings',
    SongThing.moon: 'moon moons moonlight moonlit moonshine moonbeam*',
    SongThing.stars: 'star stars starlight starry starlit stardust superstar* '
        'twinkle twinkles twinkling constellation* supernova comet comets '
        'meteor meteors shooting+star shooting+stars',
    SongThing.space: 'outer+space spaceship* spaceman rocket rockets planet '
        'planets galaxy galaxies universe cosmos cosmic astronaut* orbit mars '
        'jupiter saturn milky+way ufo alien aliens gravity ground+control',
    SongThing.rainbow: 'rainbow rainbows colours colors colorful colourful '
        'technicolor kaleidoscope prism colour color',
    SongThing.cloud: 'cloud clouds cloudy overcast grey gray',
    SongThing.smoke: 'smoke smoky smoking smokin fog foggy mist misty haze '
        'hazy steam ash ashes',
    SongThing.wind: 'wind winds windy breeze breezy gale',
    SongThing.sky: 'sky skies horizon horizons',
    SongThing.heaven: 'heaven heavens heavenly paradise angel angels angelic '
        'halo holy divine eden hallelujah soul souls god lord jesus prays '
        'prayer prayers praying gospel church cathedral bless blessed '
        'blessing',
    SongThing.hell: 'hell devil devils demon demons satan lucifer hades '
        'damnation',
    SongThing.sea: 'sea seas ocean oceans waves tide tides tidal shore shores '
        'beach beaches seaside seashore seashell* sail sails sailing sailor* '
        'ship ships boat boats island islands mermaid* dolphin* whale whales '
        'shark sharks coral lagoon harbour harbor anchor pirate pirates surf '
        'surfing submarine tsunami',
    SongThing.water: 'water waters river rivers stream streams waterfall* '
        'lake lakes pool fountain* flood floods flooded drown drowning '
        'drowned underwater bubble bubbles splash dive diving swim swimming',
    SongThing.forest: 'forest forests tree trees jungle jungles woods garden '
        'gardens grass meadow* ivy clover countryside valley valleys vines '
        'willow oak pines fields mountain mountains hills hill hilltop*',
    SongThing.flowers: 'flower flowers roses petal petals daisy daisies '
        'blossom* bloom blooms bloomin blooming tulip* lilies bouquet '
        'butterfly butterflies springtime rosebud* wildflower* rose+garden',
    SongThing.autumn: 'autumn fallen+leaves falling+leaves autumn+leaves',
    SongThing.desert: 'desert deserts sand sands sandy dune dunes sahara '
        'cactus camel camels mirage oasis',
    SongThing.summer: 'summer summers summertime hot hotter hottest heatwave '
        'tropical tropics sizzling scorching sweat sweating july august',
    SongThing.night: 'night nights nighttime midnight dark darker darkest '
        'darkness darkened shadow shadows shady black blackout lights+out '
        'lights+off lights+down lights+low light+off eclipse',
    SongThing.light: 'light lights lightbulb* shine shines shining shinin '
        'shiny bright brighter brightest brightly glow glows glowing glowin '
        'sparkle sparkles sparkling glitter* glimmer* glisten* gleam gleaming '
        'spotlight* limelight neon flashlight* illuminate* dazzle dazzling '
        'beacon lamp lamps lighthouse* flicker* radiant laser*',
    SongThing.city: 'city cities skyline* skyscraper* downtown town street '
        'streets streetlight* streetlamp* new+york broadway hollywood vegas '
        'casino',
    SongThing.road: 'road roads highway* freeway car cars drive drives '
        'driving drivin drove driver wheel wheels motorcycle* motorbike* '
        'cadillac ferrari lamborghini mustang truck trucks train trains '
        'railway railroad bus taxi cab headlight* engine engines traffic '
        'bicycle*',
    SongThing.home: 'home homes homeland cozy cosy house houses',
    SongThing.fireworks: 'firework* firecracker* fourth+of+july 4th+of+july',
    SongThing.explosion: 'explode* exploding explosion* explosive* bomb bombs '
        'boom kaboom bang bangs dynamite tnt grenade* blast blasts blasted '
        'detonate* nuclear blow+up burst bursts bursting erupt erupts '
        'erupting crash crashes crashing crashed smash smashing shatter*',
    SongThing.electric: 'electric electrical electricity electrify '
        'electrified electrifying voltage volt volts shock shocks shocked '
        'shocking robot robots high+voltage',
    SongThing.siren: 'siren sirens alarm alarms police cops ambulance* '
        'emergency 911 sos mayday danger red+alert',
    SongThing.photo: 'photo photos photograph* camera cameras pictures '
        'polaroid* paparazzi selfie* kodak snapshot* flash flashes flashing',
    SongThing.diamond: 'diamond diamonds crystal crystals jewel* gem gems '
        'pearl pearls glass mirror mirrors',
    SongThing.crown: 'crown crowns crowned king kings queen queens princess '
        'princesses prince princes throne thrones royal royals royalty castle '
        'castles kingdom* palace* majesty empire emperor knight knights',
    SongThing.money: 'money cash dollar dollars rich richer richest wealth '
        'wealthy coin coins penny pennies paycheck* millionaire* billionaire* '
        'fortune',
    SongThing.magic: 'magic magical magician* spell spells wizard* wand fairy '
        'fairies fairytale* unicorn* enchant* miracle* potion* genie '
        'abracadabra abra+cadabra mystical hypnoti* hocus+pocus',
    SongThing.ghost: 'ghost ghosts haunt haunts haunted haunting monster '
        'monsters vampire* zombie* witch witches halloween skeleton* werewolf '
        'spooky creepy nightmare* graveyard* coffin phantom* thriller',
    SongThing.poison: 'poison* venom toxic toxin* radioactive acid kryptonite '
        'snake snakes serpent*',
    SongThing.christmas: 'christmas xmas santa claus reindeer* rudolph '
        'mistletoe noel sleigh gingerbread holly north+pole jingle '
        'jingle+bell jingle+bells',
    SongThing.bell: 'bell bells chime chimes chiming ding+dong ringing',
    SongThing.clock: 'clock clocks tick ticks ticking tock hourglass '
        'countdown tick+tock tik+tok',
    SongThing.music: 'music musical song songs sing sings singing singin sang '
        'sung melody melodies guitar guitars piano* violin* drum drums '
        'drummer bass saxophone trumpet* radio stereo orchestra symphony '
        'chorus rhythm* tune tunes tambourine banjo harmonica the+beat dj '
        'karaoke jukebox rock+n+roll rock+and+roll hip+hop',
    SongThing.dance: 'dance dances dancing dancin danced dancer dancers '
        'dancefloor party parties partying disco discos discotheque* boogie '
        'twist groove groovin groovy waltz tango samba salsa mambo rumba '
        'cha+cha ballroom ballerina shake shakin shaking celebrat* birthday* '
        'carnival nightclub* cheers confetti festival*',
    SongThing.jump: 'jump jumps jumping jumpin jumped bounce bounces bouncing '
        'bouncin hop hopping leap leaping trampoline',
    SongThing.clap: 'clap claps clapping clappin applause stomp stomping '
        'hands+in+the+air hands+up',
    SongThing.run: 'run runs running runnin ran race races racing chase '
        'chases chasing chasin chased rush rushing hurry faster fast speed '
        'speeding runaway escape escaping gallop*',
    SongThing.fly: 'fly flies flying flyin flew flown flight wing wings bird '
        'birds eagle eagles dove doves feather feathers airplane* aeroplane* '
        'plane planes soar soars soaring seagull* hummingbird* nightingale* '
        'parachute* kite kites balloon balloons levitat* float floats '
        'floating',
    SongThing.fight: 'fight fights fighting fightin fought fighter* war wars '
        'warrior* battle* army armies soldier* sword swords weapon* gun guns '
        'bullet* revolution* rebel rebels riot riots champion* victory enemy '
        'enemies attack hero heroes heroine superhero* superman',
    SongThing.world: 'world worlds worldwide earth globe',
    SongThing.eyes: 'eye eyes eyelash* stare stares staring gaze gazing wink '
        'winks winking',
    SongThing.fall: 'fall falls falling fallin fell fallen tumble tumbling '
        'collapse* stumble*',
    SongThing.rise: 'rise rises rising risin arise climb climbs climbing '
        'skyhigh sky+high',
    SongThing.spin: 'spin spins spinning spinnin spun round+and+round '
        'turn+around turning+around merry+go+round carousel whirl* twirl* '
        'circles roundabout',
    SongThing.phone: 'phone phones telephone* cellphone* ringtone* hotline '
        'voicemail dial dialing call+me+up',
    SongThing.beast: 'lion lions tiger tigers wolf wolves panther* roar roars '
        'roaring gorilla* leopard* dinosaur* beasts',
    SongThing.breath: 'breath breathe breathes breathing breathin breathless '
        'breathtaking oxygen',
    SongThing.shiver: 'shiver* tremble* trembling goosebumps chills quiver* '
        'earthquake*',
    SongThing.walk: 'walk walks walking walkin walked step steps stepping '
        'footstep* footprint* march marching wander* stroll*',
    SongThing.heart: 'heart hearts love loves loved loving lovin lover lovers '
        'beloved sweetheart* darling darlin romance romantic valentine* adore '
        'adores amour cupid fall+in+love falling+in+love fell+in+love '
        'fallin+in+love fall+for falling+for fell+for',
    SongThing.heartbeat: 'heartbeat* pulse heart+beat heart+beats '
        'heart+beating heart+is+beating heart+s+beating heart+skips '
        'adrenaline',
    SongThing.kiss: 'kiss kisses kissed kissing kissin lips lipstick',
    SongThing.tears: 'tears teardrop* a+tear cry cries cried crying cryin '
        'weep weeps weeping wept sob sobbing sorrow sorrows heartbreak* '
        'heartbroken heartache* broken+heart broken+hearts breaking+my+heart '
        'broke+my+heart break+my+heart',
    SongThing.smile: 'smile smiles smiling smilin smiled laugh laughs '
        'laughing laughin laughed laughter grin giggle* happy happier '
        'happiest happiness joy joyful',
    SongThing.dream: 'dream dreams dreamer* dreaming dreamin dreamed dreamt '
        'daydream* dreamland lullaby lullabies sleep sleeps sleeping sleepin '
        'asleep slept slumber pillow* goodnight',
    SongThing.silence: 'silence silent silently quiet quietly hush whisper* '
        'shut+up shh',
    SongThing.sweet: 'sweet sweeter sweetest sweetness sugar honey candy '
        'candies cake cakes chocolate* cookie cookies cupcake* lollipop* '
        'marshmallow* cinnamon caramel syrup bubblegum vanilla ice+cream',
    SongThing.wine: 'wine champagne burgundy whiskey whisky vodka tequila rum '
        'beer beers gin cocktail* margarita* drinks drinkin drunk',
    SongThing.red: 'red scarlet crimson ruby rubies blood bloody bleed '
        'bleeding cherry cherries strawberry strawberries tomato*',
    SongThing.yellow: 'yellow lemon lemons lemonade banana* sunflower* canary '
        'bee bees',
    SongThing.orange: 'orange oranges tangerine* amber peach peaches apricot* '
        'pumpkin*',
    SongThing.green: 'green emerald* jade frog frogs crocodile* alligator* '
        'shamrock*',
    SongThing.blue: 'blue sapphire* turquoise indigo cyan bluebird* blueberry '
        'blueberries',
    SongThing.pink: 'pink flamingo* fuchsia magenta',
    SongThing.purple: 'purple violet violets lavender lilac grape grapes '
        'amethyst*',
    SongThing.white: 'white ivory milk milky',
    SongThing.silver: 'silver chrome metal metallic steel iron platinum '
        'titanium',
    SongThing.gold: 'gold golden goldmine treasure*',
  },
  feelings: {
    SongFeeling.joy: 'fun funny glad cheerful cheer good+time good+times '
        'feel+good feelin+good feeling+good feels+good wonderful amazing '
        'beautiful+day best+day hooray hurray yay enjoy enjoying lucky '
        'awesome freedom good+vibes alright carefree sing+along whoopee free '
        'alive friend friends vacation holiday holidays',
    SongFeeling.sorrow: 'sad sadness sadder alone lonely loneliness lonesome '
        'hurt hurts hurting pain painful broken goodbye goodbyes farewell '
        'miss+you missing+you missed+you without+you without+him without+her '
        'regret* sorry lost losing lose gone die dies dying died dead death '
        'grave empty emptiness ache aches aching suffer* misery miserable '
        'mourn grief scar scars wound wounds wounded hopeless helpless '
        'too+late falling+apart fall+apart give+up afraid fear fears '
        'depressed blues let+you+go never+again tired+of ruins tired '
        'break+down breaking+down let+me+down left+me leaving+me leave+me '
        'liar lies wrong fell+apart',
    SongFeeling.love: 'forever together hold+me hold+you hold+my+hand '
        'hold+your+hand embrace hug tender tenderly gentle gently touch '
        'need+you want+you marry wedding bride soulmate* my+everything '
        'belong+to beautiful your+arms my+arms close+to+you next+to+you '
        'you+and+i you+and+me perfect stay+with+me be+with+you with+you '
        'be+mine safe trust precious',
    SongFeeling.energy: 'power powerful strong stronger strength unstoppable '
        'invincible scream* shout* loud louder rage anger angry mad fury '
        'furious wild crazy insane dangerous rock rocking rockin rock+you '
        'roll rolling rollin boss savage hate kill* fierce let+s+go '
        'here+we+go come+on pump turn+it+up higher get+up stand+up survive '
        'survivor never+give+up don+t+stop make+some+noise work+it believer '
        'hustle thrill fever hit+me',
  },
  other: 'what+the+hell the+hell+out hell+yeah as+hell like+hell who+the+hell '
      'why+the+hell how+the+hell the+hell+are beat+it in+light+of run+out+of '
      'runs+out+of running+out+of kill+time sorry+not+sorry ran+into '
      'oh+my+god god+knows step+by+step fall+asleep in+the+eye wind+up '
      'winds+up winding+up holy+shit',
  not: 'not no never without cannot neither nor dont cant aint wont isnt '
      'doesnt didnt wasnt arent couldnt wouldnt',
  undo: 'stop stopping end ending forget quit until only just',
  turn: 'but when if because cause so while like what why where how who '
      'whether',
);
