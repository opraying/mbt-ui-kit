///|
/// The emoji of the picker, a string per group: the picture, its name, then
/// more words to find it by.
let emoji_table : Array[(EmojiCategory, String)] = [
  (
    Smileys,
    (
      #|😀 grinning happy smile face
      #|😃 smiling-open mouth
      #|😄 smile joy happy laugh
      #|😁 grinning-smiling eyes
      #|😆 smiling-open-mouth tightly closed eyes
      #|😅 smiling-open-mouth-cold sweat
      #|🤣 rolling-on floor laughing
      #|😂 tears-joy laugh tears
      #|🙂 slightly-smiling
      #|🙃 upside-down
      #|😉 winking
      #|😊 smiling-smiling eyes
      #|😇 smiling-halo
      #|🥰 smiling-smiling-eyes three hearts love
      #|😍 smiling-heart shaped eyes love
      #|🤩 grinning-star eyes
      #|😘 throwing-kiss
      #|😗 kissing
      #|😚 kissing-closed eyes
      #|😙 kissing-smiling eyes
      #|🥲 smiling-tear
      #|😋 savouring-delicious food
      #|😛 stuck-out tongue
      #|😜 stuck-out-tongue winking eye
      #|🤪 grinning-one large small eye
      #|😝 stuck-out-tongue-tightly closed eyes
      #|🤑 money-mouth
      #|🤗 hugging
      #|🤭 smiling-smiling-eyes-hand covering mouth
      #|🤫 finger-covering closed lips
      #|🤔 thinking hmm idea wonder
      #|🤐 zipper-mouth
      #|🤨 one-eyebrow raised
      #|😐 neutral
      #|😑 expressionless
      #|😶 without-mouth
      #|😏 smirking
      #|😒 unamused
      #|🙄 rolling-eyes
      #|😬 grimacing
      #|🤥 lying
      #|😌 relieved
      #|😔 pensive
      #|😪 sleepy
      #|🤤 drooling
      #|😴 sleeping tired
      #|😷 medical-mask
      #|🤒 thermometer
      #|🤕 head-bandage
      #|🤢 nauseated
      #|🤮 open-mouth vomiting
      #|🤧 sneezing
      #|🥵 overheated
      #|🥶 freezing
      #|🥴 uneven-eyes wavy mouth
      #|😵 dizzy
      #|🤯 shocked-exploding head
      #|🤠 cowboy-hat
      #|🥳 party celebrate tada birthday
      #|🥸 disguised
      #|😎 sunglasses cool chill
      #|🤓 nerd
      #|🧐 monocle
      #|😕 confused
      #|😟 worried
      #|🙁 slightly-frowning
      #|😮 face-with-open-mouth
      #|😯 hushed
      #|😲 astonished
      #|😳 flushed
      #|🥺 pleading-eyes
      #|😦 frowning-open mouth
      #|😧 anguished
      #|😨 fearful
      #|😰 open-mouth-cold sweat
      #|😥 disappointed-but relieved
      #|😢 crying sad
      #|😭 loudly-crying sad cry
      #|😱 screaming-in fear
      #|😖 confounded
      #|😣 persevering
      #|😞 disappointed
      #|😓 cold-sweat
      #|😩 weary
      #|😫 tired
      #|🥱 yawning
      #|😤 look-triumph
      #|😡 pouting angry mad
      #|😠 angry
      #|🤬 serious-symbols covering mouth
      #|😈 smiling-horns
      #|👿 imp
      #|💀 skull
      #|💩 pile-poo
      #|🤡 clown
      #|👻 ghost
      #|👽 extraterrestrial-alien
      #|🤖 robot
    ),
  ),
  (
    Gestures,
    (
      #|👋 wave hello hi bye
      #|🤚 raised-back hand
      #|✋ raised-hand
      #|🖖 raised-hand-part between middle ring fingers
      #|👌 ok-hand okay
      #|🤌 pinched-fingers
      #|🤏 pinching-hand
      #|🤞 hand-index middle fingers crossed
      #|🤟 i-love you hand
      #|🤘 horns
      #|🤙 call-me hand
      #|👈 left-pointing backhand index
      #|👉 right-pointing backhand index
      #|👆 up-pointing backhand index
      #|👇 down-pointing backhand index
      #|👍 thumbs-up ok yes approve like
      #|👎 thumbs-down
      #|✊ raised-fist
      #|👊 fisted-hand
      #|🤛 left-facing fist
      #|🤜 right-facing fist
      #|👏 clap bravo applause nice
      #|🙌 raised-hands hooray celebrate
      #|👐 open-hands
      #|🤲 palms-up together
      #|🤝 handshake deal agree team
      #|🙏 folded-hands thanks please
      #|💅 nail-polish
      #|🤳 selfie
      #|💪 flex strong power
      #|👂 ear
      #|👃 nose
      #|🧠 brain
      #|👀 eyes look review watch
      #|👅 tongue
      #|👄 mouth
      #|👶 baby
      #|🧒 child
      #|👦 boy
      #|👧 girl
      #|🧑 adult
      #|👨 man
      #|👩 woman
      #|🧓 older-adult
      #|👴 older-man
      #|👵 older-woman
      #|🙅 no-good gesture
      #|🙆 ok-gesture
      #|💁 information-desk
      #|🙋 happy-raising one hand
      #|🙇 bowing-deeply
      #|🤦 palm oops
      #|🤷 shrug dunno
      #|💃 dancer
      #|🕺 man-dancing
      #|👫 man-woman holding hands
      #|👪 family
      #|👣 footprints
    ),
  ),
  (
    Nature,
    (
      #|🐶 dog puppy
      #|🐱 cat kitten
      #|🐭 mouse
      #|🐹 hamster
      #|🐰 rabbit
      #|🦊 fox
      #|🐻 bear
      #|🐼 panda
      #|🐨 koala
      #|🐯 tiger
      #|🦁 lion
      #|🐮 cow
      #|🐷 pig
      #|🐸 frog
      #|🐵 monkey
      #|🐔 chicken
      #|🐧 penguin
      #|🐦 bird
      #|🦆 duck
      #|🦉 owl
      #|🐺 wolf
      #|🐴 horse
      #|🦄 unicorn
      #|🐝 honeybee
      #|🐛 bug
      #|🦋 butterfly
      #|🐌 snail
      #|🐞 lady-beetle
      #|🐢 turtle
      #|🐍 snake
      #|🐙 octopus
      #|🦀 crab
      #|🐠 tropical-fish
      #|🐬 dolphin
      #|🐳 spouting-whale
      #|🦈 shark
      #|🐘 elephant
      #|🐑 sheep
      #|🐓 rooster
      #|🌵 cactus
      #|🎄 christmas-tree
      #|🌲 evergreen-tree
      #|🌳 deciduous-tree
      #|🌴 palm-tree
      #|🌱 seedling
      #|🌿 herb
      #|🍀 four-leaf clover
      #|🍁 maple-leaf
      #|🍂 fallen-leaf
      #|🍄 mushroom
      #|🌷 tulip
      #|🌹 rose
      #|🌻 sunflower
      #|🌸 cherry-blossom
      #|🌞 sun summer
      #|🌙 crescent-moon night moon
      #|⭐ star favorite top rating
      #|🌈 rainbow pride
      #|⛅ sun-behind cloud
      #|⛄ snowman-without snow
      #|❄️ snowflake
      #|🔥 fire hot lit flame
      #|💧 droplet
      #|🌊 wave-of-water sea ocean
    ),
  ),
  (
    Food,
    (
      #|🍏 green-apple
      #|🍎 red-apple
      #|🍐 pear
      #|🍊 tangerine
      #|🍋 lemon
      #|🍌 banana
      #|🍉 watermelon
      #|🍇 grapes
      #|🍓 strawberry
      #|🍒 cherries
      #|🍑 peach
      #|🥭 mango
      #|🍍 pineapple
      #|🥥 coconut
      #|🥝 kiwifruit
      #|🍅 tomato
      #|🍆 aubergine
      #|🥑 avocado
      #|🥦 broccoli
      #|🥒 cucumber
      #|🌽 ear-maize
      #|🥕 carrot
      #|🥔 potato
      #|🍞 bread
      #|🥐 croissant
      #|🥖 baguette-bread
      #|🧀 cheese-wedge
      #|🥚 egg
      #|🍳 cooking
      #|🥞 pancakes
      #|🥓 bacon
      #|🍗 poultry-leg
      #|🍔 hamburger
      #|🍟 french-fries
      #|🍕 slice-pizza slice
      #|🌭 hot-dog
      #|🥪 sandwich
      #|🌮 taco
      #|🥗 green-salad
      #|🍝 spaghetti
      #|🍜 steaming-bowl
      #|🍲 pot-food
      #|🍣 sushi
      #|🍤 fried-shrimp
      #|🍚 cooked-rice
      #|🍦 soft-ice cream
      #|🍩 doughnut
      #|🍪 cookie
      #|🎂 birthday-cake birthday cake
      #|🍰 shortcake
      #|🍫 chocolate-bar
      #|🍬 candy
      #|🍿 popcorn
      #|🥛 glass-milk
      #|☕ coffee tea break morning
      #|🍵 teacup-without handle
      #|🍺 beer-mug drink
      #|🍻 clinking-beer mugs
      #|🥂 clinking-glasses
      #|🍷 wine-glass drink
      #|🍸 cocktail-glass
      #|🍹 tropical-drink
      #|🧃 beverage-box
      #|🍴 fork-knife
    ),
  ),
  (
    Activity,
    (
      #|⚽ soccer-ball football
      #|🏀 basketball-hoop
      #|🏈 american-football
      #|⚾ baseball
      #|🎾 tennis-racquet ball
      #|🏐 volleyball
      #|🏉 rugby-football
      #|🎱 billiards
      #|🏓 table-tennis paddle ball
      #|🏸 badminton-racquet shuttlecock
      #|🏒 ice-hockey stick puck
      #|⛳ flag-in hole
      #|🏹 bow-arrow
      #|🎣 fishing-pole fish
      #|🥊 boxing-glove
      #|🥋 martial-arts uniform
      #|⛸️ ice-skate
      #|🎿 ski-ski boot
      #|🏂 snowboarder
      #|🏋️ weight-lifter
      #|🏄 surfer
      #|🏊 swimmer
      #|🚴 bicyclist
      #|🧗 climbing
      #|🧘 in-lotus position
      #|🏆 trophy
      #|🥇 first-place medal
      #|🥈 second-place medal
      #|🥉 third-place medal
      #|🏅 sports-medal
      #|🎪 circus-tent
      #|🎭 performing-arts
      #|🎨 artist-palette
      #|🎬 clapper-board
      #|🎤 microphone
      #|🎧 headphone
      #|🎼 musical-score
      #|🎹 musical-keyboard
      #|🥁 drum-drumsticks
      #|🎷 saxophone
      #|🎺 trumpet
      #|🎸 guitar
      #|🎻 violin
      #|🎲 game-die
      #|🎯 target goal focus hit
      #|🎳 bowling
      #|🎮 video-game
      #|🧩 jigsaw-puzzle piece
      #|🎉 party-popper party tada celebrate
      #|🎊 confetti-ball
      #|🎈 balloon
      #|🎁 wrapped-present gift
      #|🎃 jack-o lantern
      #|🎆 fireworks
      #|🎀 ribbon
      #|🎟️ admission-tickets
    ),
  ),
  (
    Travel,
    (
      #|🚗 automobile car
      #|🚕 taxi cab
      #|🚌 bus
      #|🏎️ racing-car
      #|🚓 police-car
      #|🚑 ambulance
      #|🚒 fire-engine
      #|🚚 delivery-truck
      #|🚜 tractor
      #|🛴 scooter
      #|🚲 bicycle bike
      #|🛵 motor-scooter
      #|🏍️ racing-motorcycle
      #|🚂 steam-locomotive
      #|🚆 train
      #|🚇 metro
      #|🚊 tram
      #|✈️ airplane plane flight
      #|🛫 airplane-departure
      #|🛬 airplane-arriving
      #|🚀 rocket launch ship fast
      #|🚁 helicopter
      #|⛵ sailboat
      #|🚤 speedboat
      #|🛳️ passenger-ship
      #|⛴️ ferry
      #|⚓ anchor
      #|⛽ fuel-pump
      #|🚦 vertical-traffic light
      #|🗺️ world-map map
      #|🗽 statue-liberty
      #|🗼 tokyo-tower
      #|🏰 european-castle
      #|🎡 ferris-wheel
      #|🎢 roller-coaster
      #|🏖️ beach-umbrella beach holiday
      #|🏝️ desert-island beach
      #|🏔️ snow-capped mountain
      #|⛰️ mountain
      #|🌋 volcano
      #|🏕️ camping
      #|⛺ tent
      #|🏠 house-building home
      #|🏡 house-garden
      #|🏢 office-building
      #|🏥 hospital
      #|🏦 bank
      #|🏨 hotel
      #|🏫 school
      #|🏛️ classical-building
      #|⛪ church
      #|🌅 sunrise
      #|🌄 sunrise-over mountains
      #|🌃 night-stars
      #|🌉 bridge-at night
      #|🌍 earth-globe europe africa
    ),
  ),
  (
    Objects,
    (
      #|⌚ watch
      #|📱 mobile-phone phone
      #|💻 laptop code dev computer
      #|⌨️ keyboard
      #|🖥️ desktop-computer
      #|🖨️ printer
      #|📷 camera
      #|🎥 movie-camera
      #|📞 telephone-receiver
      #|📺 television
      #|📻 radio
      #|⏰ alarm-clock time
      #|⌛ hourglass
      #|🔋 battery
      #|🔌 electric-plug
      #|💡 electric-light bulb idea
      #|🔦 electric-torch
      #|💸 money-wings
      #|💰 money-bag money
      #|💳 credit-card
      #|💎 gem-stone
      #|⚖️ scales
      #|🔧 wrench tool fix config
      #|🔨 hammer
      #|🔩 nut-bolt
      #|🧲 magnet
      #|💣 bomb
      #|🔪 hocho
      #|🔮 crystal-ball
      #|💊 pill
      #|💉 syringe
      #|🧪 test-tube lab test experiment
      #|🔬 microscope
      #|🔭 telescope
      #|🧹 broom
      #|🧺 basket
      #|🛁 bathtub
      #|🔑 key password
      #|🚪 door
      #|🛋️ couch-lamp
      #|🛏️ bed
      #|🧸 teddy-bear
      #|🛒 shopping-trolley shop
      #|✉️ envelope mail email
      #|📦 package box build bundle
      #|📅 calendar date
      #|📈 chart-upwards trend up growth
      #|📉 chart-downwards trend down
      #|📋 clipboard
      #|📁 file-folder
      #|📰 newspaper
      #|📚 books
      #|📖 open-book
      #|🔖 bookmark
      #|📎 paperclip
      #|📌 pushpin pin bookmark
      #|📍 round-pushpin
      #|✂️ scissors
      #|📝 memo note doc write
      #|✏️ pencil
      #|🔍 left-pointing-magnifying glass search find
      #|🔒 lock secure auth key
      #|🔓 open-lock
      #|🔔 bell notify
    ),
  ),
  (
    Symbols,
    (
      #|❤️ heart love red
      #|🧡 orange-heart
      #|💛 yellow-heart
      #|💚 green-heart
      #|💙 blue-heart
      #|💜 purple-heart
      #|🖤 black-heart
      #|🤍 white-heart
      #|💔 broken-heart
      #|💕 two-hearts
      #|💯 hundred-points full score
      #|✨ sparkles magic clean shine
      #|💥 collision
      #|💫 dizzy-symbol
      #|💤 sleeping-symbol
      #|💬 speech-balloon
      #|✅ check done pass ok green
      #|❌ cross fail error no
      #|❓ question-ornament
      #|❗ exclamation
      #|⚠️ warning warn alert caution
      #|ℹ️ info help about details
      #|⚡ zap fast bolt perf
      #|⛔ no-entry
      #|🚫 no-entry-sign
      #|♻️ universal-recycling
      #|🔁 repeat loop sync soak
      #|🔄 anticlockwise-downwards upwards open circle arrows
      #|⬆️ upwards-arrow
      #|➡️ rightwards-arrow
      #|⬇️ downwards-arrow
      #|⬅️ leftwards-arrow
      #|↩️ leftwards-arrow-hook
      #|➕ plus add
      #|➖ minus minus remove
      #|✖️ multiplication-x
      #|➗ division
      #|♾️ permanent-paper
      #|🔴 large-red circle
      #|🟠 large-orange circle
      #|🟡 large-yellow circle
      #|🟢 large-green circle
      #|🔵 large-blue circle
      #|🟣 large-purple circle
      #|⚫ medium-circle
      #|⚪ medium-white-circle
      #|🟥 large-red-square
      #|🟩 large-green-square
      #|🟦 large-blue-square
      #|▶️ right-pointing-triangle
      #|⏸️ double-vertical bar
      #|⏹️ square-for stop
      #|🔊 speaker-three sound waves
      #|🔇 speaker-cancellation stroke
      #|🆕 squared-new
      #|🆗 squared-ok
      #|🆘 squared-sos help
      #|🅿️ parking car
      #|♿ wheelchair
      #|🚻 restroom
      #|🏁 chequered-flag finish flag
      #|🚩 triangular-flag on post flag
      #|🎵 musical-note music song
      #|🎶 multiple-musical notes music song
    ),
  ),
]
