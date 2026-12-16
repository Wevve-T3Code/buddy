# Claude Pet - ein kleiner Pixel-Begleiter, der unten am Bildschirmrand chillt.
# Starten: Doppelklick auf "Start-ClaudePet.cmd"
# Linksklick = streicheln, ziehen = herumtragen, Rechtsklick = Menue, Tray-Icon = Pet-Manager

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing

# Ordner fuer den Spielstand: neben der .ps1 bzw. neben der ClaudePet.exe ($PetHome setzt die exe)
$PetDir = $PSScriptRoot
if (-not $PetDir -and $PetHome) { $PetDir = $PetHome }
if (-not $PetDir) { $PetDir = [Environment]::CurrentDirectory }
$StatePath = Join-Path $PetDir 'pet-state.json'
$ErrLog = Join-Path $env:TEMP 'claudepet-errors.log'
$rand = New-Object System.Random
$app = New-Object System.Windows.Application
$app.ShutdownMode = 'OnExplicitShutdown'

# ================================================================ Zustand
$State = @{
    Name = ''; Hunger = 80.0; Happy = 75.0; Answers = @{}
    Born = (Get-Date).ToString('o'); Fed = 0; Pets = 0; Answered = 0
    PixelSize = 7; Freq = 1; Gravity = $false; XmasHat = $true; WeatherFx = $true; Dance = $true; Season = ''; PosX = $null; PosY = $null
}

if (Test-Path $StatePath) {
    try {
        $j = Get-Content $StatePath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($k in 'Name', 'Born') { if ($j.$k) { $State[$k] = [string]$j.$k } }
        foreach ($k in 'Hunger', 'Happy') { if ($null -ne $j.$k) { $State[$k] = [double]$j.$k } }
        foreach ($k in 'Fed', 'Pets', 'Answered', 'PixelSize', 'Freq') { if ($null -ne $j.$k) { $State[$k] = [int]$j.$k } }
        if ($null -ne $j.Gravity) { $State.Gravity = [bool]$j.Gravity }
        if ($null -ne $j.XmasHat) { $State.XmasHat = [bool]$j.XmasHat }
        if ($null -ne $j.WeatherFx) { $State.WeatherFx = [bool]$j.WeatherFx }
        if ($null -ne $j.Dance) { $State.Dance = [bool]$j.Dance }
        if ($j.Lang) { $State.Lang = [string]$j.Lang }
        if ($j.Season -and @('winter', 'spring', 'summer', 'autumn', 'rain') -contains [string]$j.Season) { $State.Season = [string]$j.Season }
        foreach ($k in 'PosX', 'PosY') { if ($null -ne $j.$k) { $State[$k] = [double]$j.$k } }
        if ($j.Answers) { foreach ($p in $j.Answers.PSObject.Properties) { $State.Answers[$p.Name] = [string]$p.Value } }
        if ($j.Saved) {
            $saved = $j.Saved
            if ($saved -isnot [datetime]) { $saved = [datetime]::Parse($saved) }
            $mins = ((Get-Date) - $saved).TotalMinutes
            $State.Hunger = [Math]::Max(10, $State.Hunger - [Math]::Min(60, $mins * 0.8))
        }
    } catch { }
}
$State.PixelSize = [Math]::Max(2, [Math]::Min(12, $State.PixelSize))
$State.Freq = [Math]::Max(0, [Math]::Min(3, $State.Freq))

# ================================================================ Sprache (Deutsch / English)
if (-not $State.Lang) { if ((Get-Culture).TwoLetterISOLanguageName -eq 'de') { $State.Lang = 'de' } else { $State.Lang = 'en' } }
$LangEN = @'
# Deutsch => English ({0},{1},{2} = Platzhalter)
Knusper, knusper! 🍪 => Crunch, crunch! 🍪
Gesund UND lecker! 🍎 => Healthy AND tasty! 🍎
PIZZA! Bester Tag überhaupt! 🍕 => PIZZA! Best day ever! 🍕
Mmmh, wie fancy! 🍣 => Mmmh, so fancy! 🍣
Ist heute Geburtstag?? 🍰 => Is it someone's birthday?? 🍰
KAFFEE! Jetzt bin ich wach! ☕ => COFFEE! Now I'm awake! ☕
Ein paar frische Tokens… nom nom. ✨ => Some fresh tokens… nom nom. ✨
🍪  Keks => 🍪  Cookie
🍎  Apfel => 🍎  Apple
🍕  Pizza => 🍕  Pizza
🍣  Sushi => 🍣  Sushi
🍰  Kuchen => 🍰  Cake
☕  Kaffee => ☕  Coffee
✨  Token-Snack => ✨  Token snack
Hast du heute schon genug Wasser getrunken? 💧 => Have you had enough water today? 💧
Sehr gut! Hydrierte Menschen sind die besten Menschen. 💧 => Great! Hydrated humans are the best humans. 💧
Dann hol dir schnell ein Glas – ich pass solange auf den Bildschirm auf! => Then go grab a glass – I'll watch the screen meanwhile!
Hast du in der letzten Stunde mal Pause gemacht? => Have you taken a break in the last hour?
Vorbildlich! 🌿 => Exemplary! 🌿
Steh doch kurz auf und streck dich. Ich mach mit! 🙆 => Stand up and stretch for a moment. I'll join you! 🙆
Hast du heute schon was Richtiges gegessen? => Have you eaten a proper meal today?
Gut so! Nicht nur ich brauch Futter. 😄 => Good! I'm not the only one who needs food. 😄
Hey! Erst du, dann die Arbeit. Ich bestehe darauf. 🍽️ => Hey! You first, then work. I insist. 🍽️
Wie geht's dir gerade, ganz ehrlich? => How are you doing right now, honestly?
Wie hast du letzte Nacht geschlafen? => How did you sleep last night?
Woran arbeitest du gerade? => What are you working on right now?
»{0}« klingt spannend! Du schaffst das. 💪 => "{0}" sounds exciting! You've got this. 💪
Was ist eigentlich dein Lieblingsessen? => What's your favorite food, by the way?
{0}? Lecker! Das merk ich mir. 😋 => {0}? Yummy! I'll remember that. 😋
Was war bisher das Schönste an deinem Tag? => What has been the best part of your day so far?
Hach, schön. Danke, dass du das mit mir teilst! ✨ => Aww, lovely. Thanks for sharing that with me! ✨
Wenn du jetzt sofort irgendwo sein könntest – wo wärst du? => If you could be anywhere right now – where would you be?
{0}… *träumt mit* 🌴 => {0}… *dreams along* 🌴
Was hörst du gerade so für Musik? => What kind of music are you listening to lately?
{0}! Ich wipp mal mit. 🎵 => {0}! I'll bop along. 🎵
Was willst du heute unbedingt noch schaffen? => What do you really want to get done today?
Okay! Ich frag dich später nach »{0}«. 📝 => Okay! I'll ask you about "{0}" later. 📝
Hund oder Katze? Oder… kleiner Pixel-Blob? 👀 => Dog or cat? Or… little pixel blob? 👀
Interessant. Aber ich bin trotzdem dein Lieblingshaustier, oder? 🥺 => Interesting. But I'm still your favorite pet, right? 🥺
Welche Superkraft hättest du gern? => Which superpower would you like to have?
{0}? Das wär so cool. Ich hätte gern unendlich Kekse. 🍪 => {0}? That would be so cool. I'd like infinite cookies. 🍪
Wasser getrunken => Drank water
Pause gemacht => Took a break
Schon gegessen => Eaten yet
Wie es dir geht => How you feel
Wie du geschlafen hast => How you slept
Woran du arbeitest => What you're working on
Lieblingsessen => Favorite food
Highlight des Tages => Highlight of the day
Traumort => Dream place
Musik => Music
Tagesziel => Goal for today
Lieblingstier => Favorite animal
Superkraft => Superpower
Hihi! 💛 => Hehe! 💛
Das kitzelt! => That tickles!
Mehr Streicheleinheiten bitte! => More pets please!
*schnurrt auf Pixel-Art* => *purrs in pixel art*
Ich mag dich! => I like you!
Hehe, nochmal! => Hehe, again!
Ich chill hier nur ein bisschen. 😌 => Just chilling here a bit. 😌
*summt leise vor sich hin* => *hums quietly*
Du machst das super, übrigens. => You're doing great, by the way.
Vergiss nicht zu blinzeln! 👀 => Don't forget to blink! 👀
Ich wohne jetzt hier. Hoffe, das ist okay. => I live here now. Hope that's okay.
Schöne Fenster hast du da. => Nice windows you've got there.
Kleiner Tipp: Schultern runter, tief durchatmen. 🌬️ => Little tip: drop your shoulders, take a deep breath. 🌬️
*gääähn*… Ist das schon Morgen? ☀️ => *yaaawn*… Is it morning already? ☀️
Ich bin noch nicht ganz da… 😴 => I'm not quite awake yet… 😴
Ein Kaffee wäre jetzt toll… ☕ (Rechtsklick → Füttern) => A coffee would be great right now… ☕ (right-click → Feed)
Es ist so gemütlich unter meiner Decke… ✨ => It's so cozy under my blanket… ✨
Abendstimmung. Mach doch auch bald Feierabend? 🌆 => Evening vibes. Maybe call it a day soon? 🌆
Ich kuschel mich hier ein bisschen ein. => I'll snuggle up here a bit.
Es ist schon spät… solltest du nicht auch schlafen? 🌙 => It's late already… shouldn't you be sleeping too? 🌙
*gähn*… Gute Nacht? 🌙 => *yawn*… Good night? 🌙
Psst, die Pixel schlafen schon. => Shh, the pixels are already asleep.
Juhu, Schnee! ❄️ Wollen wir einen Schneemann bauen? => Yay, snow! ❄️ Shall we build a snowman?
Frühling! 🌸 Alles blüht! => Spring! 🌸 Everything's blooming!
Sommer! 😎 Mütze weg, Kappe auf – wo ist mein Planschbecken? => Summer! 😎 Beanie off, cap on – where's my paddling pool?
Herbst! 🍂 Ich liebe raschelnde Blätter. => Autumn! 🍂 I love rustling leaves.
Oh, es regnet! ☂️ Gut, dass ich meinen Schirm hab. => Oh, it's raining! ☂️ Good thing I have my umbrella.
Guten Morgen… *gähn* ☀️ Noch fünf Minuten… => Good morning… *yawn* ☀️ Five more minutes…
So, jetzt bin ich richtig wach! 😄 => There, now I'm really awake! 😄
Es wird Abend… ich hol meine Kuscheldecke! ✨ => It's getting late… I'll get my cozy blanket! ✨
Zeit fürs Bett… Gute Nacht! 🌙 => Time for bed… Good night! 🌙
Juhu! Ab jetzt heiße ich {0}! 💛 => Yay! From now on my name is {0}! 💛
Hmm, okay! Ich nehm das mal als »so halb«. 😄 => Hmm, okay! I'll take that as a "sort of". 😄
Yay, das freut mich! 😊 => Yay, I'm happy to hear that! 😊
Oh nein… 🫂 Ich bin hier, falls du was brauchst. Mach dir einen Tee? => Oh no… 🫂 I'm here if you need anything. Make yourself a tea?
Verstehe. Danke, dass du's mir erzählst. 💛 => I see. Thanks for telling me. 💛
Wie läuft's mit »{0}«? 📝 => How's it going with "{0}"? 📝
Wie kommst du mit »{0}« voran? => How are you getting on with "{0}"?
Ich hab grad voll Lust auf {0}… 🤤 => I'm really craving {0} right now… 🤤
Ich stell mir grad vor, wir wären in {0}. 🌴 => I'm imagining we're in {0} right now. 🌴
Mmmh, das tut gut… 😌 => Mmmh, that feels nice… 😌
*schmilzt dahin* => *melts away*
Mehr! Mehr! => More! More!
Ooh, genau da! 💛 => Ooh, right there! 💛
*schnarch*… hehe… 💤 => *snore*… hehe… 💤
*gähn*… ist schon Morgen? 🌙 => *yawn*… is it morning already? 🌙
*gähn*… oh, hi! 👋 => *yawn*… oh, hi! 👋
Ich bin pappsatt… vielleicht später! 😮‍💨 => I'm stuffed… maybe later! 😮‍💨
Da bin ich! 👋 => Here I am! 👋
 Und das ist ja sogar dein Lieblingsessen! =>  And it's even your favorite food!
 Jetzt bin ich voll. 😌 =>  Now I'm full. 😌
Wiii! => Wheee!
Wuuuh! => Woooh!
Höher! => Higher!
*schlürf* => *slurp*
mmmh… => mmmh…
Ich geh mal auf Entdeckungstour! 🧭 => I'm going exploring! 🧭
Mal schauen, was da drüben ist… 👀 => Let's see what's over there… 👀
Kleiner Spaziergang! 🚶 => Little walk! 🚶
Aua! 😵 => Ouch! 😵
Autsch!! 💫 => Owww!! 💫
Uff… das tat weh. 🤕 => Oof… that hurt. 🤕
Aua aua… alles dreht sich… 😵‍💫 => Ow ow… everything's spinning… 😵‍💫
Schau mal, ich kann klettern! 🦎 => Look, I can climb! 🦎
Huch, ganz schön hoch hier! 😳 => Whoa, it's pretty high up here! 😳
Hallooo von hier oben! 👋 => Hellooo from up here! 👋
Ich bin ein Gecko! 🦎 => I'm a gecko! 🦎
Raschel, raschel! 🍂 => Rustle, rustle! 🍂
Frühling! 🌸 Hüpf durch die Blumen! => Spring! 🌸 Hopping through the flowers!
Pfützenspringen! 💦☂️ => Puddle jumping! 💦☂️
Hüpf, hüpf! 🐇 => Hop, hop! 🐇
Juhuu! ✨ => Woohoo! ✨
Boing boing! 😄 => Boing boing! 😄
Ich hab so viel Energie! => I have so much energy!
Schnee! ❄️ Ich bau einen Schneemann! => Snow! ❄️ I'm building a snowman!
Juhu, es schneit! ☃️ => Yay, it's snowing! ☃️
Schneeflocken fangen! ❄️😛 => Catching snowflakes! ❄️😛
Darf ich vorstellen: Herr Schneemann! ☃️ => May I introduce: Mr. Snowman! ☃️
Tadaa! ☃️ Schön, oder? => Ta-da! ☃️ Pretty, right?
Mein Schneemann hat sogar einen Schal! ☃️ => My snowman even has a scarf! ☃️
Planschbecken! 😎💦 => Paddling pool! 😎💦
Sommer, Sonne, Planschen! ☀️ => Summer, sun, splashing! ☀️
Ab ins kühle Nass! 💦 => Into the cool water! 💦
Platsch! 💦 => Splash! 💦
Herrlich kühl! 😎 => Lovely and cool! 😎
Quietscheentchen, du bist mein Freund! 🦆 => Rubber ducky, you're my friend! 🦆
Wasserschlacht! 💦💦 => Water fight! 💦💦
Sommer ist die beste Jahreszeit! ☀️ => Summer is the best season! ☀️
Mein Teddy! 🧸💕 => My teddy! 🧸💕
*knuddel* 🧸 => *hug* 🧸
Teddy und ich sind beste Freunde! 🧸 => Teddy and I are best friends! 🧸
Kurz kuscheln… 🧸 => Quick cuddle… 🧸
🎵 Oh, »{0}«! Da muss ich tanzen! => 🎵 Oh, "{0}"! I have to dance to this!
🎵 Musik! Da muss ich tanzen! => 🎵 Music! I have to dance!
Oh, ich mag das Lied! 🎶 => Oh, I like this song! 🎶
*wipp, wipp* 🎵 => *bop, bop* 🎵
Party! 🎉🎶 => Party! 🎉🎶
Oh, die Musik ist aus… 🥺 => Oh, the music stopped… 🥺
Das war ein guter Song! 🎶 => That was a good song! 🎶
*schnauf* Tanzen macht müde! 😅 => *pant* Dancing is tiring! 😅
🎶 »{0}« – guter Song! => 🎶 "{0}" – good song!
✅ Verbunden über deinen API-Schlüssel. => ✅ Connected via your API key.
✅ Nutzt Claude Code auf diesem PC (deine Claude-Anmeldung). => ✅ Using Claude Code on this PC (your Claude login).
⚠ Claude Code ist da, aber nicht angemeldet. Einmal anmelden oder unten einen API-Schlüssel eintragen. => ⚠ Claude Code is installed but not logged in. Log in once, or enter an API key below.
⚠ Noch keine Verbindung. Claude Code installieren und anmelden, oder unten einen API-Schlüssel eintragen. => ⚠ Not connected yet. Install Claude Code and log in, or enter an API key below.
Ich warte noch auf Claudes Antwort… ⏳ => Still waiting for Claude's answer… ⏳
Ich kann Claude noch nicht erreichen. 🥺 Schau mal im Pet-Manager unter „Claude fragen“. => I can't reach Claude yet. 🥺 Check "Ask Claude" in the pet manager.
Moment, ich frag Claude… 🤔 => Hold on, asking Claude… 🤔
Moment, ich frag Claude => Hold on, asking Claude
Claude hat geantwortet! 📜 Ich zeig dir alles im Chatfenster. => Claude answered! 📜 I'll show you everything in the chat window.
Claude hat gerade nicht geantwortet. Versuch es gleich nochmal. => Claude didn't answer just now. Try again in a moment.
🥺 {0} => 🥺 {0}
Claude hat zu lange gebraucht. Frag mich gleich nochmal! => Claude took too long. Ask me again in a moment!
Claude Code ist noch nicht angemeldet. Im Pet-Manager unter „Claude fragen“ steht, wie du mich verbindest. => Claude Code isn't logged in yet. "Ask Claude" in the pet manager explains how to connect me.
Das hat nicht geklappt: {0} => That didn't work: {0}
Ich komme gerade nicht ins Internet. 📡 => I can't reach the internet right now. 📡
Der API-Schlüssel stimmt nicht. Schau mal im Pet-Manager nach. 🔑 => The API key is wrong. Please check the pet manager. 🔑
Der API-Schlüssel darf das leider nicht. 🔑 => Sorry, that API key isn't allowed to do this. 🔑
Zu viele Fragen auf einmal – kurz durchatmen und gleich nochmal! 😅 => Too many questions at once – take a breath and try again soon! 😅
Claude ist gerade sehr beschäftigt. Gleich nochmal probieren! => Claude is very busy right now. Try again in a moment!
Das hat nicht geklappt ({0}): {1} => That didn't work ({0}): {1}
Darauf möchte Claude lieber nicht antworten. => Claude would rather not answer that.
Fragen ➤ => Ask ➤
Claude fragen => Ask Claude
{0} fragt Claude => {0} asks Claude
💬 {0} fragt Claude => 💬 {0} asks Claude
Stell eine Frage – {0} leitet sie an Claude weiter und bringt dir die Antwort. ✨ => Ask a question – {0} passes it on to Claude and brings you the answer. ✨
Claude denkt nach… => Claude is thinking…
Dein Pet => Your pet
Du arbeitest? Dann arbeite ich mit! 💻 => You're working? Then I'll work too! 💻
Ich tippe auch mal was… 💻 => I'll type something too… 💻
Team-Work! ⌨️ => Teamwork! ⌨️
Ich schreib schnell ein bisschen Code… ✨ => Let me write a little code… ✨
Puh, genug getippt! 🙆 => Phew, enough typing! 🙆
Commit & Pause! ☕ => Commit & break! ☕
Fertig für jetzt! ✨ => Done for now! ✨
Hmm… ich bin auf einmal sooo müde… 😪 => Hmm… I'm suddenly sooo tired… 😪
*gääähn* … nur kurz die Augen ausruhen… => *yaaawn* … just resting my eyes for a sec…
Warum ist es so gemütlich hier… 😴 => Why is it so cozy here… 😴
Huch! Ich hab NICHT geschlafen! 😳 => Whoa! I was NOT sleeping! 😳
W-was? Ich war wach! 👀 => W-what? I was awake! 👀
*schreck* … ich hab nur nachgedacht! => *startled* … I was just thinking!
Hi! 👋 Ich bin dein neues Claude-Pet. Wie willst du mich nennen? => Hi! 👋 I'm your new Claude pet. What do you want to call me?
Da bist du ja! {0} hat Huuunger… 🥺 => There you are! {0} is so hungry… 🥺
*gähn*… Guten Morgen! {0} ist noch ganz verschlafen. ☀️ => *yawn*… Good morning! {0} is still very sleepy. ☀️
Guten Abend! {0} hat schon die Kuscheldecke an. ✨ => Good evening! {0} already has the cozy blanket on. ✨
Psst… {0} wollte eigentlich gerade schlafen gehen. 🌙 => Shh… {0} was just about to go to sleep. 🌙
Hey, {0} ist wieder da! 👋 => Hey, {0} is back! 👋
*gäääähn* => *yaaaawn*
Okay, vielleicht ein andermal. 🙂 => Okay, maybe another time. 🙂
Ich bin vor Hunger aufgewacht… 🥺 => I woke up because I'm hungry… 🥺
Mein Bauch grummelt… 🥺 (Rechtsklick → Füttern) => My tummy is rumbling… 🥺 (right-click → Feed)
Hast du vielleicht einen Keks für mich? 🍪 => Do you have a cookie for me? 🍪
Huuuunger… => Huuungry…
Claude Pet – Manager => Claude Pet – Manager
// STATUS => // STATUS
// NAME => // NAME
// FÜTTERN => // FEED
// AKTIONEN => // ACTIONS
// CLAUDE FRAGEN => // ASK CLAUDE
// EINSTELLUNGEN => // SETTINGS
// GEDÄCHTNIS => // MEMORY
Satt => Full
Laune => Mood
Umbenennen => Rename
♥ Streicheln => ♥ Pet
❓ Frag mich was => ❓ Ask me something
☾ Ins Bett => ☾ To bed
☀ Aufwecken => ☀ Wake up
Herholen => Bring here
Verstecken => Hide
Zeigen => Show
Dein Pet leitet deine Fragen an Claude weiter. Rechtsklick → „Claude etwas fragen…“ oder hier den Chat öffnen. => Your pet forwards your questions to Claude. Right-click → "Ask Claude…" or open the chat here.
💬 Chat öffnen => 💬 Open chat
Verbindung: entweder Claude Code auf diesem PC (einmal im Terminal „claude“ starten und anmelden) oder ein eigener API-Schlüssel von platform.claude.com. Der Schlüssel wird verschlüsselt nur auf diesem PC gespeichert; Anfragen über den Schlüssel werden über dein API-Konto abgerechnet. => Connection: either Claude Code on this PC (run "claude" once in a terminal and log in) or your own API key from platform.claude.com. The key is stored encrypted on this PC only; requests using the key are billed to your API account.
Speichern => Save
Entfernen => Remove
Größe => Size
Fragen => Questions
Tageszeit => Time of day
Jahreszeit => Season
🌐 Sprache => 🌐 Language
Oft (alle 5–10 Min.) => Often (every 5–10 min)
Normal (alle 12–25 Min.) => Normal (every 12–25 min)
Selten (alle 30–60 Min.) => Rarely (every 30–60 min)
Nie (nur auf Wunsch) => Never (only on request)
Automatisch (nach Uhrzeit) => Automatic (by clock)
Morgen – müde & verschlafen => Morning – tired & sleepy
Tag – fit & munter => Day – fit & lively
Abend – mit Kuscheldecke => Evening – with cozy blanket
Nacht – ab ins Bett => Night – off to bed
Automatisch (nach Datum) => Automatic (by date)
❄️ Winter – Schnee & Schneemann => ❄️ Winter – snow & snowman
🌸 Frühling – Blumen => 🌸 Spring – flowers
☀️ Sommer – Sonne & Planschbecken => ☀️ Summer – sun & paddling pool
🍂 Herbst – Laub => 🍂 Autumn – leaves
🌧️ Regenwetter – mit Schirm => 🌧️ Rainy – with umbrella
🎵 Tanzen, wenn auf dem Gerät Musik läuft (Spotify & Co.) => 🎵 Dance when music is playing on this device (Spotify & co.)
❄ Fallende Schneeflocken, Blätter & Regentropfen anzeigen => ❄ Show falling snowflakes, leaves & raindrops
👕 Saison-Outfit (Winter: Weihnachtsmütze · Sommer: Kappe & Sonnenbrille) => 👕 Seasonal outfit (winter: Santa hat · summer: cap & sunglasses)
Schwerkraft – fällt nach dem Loslassen runter auf die Taskleiste => Gravity – falls down onto the taskbar when released
Ohne Schwerkraft bleibt dein Pet genau da sitzen, wo du es hinziehst – überall am Bildschirm, auch auf anderen Monitoren. => Without gravity your pet stays exactly where you drag it – anywhere on the screen, even on other monitors.
Das hat sich dein Pet aus euren Gesprächen gemerkt. => This is what your pet remembers from your chats.
Vergessen => Forget
Alles vergessen => Forget everything
Pet beenden => Quit pet
(noch nichts – beantworte ein paar Fragen!) => (nothing yet – answer a few questions!)
(noch namenlos) => (no name yet)
Heute geschlüpft 🐣 => Hatched today 🐣
Seit 1 Tag bei dir => With you for 1 day
Seit {0} Tagen bei dir => With you for {0} days
Gefüttert: {0}×   ·   Gestreichelt: {1}×   ·   Fragen beantwortet: {2} => Fed: {0}×   ·   Petted: {1}×   ·   Questions answered: {2}
{0}   ·   Satt {1}%   ·   Laune {2}% => {0}   ·   Full {1}%   ·   Mood {2}%
{0} macht gerade Pause (versteckt). => {0} is taking a break (hidden).
{0} schläft gerade in seinem Bettchen. 💤 => {0} is sleeping in their little bed. 💤
{0} isst gerade. Mampf! => {0} is eating. Munch!
{0} hat Hunger! 🥺 => {0} is hungry! 🥺
{0} ist noch ganz verschlafen. ☕ würde helfen. => {0} is still very sleepy. ☕ would help.
{0} kuschelt sich in seine Decke. ✨ => {0} is snuggled up in their blanket. ✨
{0} ist müde und will ins Bett. 🌙 => {0} is tired and wants to go to bed. 🌙
{0} ist richtig glücklich! 💛 => {0} is really happy! 💛
{0} ist ein bisschen traurig. Streichel ihn mal? => {0} is a little sad. Maybe give them a pet?
{0} chillt gemütlich am Bildschirmrand. => {0} is chilling at the edge of the screen.
Soll dein Pet wirklich alles vergessen, was du ihm erzählt hast? => Should your pet really forget everything you told it?
Pet-Manager öffnen => Open pet manager
Pet zeigen / verstecken => Show / hide pet
Pet herholen => Bring pet here
Beenden => Quit
Status => Status
🍽  Füttern => 🍽  Feed
♥  Streicheln => ♥  Pet
🎠  Schaukeln gehen => 🎠  Go swinging
Gleich! Ich bin noch beschäftigt. 🙂 => In a moment! I'm still busy. 🙂
Setz mich erst unten ab, dann klettere ich zur Schaukel! 🎠 => Put me down at the bottom first, then I'll climb to the swing! 🎠
Juhu, ich geh schaukeln! 🎠 => Yay, I'm going swinging! 🎠
🧭  Ausflug machen => 🧭  Go on a trip
Setz mich erst unten ab, dann geh ich los! 🙂 => Put me down at the bottom first, then I'll go! 🙂
🌦  Draußen spielen => 🌦  Play outside
🗓  Jahreszeit => 🗓  Season
❄  Winter => ❄  Winter
🌸  Frühling => 🌸  Spring
☀  Sommer => ☀  Summer
🍂  Herbst => 🍂  Autumn
🌧  Regenwetter => 🌧  Rainy
❄  Fallende Partikel => ❄  Falling particles
🎵  Bei Musik tanzen => 🎵  Dance to music
🎶 Mach Musik an, dann tanz ich! => 🎶 Put some music on and I'll dance!
Okay, ich hör nur still zu. 🎧 => Okay, I'll just listen quietly. 🎧
🚀  Mit Windows starten => 🚀  Start with Windows
Das geht nur, wenn ich als ClaudePet.exe laufe. 🙂 => That only works when I'm running as ClaudePet.exe. 🙂
Okay, ich starte nicht mehr automatisch. 💤 => Okay, I won't start automatically anymore. 💤
Juhu! Ab jetzt bin ich nach dem Hochfahren gleich da! 🚀 => Yay! From now on I'll be here right after startup! 🚀
🐇  Hüpfen! => 🐇  Hop!
🧸  Teddy geben => 🧸  Give teddy
💬  Claude etwas fragen… => 💬  Ask Claude…
Was soll ich Claude fragen? 🤔 => What should I ask Claude? 🤔
🗨  Chat mit Claude öffnen => 🗨  Open chat with Claude
❓  Frag mich was! => ❓  Ask me something!
✏  Umbenennen… => ✏  Rename…
Wie soll ich ab jetzt heißen? => What should my name be from now on?
☾  Ins Bett bringen => ☾  Put to bed
☀  Aufwecken => ☀  Wake up
⚙  Pet-Manager… => ⚙  Pet manager…
👁  Verstecken => 👁  Hide
👋  Tschüss (beenden) => 👋  Bye (quit)
🌐  Sprache => 🌐  Language
Wuiii! 🎢 => Wheee! 🎢
Hier gefällt's mir! 📍 => I like it here! 📍
Schöne Aussicht von hier! => Nice view from here!
Ooh, neuer Platz! => Ooh, a new spot!
Hier bleib ich. 😌 => I'm staying here. 😌
Ich spreche jetzt Deutsch! 🇩🇪 => I speak English now! 🇬🇧
'@
$TrExact = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
$TrPats = New-Object System.Collections.ArrayList
foreach ($ln in ($LangEN -split "`r?`n")) {
    if (-not $ln.Trim() -or $ln.StartsWith('#')) { continue }
    $ix = $ln.IndexOf(' => '); if ($ix -lt 0) { continue }
    $de = $ln.Substring(0, $ix); $en = $ln.Substring($ix + 4)
    if ($de -match '\{\d\}') {
        $rx = '^' + ([regex]::Escape($de) -replace '\\\{(\d)\}', '(?<g$1>.+?)') + '$'
        [void]$TrPats.Add(@{ Re = New-Object regex($rx, [Text.RegularExpressions.RegexOptions]::Singleline); En = $en })
    } else { $TrExact[$de] = $en }
}
function Tr([string]$s) {
    if ($State.Lang -ne 'en' -or [string]::IsNullOrEmpty($s)) { return $s }
    $v = $null
    if ($TrExact.TryGetValue($s, [ref]$v)) { return $v }
    foreach ($pt in $TrPats) {
        $m = $pt.Re.Match($s)
        if ($m.Success) {
            $r = $pt.En
            for ($i = 0; $i -lt 4; $i++) {
                $g = $m.Groups["g$i"]
                if ($g.Success) { $gv = $g.Value; $w = $null; if ($TrExact.TryGetValue($gv, [ref]$w)) { $gv = $w }; $r = $r.Replace("{$i}", $gv) }
            }
            return $r
        }
    }
    return $s
}
# Feste Texte in Fenstern und Menues merken, damit man sie jederzeit umschalten kann
$TrOrig = New-Object System.Collections.ArrayList
function Register-UiTr($root) {
    if ($null -eq $root) { return }
    if ($root -is [Windows.Window] -and $root.Title) { [void]$TrOrig.Add(@{ El = $root; Prop = 'Title'; Orig = [string]$root.Title }) }
    if ($root -is [Windows.Controls.TextBlock]) { if ($root.Text) { [void]$TrOrig.Add(@{ El = $root; Prop = 'Text'; Orig = $root.Text }) } }
    elseif ($root -is [Windows.Controls.HeaderedItemsControl]) { if ($root.Header -is [string]) { [void]$TrOrig.Add(@{ El = $root; Prop = 'Header'; Orig = $root.Header }) } }
    elseif ($root -is [Windows.Controls.ContentControl] -and $root.Content -is [string]) { [void]$TrOrig.Add(@{ El = $root; Prop = 'Content'; Orig = $root.Content }) }
    foreach ($ch in @([Windows.LogicalTreeHelper]::GetChildren($root))) { if ($ch -is [Windows.DependencyObject]) { Register-UiTr $ch } }
}
function Set-UiTr { foreach ($e in $TrOrig) { try { $e.El.($e.Prop) = Tr $e.Orig } catch { } } }
function Update-TrayLang {
    if (-not $cms) { return }
    foreach ($it in $cms.Items) { if ($it -is [System.Windows.Forms.ToolStripMenuItem]) { if (-not $it.Tag) { $it.Tag = $it.Text }; $it.Text = Tr ([string]$it.Tag) } }
}
function Set-PetLang([string]$l) {
    if ($l -eq $State.Lang) { return }
    $State.Lang = $l
    Save-PetState
    Set-UiTr; Update-TrayLang
    if ($Mg.Win) { Update-Manager; Update-MemoryList; $Mg.MClaudeStatus.Text = Get-ClaudeRouteText; $Mg.MLang.SelectedIndex = [int]($l -eq 'en') }
    Update-ChatWindow
    Show-Bubble 'Ich spreche jetzt Deutsch! 🇩🇪' 4
}

function Save-PetState {
    $o = [ordered]@{
        Name = $State.Name; Hunger = [Math]::Round($State.Hunger, 1); Happy = [Math]::Round($State.Happy, 1)
        Answers = $State.Answers; Born = $State.Born; Fed = $State.Fed; Pets = $State.Pets; Answered = $State.Answered
        PixelSize = $State.PixelSize; Freq = $State.Freq; Gravity = $State.Gravity; XmasHat = $State.XmasHat; WeatherFx = $State.WeatherFx; Dance = $State.Dance; Season = $State.Season; Lang = $State.Lang
        PosX = $null; PosY = $null; Saved = (Get-Date).ToString('o')
    }
    if ($win -and $win.IsVisible -and $Anim.Mode -ne 'fall' -and $Anim.Mode -ne 'drag' -and $Anim.Mode -ne 'edge') {
        $o.PosX = [Math]::Round($win.Left, 1); $o.PosY = [Math]::Round($win.Top, 1)
    } else { $o.PosX = $State.PosX; $o.PosY = $State.PosY }
    $State.PosX = $o.PosX; $State.PosY = $o.PosY
    try { $o | ConvertTo-Json -Depth 4 | Set-Content -Path $StatePath -Encoding UTF8 } catch { }
}

# ================================================================ Inhalte
$Foods = @(
    @{ Name = 'Keks';        Icon = '🍪'; Val = 15; Say = 'Knusper, knusper! 🍪' }
    @{ Name = 'Apfel';       Icon = '🍎'; Val = 20; Say = 'Gesund UND lecker! 🍎' }
    @{ Name = 'Pizza';       Icon = '🍕'; Val = 40; Say = 'PIZZA! Bester Tag überhaupt! 🍕' }
    @{ Name = 'Sushi';       Icon = '🍣'; Val = 30; Say = 'Mmmh, wie fancy! 🍣' }
    @{ Name = 'Kuchen';      Icon = '🍰'; Val = 25; Say = 'Ist heute Geburtstag?? 🍰' }
    @{ Name = 'Kaffee';      Icon = '☕'; Val = 5;  Say = 'KAFFEE! Jetzt bin ich wach! ☕'; Coffee = $true }
    @{ Name = 'Token-Snack'; Icon = '✨'; Val = 10; Say = 'Ein paar frische Tokens… nom nom. ✨' }
)
# Pixel-Bilder vom Essen: jede Zeile ein String, '.' = leer, Buchstaben = Farbe aus Pal.
# Gegessen wird von oben (dort ist sein Mund) - Bissen fuer Bissen.
$FoodArt = @{
    'Keks'   = @{ Bites = 3; Pal = @{ c = '#FFE0A458'; d = '#FF5A3A22'; l = '#FFF0C27E' }; Rows = @(
        '.cccc.',
        'cldccc',
        'ccccdc',
        'cdcccc',
        'cccdcc',
        '.cccc.') }
    'Apfel'  = @{ Bites = 4; Pal = @{ r = '#FFD8343A'; h = '#FFF27A7A'; s = '#FF6B4423'; g = '#FF5DB85A'; d = '#FFA8222B' }; Rows = @(
        '..sgg.',
        '..s...',
        '.rrrr.',
        'rhrrrr',
        'rhrrrr',
        'rrrrrd',
        '.rrrd.') }
    'Pizza'  = @{ Bites = 4; Pal = @{ y = '#FFF6C945'; r = '#FFC0392B'; c = '#FFC98A4B'; o = '#FFE8A93A' }; Rows = @(
        '..yy..',
        '..yy..',
        '.yryy.',
        '.yyyo.',
        'yyyryy',
        'yryyyy',
        'cccccc') }
    'Sushi'  = @{ Bites = 3; Pal = @{ o = '#FFFF8A5B'; l = '#FFFFB08A'; w = '#FFFAF7F2'; n = '#FF2E3B2E'; g = '#FFE6E0D6' }; Rows = @(
        '.oolo.',
        'oonloo',
        'wwnwww',
        'wwnwgw',
        '.wnww.') }
    'Kuchen' = @{ Bites = 4; Pal = @{ k = '#FFD8343A'; w = '#FFFFFBF5'; p = '#FFF2A2B8'; y = '#FFF3D98B'; s = '#FF6B8E23' }; Rows = @(
        '...s..',
        '..kk..',
        'wwwwww',
        'pppppp',
        'yyyyyy',
        'pppppp',
        'yyyyyy') }
    'Token-Snack' = @{ Bites = 3; Pal = @{ g = '#FFFFC94A'; w = '#FFFFF1B0'; o = '#FFD97757' }; Rows = @(
        '..g..',
        '.gwg.',
        'gwowg',
        '.gwg.',
        '..g..') }
    'Kaffee' = @{ Bites = 0; Pal = @{ m = '#FFFFF6EC'; b = '#FF6B4423'; o = '#FFD97757'; s = '#FFE6D8C8' }; Rows = @(
        'mbbbbm..',
        'mmmmmmmm',
        'moooom.m',
        'mmmmmmmm',
        '.mmmm...') }
}

$Questions = @(
    @{ Key = 'wasser'; Label = 'Wasser getrunken'; Type = 'yn'; Q = 'Hast du heute schon genug Wasser getrunken? 💧'
       Yes = 'Sehr gut! Hydrierte Menschen sind die besten Menschen. 💧'; No = 'Dann hol dir schnell ein Glas – ich pass solange auf den Bildschirm auf!' }
    @{ Key = 'pause'; Label = 'Pause gemacht'; Type = 'yn'; Q = 'Hast du in der letzten Stunde mal Pause gemacht?'
       Yes = 'Vorbildlich! 🌿'; No = 'Steh doch kurz auf und streck dich. Ich mach mit! 🙆' }
    @{ Key = 'gegessen'; Label = 'Schon gegessen'; Type = 'yn'; Q = 'Hast du heute schon was Richtiges gegessen?'
       Yes = 'Gut so! Nicht nur ich brauch Futter. 😄'; No = 'Hey! Erst du, dann die Arbeit. Ich bestehe darauf. 🍽️' }
    @{ Key = 'laune'; Label = 'Wie es dir geht'; Type = 'mood'; Q = 'Wie geht''s dir gerade, ganz ehrlich?' }
    @{ Key = 'schlaf'; Label = 'Wie du geschlafen hast'; Type = 'mood'; Q = 'Wie hast du letzte Nacht geschlafen?' }
    @{ Key = 'projekt'; Label = 'Woran du arbeitest'; Type = 'open'; Q = 'Woran arbeitest du gerade?'; Reply = '»{a}« klingt spannend! Du schaffst das. 💪' }
    @{ Key = 'essen'; Label = 'Lieblingsessen'; Type = 'open'; Q = 'Was ist eigentlich dein Lieblingsessen?'; Reply = '{a}? Lecker! Das merk ich mir. 😋' }
    @{ Key = 'highlight'; Label = 'Highlight des Tages'; Type = 'open'; Q = 'Was war bisher das Schönste an deinem Tag?'; Reply = 'Hach, schön. Danke, dass du das mit mir teilst! ✨' }
    @{ Key = 'ort'; Label = 'Traumort'; Type = 'open'; Q = 'Wenn du jetzt sofort irgendwo sein könntest – wo wärst du?'; Reply = '{a}… *träumt mit* 🌴' }
    @{ Key = 'musik'; Label = 'Musik'; Type = 'open'; Q = 'Was hörst du gerade so für Musik?'; Reply = '{a}! Ich wipp mal mit. 🎵' }
    @{ Key = 'ziel'; Label = 'Tagesziel'; Type = 'open'; Q = 'Was willst du heute unbedingt noch schaffen?'; Reply = 'Okay! Ich frag dich später nach »{a}«. 📝' }
    @{ Key = 'tier'; Label = 'Lieblingstier'; Type = 'open'; Q = 'Hund oder Katze? Oder… kleiner Pixel-Blob? 👀'; Reply = 'Interessant. Aber ich bin trotzdem dein Lieblingshaustier, oder? 🥺' }
    @{ Key = 'superkraft'; Label = 'Superkraft'; Type = 'open'; Q = 'Welche Superkraft hättest du gern?'; Reply = '{a}? Das wär so cool. Ich hätte gern unendlich Kekse. 🍪' }
)

$PetLines = @('Hihi! 💛', 'Das kitzelt!', 'Mehr Streicheleinheiten bitte!', '*schnurrt auf Pixel-Art*', 'Ich mag dich!', 'Hehe, nochmal!')
$IdleLines = @(
    'Ich chill hier nur ein bisschen. 😌', '*summt leise vor sich hin*', 'Du machst das super, übrigens.',
    'Vergiss nicht zu blinzeln! 👀', 'Ich wohne jetzt hier. Hoffe, das ist okay.', 'Schöne Fenster hast du da.',
    'Kleiner Tipp: Schultern runter, tief durchatmen. 🌬️'
)
$MorningLines = @('*gääähn*… Ist das schon Morgen? ☀️', 'Ich bin noch nicht ganz da… 😴', 'Ein Kaffee wäre jetzt toll… ☕ (Rechtsklick → Füttern)')
$EveningLines = @('Es ist so gemütlich unter meiner Decke… ✨', 'Abendstimmung. Mach doch auch bald Feierabend? 🌆', 'Ich kuschel mich hier ein bisschen ein.')
$NightLines = @('Es ist schon spät… solltest du nicht auch schlafen? 🌙', '*gähn*… Gute Nacht? 🌙', 'Psst, die Pixel schlafen schon.')

# ================================================================ Farben & Pixel
function New-Brush([string]$hex) { (New-Object Windows.Media.BrushConverter).ConvertFromString($hex) }
$C = @{
    Orange = New-Brush '#FFD97757'; Dark = New-Brush '#FF1E1410'
    Wood = New-Brush '#FF8B5A3C'; WoodLight = New-Brush '#FFB07A52'; Pillow = New-Brush '#FFFFF8F0'
    Blanket = New-Brush '#FF7C9CD6'; BlanketLight = New-Brush '#FFB9CCF0'; BlanketDot = New-Brush '#FF5D7BBE'
    BlanketShade = New-Brush '#FF6A88C6'; PillowShade = New-Brush '#FFE9DFD3'; Zzz = New-Brush '#FF8A7AB8'
    Cap = New-Brush '#FF6F8FD8'; CapLight = New-Brush '#FF9DB4E8'; CapBand = New-Brush '#FFF4F1EA'
    HatRed = New-Brush '#FFD93A3A'; HatRedDark = New-Brush '#FFAE2630'; HatWhite = New-Brush '#FFFAF7F2'
    Shine = New-Brush '#FFFFFFFF'
    Cheek = New-Brush '#FFF7A1B5'
    Lid = New-Brush '#FFA9B1BB'; LidDark = New-Brush '#FF7E8792'; LaptopBase = New-Brush '#FF5F6873'
    ScreenGlow = New-Brush '#FFBFEFFF'; Logo = New-Brush '#FFD97757'
    SunCap = New-Brush '#FF3A9AD9'; SunCapLight = New-Brush '#FF7CC4F0'; SunCapDark = New-Brush '#FF246FA6'
    Shades = New-Brush '#FF1B1F2A'; ShadesShine = New-Brush '#FF8C9AB8'
    Umb = New-Brush '#FFF2C14E'; UmbDark = New-Brush '#FFD9952B'; UmbHandle = New-Brush '#FF6B4A3A'
}

function New-Px($cv, [double]$u, [double]$x, [double]$y, [double]$w, [double]$h, $brush) {
    $r = New-Object Windows.Shapes.Rectangle
    $r.Width = $w * $u; $r.Height = $h * $u; $r.Fill = $brush; $r.SnapsToDevicePixels = $true
    [Windows.Controls.Canvas]::SetLeft($r, $x * $u); [Windows.Controls.Canvas]::SetTop($r, $y * $u)
    [void]$cv.Children.Add($r)
    return $r
}

# Figur nach Vorlage: 12 x 8 Pixel
function New-Sprite($cv, [double]$u, [switch]$NoCap) {
    $cv.Children.Clear()
    $cv.Width = 12 * $u; $cv.Height = 8 * $u
    [Windows.Media.RenderOptions]::SetEdgeMode($cv, [Windows.Media.EdgeMode]::Aliased)
    $o = $C.Orange
    $sp = @{ U = $u }
    $sp.ArmL = New-Px $cv $u 0 2 2 2 $o
    $sp.ArmR = New-Px $cv $u 10 2 2 2 $o
    [void](New-Px $cv $u 2 0 8 6 $o)
    $sp.LegA = @((New-Px $cv $u 2 6 1 2 $o), (New-Px $cv $u 7 6 1 2 $o))
    $sp.LegB = @((New-Px $cv $u 4 6 1 2 $o), (New-Px $cv $u 9 6 1 2 $o))
    # Grosse Kulleraugen (2 breit, 3 hoch) mit grossem und kleinem Glanzpunkt
    $sp.EyeL = New-Px $cv $u 3 1 2 3 $C.Dark
    $sp.EyeR = New-Px $cv $u 7 1 2 3 $C.Dark
    $sp.ShineL = New-Px $cv $u 3 1 1 1 $C.Shine
    $sp.ShineR = New-Px $cv $u 7 1 1 1 $C.Shine
    $sp.Shine2L = New-Px $cv $u 4 3 1 1 $C.Shine
    $sp.Shine2R = New-Px $cv $u 8 3 1 1 $C.Shine
    # Rosa Baeckchen (beim Streicheln)
    $sp.CheekL = New-Px $cv $u 2 4 2 1 $C.Cheek
    $sp.CheekR = New-Px $cv $u 8 4 2 1 $C.Cheek
    $sp.CheekL.Visibility = 'Collapsed'; $sp.CheekR.Visibility = 'Collapsed'
    # Kuscheldecke (abends) - liegt unter den Augen, ueber Bauch und Beinansatz
    $bl = New-Object System.Collections.ArrayList
    [void]$bl.Add((New-Px $cv $u 1 4.5 10 1 $C.BlanketLight))
    [void]$bl.Add((New-Px $cv $u 1 5.5 10 1.5 $C.Blanket))
    foreach ($col in 2, 5, 8) { [void]$bl.Add((New-Px $cv $u $col 5.5 1 0.75 $C.BlanketDot)) }
    foreach ($col in 3.5, 6.5) { [void]$bl.Add((New-Px $cv $u $col 6.25 1 0.75 $C.BlanketDot)) }
    foreach ($b in $bl) { $b.Visibility = 'Collapsed' }
    $sp.Blanket = $bl
    $sp.Mouth = New-Px $cv $u 5 4 2 1 $C.Dark
    $sp.Mouth.Visibility = 'Collapsed'
    # Schlafmuetze (im Bett)
    $cap = New-Object System.Collections.ArrayList
    if (-not $NoCap) {
        [void]$cap.Add((New-Px $cv $u 2 -1 8 1 $C.CapBand))
        [void]$cap.Add((New-Px $cv $u 3 -2 6 1 $C.Cap))
        [void]$cap.Add((New-Px $cv $u 4 -3 5 1 $C.CapLight))
        [void]$cap.Add((New-Px $cv $u 6 -4 4 1 $C.Cap))
        [void]$cap.Add((New-Px $cv $u 9 -5 2 1 $C.Cap))
        [void]$cap.Add((New-Px $cv $u 11 -5 1 2 $C.Cap))
        [void]$cap.Add((New-Px $cv $u 11 -3 1 1 $C.CapBand))   # Bommel
        foreach ($r in $cap) { $r.Visibility = 'Collapsed' }
    }
    # Kleine Weihnachtsmuetze (sitzt schief rechts auf dem Kopf)
    $hat = New-Object System.Collections.ArrayList
    [void]$hat.Add((New-Px $cv $u 4 -1 6 1 $C.HatWhite))     # weisser Rand
    [void]$hat.Add((New-Px $cv $u 5 -2 4 1 $C.HatRed))
    [void]$hat.Add((New-Px $cv $u 5 -2 1 1 $C.HatRedDark))
    [void]$hat.Add((New-Px $cv $u 6 -3 3 1 $C.HatRed))
    [void]$hat.Add((New-Px $cv $u 8 -4 2 1 $C.HatRed))
    [void]$hat.Add((New-Px $cv $u 10 -4 1 1 $C.HatRedDark))  # Zipfel haengt runter
    [void]$hat.Add((New-Px $cv $u 10 -3 1 1 $C.HatWhite))    # Bommel
    foreach ($r in $hat) { $r.Visibility = 'Collapsed' }
    $sp.Hat = $hat
    $sp.Cap = $cap
    # Sommer: Basecap mit Schirm nach vorne
    $sc = New-Object System.Collections.ArrayList
    [void]$sc.Add((New-Px $cv $u 3 -2 6 1 $C.SunCap))
    [void]$sc.Add((New-Px $cv $u 2 -1 8 1 $C.SunCap))
    [void]$sc.Add((New-Px $cv $u 4 -2 2 0.5 $C.SunCapLight))
    [void]$sc.Add((New-Px $cv $u 5.5 -2.5 1 0.5 $C.SunCapDark))      # Knopf oben
    [void]$sc.Add((New-Px $cv $u 2 -0.35 8 0.35 $C.SunCapDark))       # Band
    [void]$sc.Add((New-Px $cv $u 8 -0.6 4.2 0.6 $C.SunCapDark))       # Schirm
    foreach ($r in $sc) { $r.Visibility = 'Collapsed' }
    $sp.SunCap = $sc
    # Sommer: coole Sonnenbrille (liegt ueber den Augen)
    $sg = New-Object System.Collections.ArrayList
    [void]$sg.Add((New-Px $cv $u 2.5 1.1 3.2 2.6 $C.Shades))
    [void]$sg.Add((New-Px $cv $u 6.3 1.1 3.2 2.6 $C.Shades))
    [void]$sg.Add((New-Px $cv $u 5.6 1.5 0.8 0.45 $C.Shades))         # Steg
    [void]$sg.Add((New-Px $cv $u 2 1.3 0.6 0.45 $C.Shades))           # Buegel
    [void]$sg.Add((New-Px $cv $u 9.4 1.3 0.6 0.45 $C.Shades))
    [void]$sg.Add((New-Px $cv $u 2.9 1.45 1 0.45 $C.ShadesShine))     # Glanz
    [void]$sg.Add((New-Px $cv $u 6.7 1.45 1 0.45 $C.ShadesShine))
    foreach ($r in $sg) { $r.Visibility = 'Collapsed' }
    $sp.Shades = $sg
    # Regen: gelber Regenschirm in der rechten Hand
    $um = New-Object System.Collections.ArrayList
    [void]$um.Add((New-Px $cv $u 10.3 -3.6 0.45 5.4 $C.UmbHandle))     # Stiel bis zur Hand
    [void]$um.Add((New-Px $cv $u 8.8 -7.1 0.45 0.6 $C.UmbHandle))      # Spitze
    [void]$um.Add((New-Px $cv $u 6 -6.5 6 1 $C.Umb))
    [void]$um.Add((New-Px $cv $u 4 -5.5 10 1 $C.Umb))
    [void]$um.Add((New-Px $cv $u 3 -4.5 12 1 $C.Umb))
    [void]$um.Add((New-Px $cv $u 7 -6.5 1 1 $C.UmbDark))
    [void]$um.Add((New-Px $cv $u 6 -5.5 1 2 $C.UmbDark))
    [void]$um.Add((New-Px $cv $u 11 -5.5 1 2 $C.UmbDark))
    [void]$um.Add((New-Px $cv $u 10 -6.5 1 1 $C.UmbDark))
    foreach ($sx in 3, 5, 7, 9, 11, 13) { [void]$um.Add((New-Px $cv $u $sx -3.5 1 0.5 $C.Umb)) }   # Wellenrand
    foreach ($r in $um) { $r.Visibility = 'Collapsed' }
    $sp.Umbrella = $um
    return $sp
}

# ================================================================ Fenster
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Claude Pet" WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Topmost="True" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize"
        Width="480" Height="220">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Background" Value="#FFD97757"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" Padding="11,3" CornerRadius="11">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="RoundBox" TargetType="TextBox">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border Background="White" BorderBrush="#FFEBC9B6" BorderThickness="2" CornerRadius="11" Padding="7,2">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid>
    <!-- Sprechblase: runde Blase + Zipfel, der zum Pet zeigt (oben oder unten) -->
    <Grid x:Name="Bubble" VerticalAlignment="Bottom" HorizontalAlignment="Left" Margin="125,0,0,40"
          Visibility="Collapsed" MaxWidth="240">
      <Grid.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="2" Direction="270" Opacity="0.2"/></Grid.Effect>
      <Grid.RenderTransform><ScaleTransform x:Name="BubbleScale" ScaleX="1" ScaleY="1"/></Grid.RenderTransform>
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Border x:Name="BubbleBody" Grid.Row="1" Background="#FFFFFBF5" BorderBrush="#FFD97757" BorderThickness="2.5"
              CornerRadius="18" Padding="14,10,14,10">
        <StackPanel>
          <TextBlock x:Name="BubbleText" TextWrapping="Wrap" FontFamily="Segoe UI" FontWeight="Bold" FontSize="13" Foreground="#FF3B2A20" LineHeight="18"/>
          <Grid x:Name="AnswerPanel" Visibility="Collapsed" Margin="0,8,0,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBox x:Name="AnswerBox" Style="{StaticResource RoundBox}" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="13" Height="26" MinWidth="120"/>
            <Button x:Name="AnswerOk" Grid.Column="1" Content="OK" Margin="6,0,0,0" FontFamily="Segoe UI" FontWeight="Bold"/>
          </Grid>
        </StackPanel>
      </Border>
      <!-- Zipfel unten (Blase ueber dem Pet) -->
      <Path x:Name="TailDown" Grid.Row="2" HorizontalAlignment="Left" Margin="40,-3,0,0"
            Data="M 0,0 C 4,2 8,7 9,15 C 11,8 15,3 20,0" Fill="#FFFFFBF5" Stroke="#FFD97757" StrokeThickness="2.5"
            StrokeLineJoin="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
      <!-- Zipfel oben (Blase unter dem Pet) -->
      <Path x:Name="TailUp" Grid.Row="0" HorizontalAlignment="Left" Margin="40,0,0,-3" Visibility="Collapsed"
            Data="M 0,15 C 4,13 8,8 9,0 C 11,7 15,12 20,15" Fill="#FFFFFBF5" Stroke="#FFD97757" StrokeThickness="2.5"
            StrokeLineJoin="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
    </Grid>
    <Canvas x:Name="Stage" Width="64" Height="36" VerticalAlignment="Top" HorizontalAlignment="Center" Cursor="Hand">
      <Canvas x:Name="PetCanvas" RenderTransformOrigin="0.5,1">
        <Canvas.RenderTransform>
          <TransformGroup>
            <ScaleTransform x:Name="PetScale" ScaleX="1" ScaleY="1"/>
            <TranslateTransform x:Name="PetMove"/>
          </TransformGroup>
        </Canvas.RenderTransform>
      </Canvas>
      <TextBlock x:Name="Food" FontFamily="Segoe UI Emoji" Visibility="Collapsed" IsHitTestVisible="False"/>
      <TextBlock x:Name="Zzz" FontFamily="Consolas" FontWeight="Bold" Foreground="#FF8A7AB8" Text="z" Visibility="Collapsed" IsHitTestVisible="False"/>
    </Canvas>
  </Grid>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
foreach ($n in 'Bubble', 'BubbleBody', 'BubbleScale', 'TailUp', 'TailDown', 'BubbleText', 'AnswerPanel', 'AnswerBox', 'AnswerOk', 'Stage', 'PetCanvas', 'PetScale', 'PetMove', 'Food', 'Zzz') {
    Set-Variable -Name $n -Value $win.FindName($n)
}

$wa = [System.Windows.SystemParameters]::WorkArea
$clock = [Diagnostics.Stopwatch]::StartNew()
$Anim = @{
    T = 0.0; Last = 0.0; Mode = 'idle'; Dir = -1; ModeUntil = 4.0
    NextBlink = 2.0; BlinkEnd = 0.0; HappyUntil = 0.0; YawnUntil = 0.0; NextYawn = 8.0; NextLook = 5.0; LookEnd = 0.0
    Eyes = ''; MouthState = ''; Arms = ''; Look = 0; LegFrame = -1; Blanket = $false; Tired = $false
    Phase = ''; PhaseOverride = ''; CaffeineUntil = [datetime]::MinValue; SleepAt = 0.0
    Vy = 0.0; LandStart = 0.0; EatPhase = ''; EatEnd = 0.0; FoodY = 0.0; EatFood = $null
    BubbleUntil = 0.0; Ask = $null; LastQ = ''; Started = $false; Hidden = $false; Quitting = $false; ErrLogged = $false
    LastInteract = Get-Date
    NextQuestion = (Get-Date).AddMinutes(4 + $rand.Next(4))
    NextChatter = (Get-Date).AddMinutes(2 + $rand.Next(3))
    Particles = New-Object System.Collections.ArrayList
    Live = $null; Prev = $null; BedBack = $null; BedFront = $null; BedScale = $null; Zs = @()
    BedPhase = ''; BedT0 = 0.0; Cap = $false; EyesShut = $false
    StrokeX = $null; StrokeDir = 0; StrokeCount = 0; StrokeDist = 0.0; StrokeT = 0.0; StrokeCool = 0.0; ArmsUpUntil = 0.0; BubbleT0 = 0.0
    Blush = $false; BlushUntil = 0.0
    FoodCv = $null; FoodRot = $null; FoodPx = $null; FoodFu = 3; FoodW = 0.0; FoodTopRow = 0; FoodBites = 0
    EatT0 = 0.0; BiteN = 0; BiteDone = $false; EatArms = 'hold'; NextSteam = 0.0
    Bits = New-Object System.Collections.ArrayList
    DrowsyUntil = 0.0; NextNod = 0.0; NodUntil = 0.0; NodDeep = $false
    Laptop = $null; LidScale = $null; Glow = $null; WorkT0 = 0.0; WorkUntil = 0.0; WorkPhase = ''; WorkCool = 30.0
    WorkScore = 0.0; NextActCheck = 0.0; NextCode = 0.0
    MusicLevel = 0.0; MusicLoud = 0.0; MusicOn = $false; NextAudio = 0.0; NextSongCheck = 0.0; Song = ''; DanceDirty = $false; DanceGreetAt = -100.0
    SeasonNow = ''; NextSeasonCheck = 0.0; NextFlake = 0.0; Umbrella = $false; HopProp = ''; HopLanded = -1
}
$Mg = @{ Win = $null }

# ================================================================ Gesicht / Koerper
function Update-SpriteFace($sp) {
    if (-not $sp) { return }
    $u = $sp.U
    # Kulleraugen: 2 breit, 3 hoch (Zeile 1-3). Auch muede/traurig bleiben sie gross.
    $shine = $true; $shine2 = $true
    switch ($Anim.Eyes) {
        'closed' { $h = [Math]::Max(2, [Math]::Round($u / 2)); $y = 3 * $u - $h / 2; $shine = $false; $shine2 = $false }
        'tired'  { $h = 2 * $u; $y = 2 * $u; $shine2 = $false }        # Lid etwas runter, aber noch gross
        'down'   { $h = 2 * $u; $y = 2 * $u }                           # schaut runter (auf den Laptop)
        'wide'   { $h = 3 * $u; $y = 0.7 * $u }                         # hellwach (Kaffee!)
        'sad'    { $h = 3 * $u; $y = $u }                               # extra gross und glaenzend
        default  { $h = 3 * $u; $y = $u }
    }
    foreach ($e in $sp.EyeL, $sp.EyeR) { $e.Height = $h; [Windows.Controls.Canvas]::SetTop($e, $y) }
    $exL = (3 + $Anim.Look) * $u; $exR = (7 + $Anim.Look) * $u
    [Windows.Controls.Canvas]::SetLeft($sp.EyeL, $exL)
    [Windows.Controls.Canvas]::SetLeft($sp.EyeR, $exR)
    # grosser Glanzpunkt oben links, kleiner unten rechts
    $sv = 'Collapsed'; if ($shine) { $sv = 'Visible' }
    $s2v = 'Collapsed'; if ($shine2) { $s2v = 'Visible' }
    $ss = [Math]::Max(2, [Math]::Round($u * 0.85)); if ($Anim.Eyes -eq 'sad') { $ss = [Math]::Max(2, [Math]::Round($u * 1.1)) }
    $s2 = [Math]::Max(1, [Math]::Round($u * 0.45))
    $in = [Math]::Max(1, [Math]::Round($u * 0.2))
    foreach ($pair in @(@($sp.ShineL, $sp.Shine2L, $exL), @($sp.ShineR, $sp.Shine2R, $exR))) {
        $sh = $pair[0]; $sh.Visibility = $sv; $sh.Width = $ss; $sh.Height = $ss
        [Windows.Controls.Canvas]::SetLeft($sh, $pair[2] + $in)
        [Windows.Controls.Canvas]::SetTop($sh, $y + $in)
        $sh2 = $pair[1]; $sh2.Visibility = $s2v; $sh2.Width = $s2; $sh2.Height = $s2
        [Windows.Controls.Canvas]::SetLeft($sh2, $pair[2] + 2 * $u - $in - $s2)
        [Windows.Controls.Canvas]::SetTop($sh2, $y + $h - $in - $s2)
    }
    switch ($Anim.MouthState) {
        'open'  { $sp.Mouth.Visibility = 'Visible'; $sp.Mouth.Height = $u }
        'small' { $sp.Mouth.Visibility = 'Visible'; $sp.Mouth.Height = [Math]::Max(1, [Math]::Round($u / 2)) }
        default { $sp.Mouth.Visibility = 'Collapsed' }
    }
    # Arme: unten, hoch, Essen festhalten oder abwechselnd tippen
    $ay = 2; $ayR = $null; $axL = 0; $axR = 10
    switch ($Anim.Arms) {
        'up'    { $ay = 1 }
        'hold'  { $ay = 3; $axL = 1; $axR = 9 }
        'type1' { $ay = 3; $ayR = 3.6 }
        'type2' { $ay = 3.6; $ayR = 3 }
    }
    if ($null -eq $ayR) { $ayR = $ay }
    if ($Anim.Umbrella -and $sp -eq $Anim.Live) { $ayR = 1; $axR = 10 }   # rechte Hand haelt den Schirm
    [Windows.Controls.Canvas]::SetTop($sp.ArmL, $ay * $u); [Windows.Controls.Canvas]::SetTop($sp.ArmR, $ayR * $u)
    [Windows.Controls.Canvas]::SetLeft($sp.ArmL, $axL * $u); [Windows.Controls.Canvas]::SetLeft($sp.ArmR, $axR * $u)
    if ($sp.CheekL) {
        $chv = 'Collapsed'; if ($Anim.Blush) { $chv = 'Visible' }
        $sp.CheekL.Visibility = $chv; $sp.CheekR.Visibility = $chv
    }
    $bv = 'Collapsed'; if ($Anim.Blanket) { $bv = 'Visible' }
    foreach ($b in $sp.Blanket) { $b.Visibility = $bv }
    $cv = 'Collapsed'; if ($Anim.Cap) { $cv = 'Visible' }
    foreach ($r in $sp.Cap) { $r.Visibility = $cv }
    # Weihnachtsmuetze - ausser im Bett, da traegt er die Schlafmuetze
    # Saison-Outfit - ausser im Bett, da traegt er die Schlafmuetze
    $outfit = $State.XmasHat -and -not ($Anim.Cap -and $sp.Cap.Count -gt 0)
    $sea = Get-Season
    $hv = 'Collapsed'; if ($outfit -and $sea -eq 'winter') { $hv = 'Visible' }
    foreach ($r in $sp.Hat) { $r.Visibility = $hv }
    $scv = 'Collapsed'; if ($outfit -and $sea -eq 'summer') { $scv = 'Visible' }
    foreach ($r in $sp.SunCap) { $r.Visibility = $scv }
    foreach ($r in $sp.Shades) { $r.Visibility = $scv }
    $uv = 'Collapsed'; if ($Anim.Umbrella -and $sp -eq $Anim.Live) { $uv = 'Visible' }
    foreach ($r in $sp.Umbrella) { $r.Visibility = $uv }
}
function Update-Face { Update-SpriteFace $Anim.Live; Update-SpriteFace $Anim.Prev }
function Set-Eyes([string]$m)  { if ($Anim.Eyes -ne $m) { $Anim.Eyes = $m; Update-Face } }
function Set-Mouth([string]$m) { if ($Anim.MouthState -ne $m) { $Anim.MouthState = $m; Update-Face } }
function Set-Arms([string]$m)  { if ($Anim.Arms -ne $m) { $Anim.Arms = $m; Update-Face } }
function Set-Look([int]$d)     { if ($Anim.Look -ne $d) { $Anim.Look = $d; Update-Face } }

function Set-Legs([int]$f) {
    if ($Anim.LegFrame -eq $f) { return }
    $Anim.LegFrame = $f
    $u = $Anim.Live.U
    foreach ($l in $Anim.Live.LegA) { $hh = 2 * $u; if ($f -eq 1) { $hh = $u }; $l.Height = $hh }
    foreach ($l in $Anim.Live.LegB) { $hh = 2 * $u; if ($f -eq 2) { $hh = $u }; $l.Height = $hh }
}

# ================================================================ Buehne mit Bett
# Fenster = [Platz fuer Blase oben] + Buehne (9 Pixel hoch) + [Platz fuer Blase unten]
$BubbleRoom = 175
$Anim.Dpi = 1.0

# Bildschirm (Monitor), auf dem das Pet gerade sitzt - in WPF-Einheiten
function Get-PetScreen {
    $u = $State.PixelSize
    $cx = $win.Left + $win.Width / 2
    $cy = $win.Top + $BubbleRoom + 5 * $u
    $k = $Anim.Dpi
    $pt = New-Object System.Drawing.Point ([int]($cx * $k)), ([int]($cy * $k))
    $s = [System.Windows.Forms.Screen]::FromPoint($pt)
    $wk = $s.WorkingArea; $bd = $s.Bounds
    return @{
        WL = $wk.Left / $k; WT = $wk.Top / $k; WR = $wk.Right / $k; WB = $wk.Bottom / $k
        BL = $bd.Left / $k; BT = $bd.Top / $k; BR = $bd.Right / $k; BB = $bd.Bottom / $k
    }
}
function Get-Pad { ($win.Width - 12 * $State.PixelSize) / 2 }
function Get-Floor { (Get-PetScreen).WB - $BubbleRoom - 9 * $State.PixelSize }
function Get-MinLeft { (Get-PetScreen).WL - (Get-Pad) }
function Get-MaxLeft { (Get-PetScreen).WR - $win.Width + (Get-Pad) }

# Sorgt dafuer, dass das Pet ganz auf dem Bildschirm bleibt
function Limit-PetPosition {
    $s = Get-PetScreen
    $u = $State.PixelSize
    $pad = Get-Pad
    $win.Left = [Math]::Max($s.BL - $pad, [Math]::Min($s.BR - $win.Width + $pad, $win.Left))
    $win.Top = [Math]::Max($s.BT - $BubbleRoom, [Math]::Min($s.BB - $BubbleRoom - 9 * $u, $win.Top))
}

# Sitzt er gerade am Boden (Taskleiste) oder irgendwo frei platziert?
function Test-OnFloor { $win.Top -ge (Get-Floor) - 3 }

# Setzt das Bett ohne Animation in den passenden Zustand (liegt drin / ist weg)
function Update-Bed {
    $u = $State.PixelSize
    if ($Anim.Mode -eq 'sleep') {
        $Anim.BedBack.Visibility = 'Visible'; $Anim.BedFront.Visibility = 'Visible'
        $Anim.BedBack.Opacity = 1; $Anim.BedFront.Opacity = 1
        $Anim.BedScale.ScaleY = 1
        [Windows.Controls.Canvas]::SetTop($PetCanvas, 1.5 * $u)
        $Anim.BedPhase = 'sleep'; $Anim.Cap = $true; $Anim.EyesShut = $true
    } else {
        $Anim.BedBack.Visibility = 'Collapsed'; $Anim.BedFront.Visibility = 'Collapsed'
        [Windows.Controls.Canvas]::SetTop($PetCanvas, $u)
        $PetMove.Y = 0
        $Anim.BedPhase = ''; $Anim.Cap = $false; $Anim.EyesShut = $false
        foreach ($z in $Anim.Zs) { $z.Visibility = 'Collapsed' }
    }
    Update-Face
}

function Get-Smooth([double]$x) { $x = [Math]::Max(0, [Math]::Min(1, $x)); return $x * $x * (3 - 2 * $x) }

# Kleiner Teddy: b = Fell, l = heller Bauch/Schnauze, d = Augen, n = Nase, r = rote Schleife
$TeddyArt = @{
    Pal = @{ b = '#FFA86B3C'; l = '#FFE2B486'; d = '#FF1E1410'; n = '#FF4A2A18'; r = '#FFD93A3A'; o = '#FF7E4A26' }
    Rows = @(
        'o....o',
        'bbbbbb',
        'bdbbdb',
        'bblnlb',
        '.rrrr.',
        'bbllbb',
        'bbllbb',
        '.o..o.')
}
function Add-Teddy($cv, [double]$fu, [double]$x0, [double]$y0) {
    $rows = $TeddyArt.Rows
    for ($y = 0; $y -lt $rows.Count; $y++) {
        for ($x = 0; $x -lt $rows[$y].Length; $x++) {
            $ch = [string]$rows[$y][$x]
            if ($ch -eq '.') { continue }
            $r = New-Object Windows.Shapes.Rectangle
            $r.Width = $fu; $r.Height = $fu; $r.Fill = New-Brush $TeddyArt.Pal[$ch]; $r.IsHitTestVisible = $false
            [Windows.Controls.Canvas]::SetLeft($r, $x0 + $x * $fu); [Windows.Controls.Canvas]::SetTop($r, $y0 + $y * $fu)
            [void]$cv.Children.Add($r)
        }
    }
}

$BrushCache = @{}
function Get-CachedBrush([string]$hex) {
    if (-not $BrushCache.ContainsKey($hex)) { $BrushCache[$hex] = New-Brush $hex }
    return $BrushCache[$hex]
}
function Add-PixelArt($cv, [double]$fu, [double]$x0, [double]$y0, $rows, $pal) {
    for ($y = 0; $y -lt $rows.Count; $y++) {
        for ($x = 0; $x -lt $rows[$y].Length; $x++) {
            $ch = [string]$rows[$y][$x]
            if ($ch -eq '.') { continue }
            $r = New-Object Windows.Shapes.Rectangle
            $r.Width = $fu; $r.Height = $fu; $r.Fill = Get-CachedBrush $pal[$ch]; $r.IsHitTestVisible = $false
            [Windows.Controls.Canvas]::SetLeft($r, $x0 + $x * $fu); [Windows.Controls.Canvas]::SetTop($r, $y0 + $y * $fu)
            [void]$cv.Children.Add($r)
        }
    }
}
# Teil-Bild mit eigenem Skalier-Transform (Ursprung unten Mitte) - fuer "Aufploppen"
function New-ArtPart($parent, [double]$fu, [double]$x, [double]$y, $rows, $pal) {
    $cv = New-Object Windows.Controls.Canvas
    $cv.IsHitTestVisible = $false
    $w = 0; foreach ($row in $rows) { $w = [Math]::Max($w, $row.Length) }
    $cv.Width = $w * $fu; $cv.Height = $rows.Count * $fu
    [Windows.Controls.Canvas]::SetLeft($cv, $x); [Windows.Controls.Canvas]::SetTop($cv, $y)
    $cv.RenderTransformOrigin = New-Object Windows.Point(0.5, 1)
    $sc = New-Object Windows.Media.ScaleTransform(1, 1)
    $cv.RenderTransform = $sc
    Add-PixelArt $cv $fu 0 0 $rows $pal
    [void]$parent.Children.Add($cv)
    return $sc
}
function Get-Pop([double]$x) {
    if ($x -le 0) { return 0.0 }
    if ($x -ge 1) { return 1.0 }
    return 1 + 2.2 * [Math]::Pow($x - 1, 3) + 1.2 * [Math]::Pow($x - 1, 2)
}

# Schneemann: w = Schnee, s = Schatten, k = Kohle/Hut, o = Karotte, r = Schal, b = Aestchen
$SnowmanArt = @{
    Pal  = @{ w = '#FFF7FBFF'; s = '#FFC9DBF0'; k = '#FF2B2B33'; o = '#FFF08A2C'; r = '#FFD93A3A'; b = '#FF7A4E2D' }
    Base = @('..wwww..', '.wwwkww.', 'wwwwwwww', 'wwwkwwws', 'swwwwwss', '.ssssss.')
    Head = @('..wwww..', '.wkwwkw.', '.wwwwww.', '..wsss..')
    Deco = @('...kkkk...', '..kkkkkk..', '..........', '..........', '.....oooo.', '..rrrrrr..', '......r...', 'b........b', '.b......b.')
}
# Quietscheente: y = gelb, d = Auge, o = Schnabel
$DuckArt = @{ Pal = @{ y = '#FFFFD84A'; d = '#FF1E1410'; o = '#FFF08A2C'; l = '#FFFFEFA0' }; Rows = @('..yy.', '..ydo', 'ylyy.', '.yyy.') }
# Herbst-Laubhaufen
$LeafArt = @{
    Pal  = @{ o = '#FFE07B39'; r = '#FFC4502E'; y = '#FFE8B14A'; n = '#FF9C5B2E' }
    Rows = @('.....o......', '...royo.r...', '..oyrnoroy..', '.roynoroyron', 'nroyoroonyro')
}
$FlowerArt = @{
    Rows = @('.p.', 'pcp', '.p.', '.g.', 'gg.')
    Pals = @(
        @{ p = '#FFF7A1C4'; c = '#FFFFE066'; g = '#FF5FAE4E' },
        @{ p = '#FFB79CF0'; c = '#FFFFF3B0'; g = '#FF5FAE4E' },
        @{ p = '#FFFFFFFF'; c = '#FFFFC94A'; g = '#FF5FAE4E' })
}

function Build-Stage([int]$u) {
    # Fuesse sollen nach einer Groessenaenderung an derselben Stelle bleiben
    $feet = $win.Top + $BubbleRoom + 9 * $State.PixelSize
    $State.PixelSize = $u
    $Stage.Margin = New-Object Windows.Thickness(0, $BubbleRoom, 0, 0)
    $Stage.Children.Clear()
    $Anim.Particles.Clear()
    $Stage.Width = 16 * $u; $Stage.Height = 9 * $u
    [Windows.Media.RenderOptions]::SetEdgeMode($Stage, [Windows.Media.EdgeMode]::Aliased)
    # ---- Bett hinten: Kopfteil mit Pfosten, Fussteil, Kissen
    $back = New-Object Windows.Controls.Canvas
    $back.Width = 16 * $u; $back.Height = 9 * $u; $back.IsHitTestVisible = $true
    [void]$Stage.Children.Add($back)
    [void](New-Px $back $u 0 2 1 7 $C.Wood)          # Pfosten links
    [void](New-Px $back $u 0 1 1 1 $C.WoodLight)     # Knauf
    [void](New-Px $back $u 1 3 1 5 $C.WoodLight)     # Kopfteil-Brett
    [void](New-Px $back $u 1 3 1 1 $C.Wood)
    [void](New-Px $back $u 15 5 1 4 $C.Wood)         # Pfosten rechts
    [void](New-Px $back $u 15 4 1 1 $C.WoodLight)    # Knauf
    [void](New-Px $back $u 14 6 1 2 $C.WoodLight)    # Fussteil-Brett
    [void](New-Px $back $u 1 3 3 2 $C.Pillow)        # Kissen
    [void](New-Px $back $u 1 4 3 1 $C.PillowShade)
    # ---- Sommer: Planschbecken, hinterer Rand + Wasser (hinter dem Pet)
    $pb = New-Object Windows.Controls.Canvas
    $pb.IsHitTestVisible = $false; $pb.Visibility = 'Collapsed'
    $pb.Width = 16 * $u; $pb.Height = 9 * $u
    $pb.RenderTransformOrigin = New-Object Windows.Point(0.5, 1)
    $Anim.PoolBackSc = New-Object Windows.Media.ScaleTransform(1, 1)
    $pb.RenderTransform = $Anim.PoolBackSc
    $rimB = Get-CachedBrush '#FF3FA2DE'; $rimL = Get-CachedBrush '#FF8FD3F5'; $rimW = Get-CachedBrush '#FFF4FBFF'
    [void](New-Px $pb $u 0.6 5.5 14.8 1 $rimB)
    [void](New-Px $pb $u 0.9 5.55 14.2 0.3 $rimL)
    foreach ($sx in 2.5, 6.5, 10.5, 13.8) { [void](New-Px $pb $u $sx 5.5 1 1 $rimW) }
    [void](New-Px $pb $u 1 6.4 14 0.9 (Get-CachedBrush '#FF7FD2F4'))
    [void](New-Px $pb $u 2 6.55 3 0.2 (Get-CachedBrush '#FFD4F3FF'))
    [void](New-Px $pb $u 10 6.6 2 0.2 (Get-CachedBrush '#FFD4F3FF'))
    [void]$Stage.Children.Add($pb)
    $Anim.PoolBack = $pb
    # ---- das Pet
    # ---- Schaukel (haengt oben am Bildschirmrand, Drehpunkt = Fusspunkt oben)
    $Anim.SwingLen = 14 * $u
    $sw = New-Object Windows.Controls.Canvas
    $sw.IsHitTestVisible = $false; $sw.Visibility = 'Collapsed'
    $sw.Width = 16 * $u; $sw.Height = $Anim.SwingLen + $u
    [Windows.Controls.Canvas]::SetLeft($sw, 0); [Windows.Controls.Canvas]::SetTop($sw, 9 * $u)
    $sw.RenderTransformOrigin = New-Object Windows.Point(0.5, 0)
    $Anim.SwingRot = New-Object Windows.Media.RotateTransform(0)
    $Anim.SwingScale = New-Object Windows.Media.ScaleTransform(1, 1)
    $swg = New-Object Windows.Media.TransformGroup
    $swg.Children.Add($Anim.SwingScale); $swg.Children.Add($Anim.SwingRot)
    $sw.RenderTransform = $swg
    $rope = '#FFC9A27A'; $ropeD = '#FF9C7A55'
    [void](New-Px $sw 1 (3.2 * $u) 0 ([Math]::Max(2, 0.4 * $u)) $Anim.SwingLen (New-Brush $rope))
    [void](New-Px $sw 1 (12.4 * $u) 0 ([Math]::Max(2, 0.4 * $u)) $Anim.SwingLen (New-Brush $rope))
    for ($ry = 0; $ry -lt 14; $ry += 2) {      # Seil-Knoten-Muster
        [void](New-Px $sw 1 (3.2 * $u) ($ry * $u) ([Math]::Max(2, 0.4 * $u)) ([Math]::Max(1, 0.3 * $u)) (New-Brush $ropeD))
        [void](New-Px $sw 1 (12.4 * $u) ($ry * $u) ([Math]::Max(2, 0.4 * $u)) ([Math]::Max(1, 0.3 * $u)) (New-Brush $ropeD))
    }
    [void](New-Px $sw $u 2.4 0 1.9 0.5 $C.Wood)                                         # Haken oben
    [void](New-Px $sw $u 11.6 0 1.9 0.5 $C.Wood)
    [void](New-Px $sw 1 (2.4 * $u) $Anim.SwingLen (11.2 * $u) (0.9 * $u) $C.Wood)        # Sitzbrett
    [void](New-Px $sw 1 (2.4 * $u) $Anim.SwingLen (11.2 * $u) (0.3 * $u) $C.WoodLight)
    [void]$Stage.Children.Add($sw)
    $Anim.SwingCv = $sw
    [void]$Stage.Children.Add($PetCanvas)
    [Windows.Controls.Canvas]::SetLeft($PetCanvas, 2 * $u)
    $Anim.Live = New-Sprite $PetCanvas $u
    # ---- Bett vorne: Bettdecke (atmet mit) + Rahmen
    $front = New-Object Windows.Controls.Canvas
    $front.Width = 16 * $u; $front.Height = 9 * $u
    [void]$Stage.Children.Add($front)
    $quilt = New-Object Windows.Controls.Canvas
    $quilt.Width = 16 * $u; $quilt.Height = 8 * $u
    $quilt.RenderTransformOrigin = New-Object Windows.Point(0.5, 1)
    $Anim.BedScale = New-Object Windows.Media.ScaleTransform(1, 1)
    $quilt.RenderTransform = $Anim.BedScale
    # Teddy liegt im Arm neben ihm - vor ihm, aber unter der Decke
    Add-Teddy $front ([Math]::Max(2, [Math]::Round($u * 0.6))) (10.2 * $u) (3.1 * $u)
    [void]$front.Children.Add($quilt)
    [void](New-Px $quilt $u 1 5 14 1 $C.BlanketLight)  # umgeschlagener Rand
    [void](New-Px $quilt $u 1 6 14 2 $C.Blanket)
    [void](New-Px $quilt $u 1 7 14 1 $C.BlanketShade)
    foreach ($col in 2, 5, 8, 11, 14) { [void](New-Px $quilt $u $col 6 1 1 $C.BlanketDot) }
    foreach ($col in 3, 6, 9, 12) { [void](New-Px $quilt $u $col 7 1 1 $C.BlanketDot) }
    [void](New-Px $front $u 0 8 16 1 $C.Wood)            # Bettrahmen
    [void](New-Px $front $u 1 8 14 1 $C.WoodLight)
    [void](New-Px $front $u 1 8 14 0.34 $C.Wood)
    $back.Visibility = 'Collapsed'; $front.Visibility = 'Collapsed'
    $Anim.BedBack = $back; $Anim.BedFront = $front
    [void]$Stage.Children.Add($Food)
    $Anim.Bits.Clear()
    # ---- Laptop (Deckel von hinten gesehen, mit kleinem Logo), steht vor seinem Bauch
    $lap = New-Object Windows.Controls.Canvas
    $lap.IsHitTestVisible = $false; $lap.Visibility = 'Collapsed'
    $lid = New-Object Windows.Controls.Canvas
    $lid.Width = 8 * $u; $lid.Height = 2.7 * $u
    $lid.RenderTransformOrigin = New-Object Windows.Point(0.5, 1)
    $Anim.LidScale = New-Object Windows.Media.ScaleTransform(1, 1)
    $lid.RenderTransform = $Anim.LidScale
    [Windows.Controls.Canvas]::SetLeft($lid, 4 * $u); [Windows.Controls.Canvas]::SetTop($lid, 5.8 * $u)
    $Anim.Glow = New-Px $lid $u 0.5 0 7 0.3 $C.ScreenGlow               # Bildschirmlicht ueber dem Rand
    [void](New-Px $lid $u 0 0.25 8 2.45 $C.LidDark)
    [void](New-Px $lid $u 0.25 0.5 7.5 1.95 $C.Lid)
    # kleiner Herz-Sticker auf dem Deckel
    $hs = 0.3
    foreach ($hp in @(@(1,0), @(3,0), @(0,1), @(1,1), @(2,1), @(3,1), @(4,1), @(1,2), @(2,2), @(3,2), @(2,3))) {
        [void](New-Px $lid $u (3.25 + $hp[0] * $hs) (0.9 + $hp[1] * $hs) $hs $hs $C.Cheek)
    }
    [void]$lap.Children.Add($lid)
    [void](New-Px $lap $u 3 8.45 10 0.55 $C.LaptopBase)                   # Tastatur-Teil
    [void]$Stage.Children.Add($lap)
    $Anim.Laptop = $lap
    # ---- Pixel-Essen (wird beim Fuettern gezeichnet)
    $fc = New-Object Windows.Controls.Canvas
    $fc.IsHitTestVisible = $false; $fc.Visibility = 'Collapsed'
    $fc.RenderTransformOrigin = New-Object Windows.Point(0.5, 0.5)
    $Anim.FoodRot = New-Object Windows.Media.RotateTransform(0)
    $fc.RenderTransform = $Anim.FoodRot
    [Windows.Media.RenderOptions]::SetEdgeMode($fc, [Windows.Media.EdgeMode]::Aliased)
    [void]$Stage.Children.Add($fc)
    $Anim.FoodCv = $fc
    # ---- Teddy zum Knuddeln
    $tc = New-Object Windows.Controls.Canvas
    $tc.IsHitTestVisible = $false; $tc.Visibility = 'Collapsed'
    $tfu = [Math]::Max(2, [Math]::Round($u * 0.6))
    Add-Teddy $tc $tfu 0 0
    $tc.Width = 6 * $tfu; $tc.Height = 8 * $tfu
    $tc.RenderTransformOrigin = New-Object Windows.Point(0.5, 0.5)
    $Anim.TeddyRot = New-Object Windows.Media.RotateTransform(0)
    $Anim.TeddyScale = New-Object Windows.Media.ScaleTransform(1, 1)
    $tg = New-Object Windows.Media.TransformGroup
    $tg.Children.Add($Anim.TeddyScale); $tg.Children.Add($Anim.TeddyRot)
    $tc.RenderTransform = $tg
    [Windows.Media.RenderOptions]::SetEdgeMode($tc, [Windows.Media.EdgeMode]::Aliased)
    [void]$Stage.Children.Add($tc)
    $Anim.TeddyCv = $tc
    # ---- Sommer: Planschbecken vorne (Wasser + aufblasbarer Rand + Quietscheente)
    $pf = New-Object Windows.Controls.Canvas
    $pf.IsHitTestVisible = $false; $pf.Visibility = 'Collapsed'
    $pf.Width = 16 * $u; $pf.Height = 9 * $u
    $pf.RenderTransformOrigin = New-Object Windows.Point(0.5, 1)
    $Anim.PoolFrontSc = New-Object Windows.Media.ScaleTransform(1, 1)
    $pf.RenderTransform = $Anim.PoolFrontSc
    $dfu = [Math]::Max(2, [Math]::Round($u * 0.55))
    $dk = New-Object Windows.Controls.Canvas
    $dk.Width = 5 * $dfu; $dk.Height = 4 * $dfu
    $dk.RenderTransformOrigin = New-Object Windows.Point(0.5, 0.5)
    $Anim.DuckFlip = New-Object Windows.Media.ScaleTransform(1, 1)
    $dk.RenderTransform = $Anim.DuckFlip
    Add-PixelArt $dk $dfu 0 0 $DuckArt.Rows $DuckArt.Pal
    [void](New-Px $pf $u 1 6.55 14 0.75 (Get-CachedBrush '#9955C0EC'))     # Wasser vor dem Bauch (durchsichtig)
    [void]$pf.Children.Add($dk)
    $Anim.Duck = $dk
    [void](New-Px $pf $u 0 7 16 2 $rimB)
    [void](New-Px $pf $u 0.3 7.15 15.4 0.4 $rimL)
    foreach ($sx in 1.5, 5.5, 9.5, 13.5) { [void](New-Px $pf $u $sx 7 1.3 2 $rimW) }
    [void](New-Px $pf $u 0 8.6 16 0.4 (Get-CachedBrush '#FF2F86BE'))
    [void]$Stage.Children.Add($pf)
    $Anim.PoolFront = $pf
    # ---- Winter: Schneeboden + Schneemann + Schneeball
    $snw = New-Object Windows.Controls.Canvas
    $snw.IsHitTestVisible = $false; $snw.Visibility = 'Collapsed'
    [Windows.Media.RenderOptions]::SetEdgeMode($snw, [Windows.Media.EdgeMode]::Aliased)
    $gr = New-Object Windows.Controls.Canvas
    $snowB = Get-CachedBrush '#FFF7FBFF'; $snowS = Get-CachedBrush '#FFC9DBF0'
    [void](New-Px $gr $u -5 8.45 26 0.55 $snowB)
    [void](New-Px $gr $u -5 8.45 26 0.12 $snowS)
    foreach ($bm in @(@(-3, 3), @(4.5, 2), @(10.5, 4), @(16.5, 2.5))) {
        [void](New-Px $gr $u $bm[0] 8.2 $bm[1] 0.3 $snowB)
        [void](New-Px $gr $u $bm[0] 8.2 $bm[1] 0.1 $snowS)
    }
    [void]$snw.Children.Add($gr)
    $Anim.SnowGround = $gr
    $sfu = [Math]::Max(2, [Math]::Round($u * 0.6))
    $smx = 12.8 * $u
    $smBaseY = 9 * $u - 6 * $sfu
    $smHeadY = $smBaseY - 3.5 * $sfu
    $Anim.SmBaseSc = New-ArtPart $snw $sfu $smx $smBaseY $SnowmanArt.Base $SnowmanArt.Pal
    $Anim.SmHeadSc = New-ArtPart $snw $sfu $smx $smHeadY $SnowmanArt.Head $SnowmanArt.Pal
    $Anim.SmDecoSc = New-ArtPart $snw $sfu ($smx - $sfu) ($smHeadY - 2 * $sfu) $SnowmanArt.Deco $SnowmanArt.Pal
    $ball = New-Px $snw 1 0 0 (1.1 * $u) (1.1 * $u) $snowB
    $ball.Stroke = $snowS; $ball.StrokeThickness = [Math]::Max(1, 0.15 * $u); $ball.Visibility = 'Collapsed'
    $Anim.SnowBall = $ball
    [void]$Stage.Children.Add($snw)
    $Anim.SnowCv = $snw
    # ---- Herbst/Fruehling/Regen: Laubhaufen, Blumen oder Pfuetze zum Reinhuepfen
    $prc = New-Object Windows.Controls.Canvas
    $prc.IsHitTestVisible = $false; $prc.Visibility = 'Collapsed'
    [Windows.Media.RenderOptions]::SetEdgeMode($prc, [Windows.Media.EdgeMode]::Aliased)
    [void]$Stage.Children.Add($prc)
    $Anim.PropCv = $prc
    # ---- Zzz (drei Stueck, die nacheinander aufsteigen)
    $Anim.Zs = @()
    foreach ($i in 0..2) {
        $z = New-Object Windows.Controls.TextBlock
        $z.Text = 'z'; $z.FontFamily = 'Consolas'; $z.FontWeight = 'Bold'
        $z.Foreground = $C.Zzz; $z.IsHitTestVisible = $false; $z.Visibility = 'Collapsed'
        [void]$Stage.Children.Add($z)
        $Anim.Zs += $z
    }
    $Food.FontSize = [Math]::Max(14, 3.5 * $u)
    [Windows.Controls.Canvas]::SetLeft($Food, 8 * $u - $Food.FontSize * 0.6)
    $win.Height = 2 * $BubbleRoom + 9 * $u
    $Anim.LegFrame = -1; Set-Legs 0
    $Anim.Eyes = ''; Update-Face
    Update-Bed
    if ($Anim.Mode -ne 'fall') { $win.Top = $feet - $BubbleRoom - 9 * $u; Limit-PetPosition }
}

# ================================================================ Tageszeit
function Get-Phase {
    if ($Anim.PhaseOverride) { return $Anim.PhaseOverride }
    $h = (Get-Date).Hour
    if ($h -ge 6 -and $h -lt 10) { return 'morning' }
    if ($h -ge 10 -and $h -lt 19) { return 'day' }
    if ($h -ge 19 -and $h -lt 23) { return 'evening' }
    return 'night'
}

function Get-Season {
    if ($State.Season) { return $State.Season }
    $m = (Get-Date).Month
    if ($m -eq 12 -or $m -le 2) { return 'winter' }
    if ($m -le 5) { return 'spring' }
    if ($m -le 8) { return 'summer' }
    return 'autumn'
}

function Set-WeatherFx([bool]$on) {
    $State.WeatherFx = $on
    if (-not $on) {
        # schon fallende Flocken/Blaetter/Tropfen sofort wegraeumen
        for ($i = $Anim.Bits.Count - 1; $i -ge 0; $i--) {
            $b = $Anim.Bits[$i]
            if ($b.G -eq 0 -and $b.Vy -gt 0) { $Stage.Children.Remove($b.El); $Anim.Bits.RemoveAt($i) }
        }
    }
    if ($Mg.Win) { $Mg.MWeatherFx.IsChecked = $on }
    Save-PetState
}

function Set-Season([string]$s) {
    $State.Season = $s
    Save-PetState
    Update-Face
    if ($Anim.Mode -eq 'sleep') { return }
    switch (Get-Season) {
        'winter' { Show-Bubble 'Juhu, Schnee! ❄️ Wollen wir einen Schneemann bauen?' 4 }
        'spring' { Show-Bubble 'Frühling! 🌸 Alles blüht!' 3.5 }
        'summer' { Show-Bubble 'Sommer! 😎 Mütze weg, Kappe auf – wo ist mein Planschbecken?' 4.5 }
        'autumn' { Show-Bubble 'Herbst! 🍂 Ich liebe raschelnde Blätter.' 3.5 }
        'rain'   { Show-Bubble 'Oh, es regnet! ☂️ Gut, dass ich meinen Schirm hab.' 4 }
    }
}

function Update-Phase([switch]$Silent) {
    $p = Get-Phase
    $old = $Anim.Phase
    $Anim.Phase = $p
    $Anim.Blanket = ($p -eq 'evening' -or $p -eq 'night')
    Update-Face
    if ($Silent -or -not $old -or $old -eq $p) { return }
    if ($Anim.Hidden -or $Anim.Mode -eq 'eat' -or $Anim.Ask) { return }
    switch ($p) {
        'morning' { if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet }; Show-Bubble 'Guten Morgen… *gähn* ☀️ Noch fünf Minuten…' 6 }
        'day'     { if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet }; Show-Bubble 'So, jetzt bin ich richtig wach! 😄' 4 }
        'evening' { if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet }; Show-Bubble 'Es wird Abend… ich hol meine Kuscheldecke! ✨' 6 }
        'night'   { if ($Anim.Mode -ne 'sleep') { Show-Bubble 'Zeit fürs Bett… Gute Nacht! 🌙' 4; $Anim.SleepAt = $Anim.T + 4 } }
    }
}

function Get-PhaseLine {
    switch ($Anim.Phase) {
        'morning' { if ($Anim.Tired) { return $MorningLines[$rand.Next($MorningLines.Count)] } }
        'evening' { return $EveningLines[$rand.Next($EveningLines.Count)] }
        'night'   { return $NightLines[$rand.Next($NightLines.Count)] }
    }
    return $null
}

# ================================================================ Sprechblase & Interaktion
function Add-Particle([string]$text, [string]$color = '#FFE25A7A') {
    $u = $State.PixelSize
    $tb = New-Object Windows.Controls.TextBlock
    $tb.Text = $text
    $tb.FontSize = [Math]::Max(10, 2.6 * $u) + $rand.Next(4)
    $tb.FontFamily = 'Segoe UI Symbol'
    $tb.IsHitTestVisible = $false
    $tb.Foreground = New-Brush $color
    $x = (3 + $rand.Next(9)) * $u
    [Windows.Controls.Canvas]::SetLeft($tb, $x); [Windows.Controls.Canvas]::SetTop($tb, $u)
    [void]$Stage.Children.Add($tb)
    [void]$Anim.Particles.Add(@{ El = $tb; Y = [double]$u; X = [double]$x; Vx = ($rand.NextDouble() - 0.5) * 20; Life = 1.3 })
}

function Show-Bubble([string]$text, [double]$secs = 6) {
    if ($Anim.Mode -eq 'edge' -and $Anim.EdgePhase -match '^(toTop|ceil|ceilPause|ceilBack|fromTop|swingIn|swing|swingOut)$') { return }
    if ($Anim.Hidden) { return }
    $BubbleText.Text = Tr $text
    $AnswerPanel.Visibility = 'Collapsed'
    Open-Bubble
    $Anim.BubbleUntil = $Anim.T + $secs
}

function Hide-Bubble {
    $Bubble.Visibility = 'Collapsed'
    $AnswerPanel.Visibility = 'Collapsed'
    $Anim.BubbleUntil = 0
    $Anim.Ask = $null
}

# Blase erscheint mit kleinem "Plopp" (nur wenn sie vorher zu war)
function Open-Bubble {
    if ($Bubble.Visibility -ne 'Visible') {
        $Anim.BubbleT0 = $Anim.T
        $BubbleScale.ScaleX = 0.6; $BubbleScale.ScaleY = 0.6
        $Bubble.Opacity = 0
    }
    $Bubble.Visibility = 'Visible'
}

function Update-BubblePos {
    $s = Get-PetScreen
    $bw = $Bubble.ActualWidth; if ($bw -le 0) { $bw = 200 }
    $bh = $Bubble.ActualHeight; if ($bh -le 0) { $bh = 60 }
    $l = ($win.Width - $bw) / 2
    $l = [Math]::Max($s.BL - $win.Left + 6, [Math]::Min($s.BR - $win.Left - $bw - 6, $l))
    $petTop = $win.Top + $BubbleRoom
    $u = $State.PixelSize
    # Zipfel zeigt auf die Mitte vom Pet (Kopf), auch wenn die Blase am Rand verschoben ist
    $tailX = [Math]::Max(16, [Math]::Min($bw - 36, $win.Width / 2 - $l - 10))
    if ($petTop - $s.BT -lt $bh + 14) {
        # oben kein Platz -> Blase unter das Pet, Zipfel nach oben
        $Bubble.VerticalAlignment = 'Top'
        $Bubble.Margin = New-Object Windows.Thickness($l, ($BubbleRoom + $Stage.Height + 2), 0, 0)
        $TailUp.Visibility = 'Visible'; $TailDown.Visibility = 'Collapsed'
        $TailUp.Margin = New-Object Windows.Thickness($tailX, 0, 0, -3)
        $Bubble.RenderTransformOrigin = New-Object Windows.Point((($tailX + 10) / $bw), 0)
    } else {
        $Bubble.VerticalAlignment = 'Bottom'
        # Unterkante der Blase knapp ueber dem Kopf (bzw. ueber der Muetze)
        $headroom = 0; if ($State.XmasHat -or $Anim.Cap) { $headroom = 3 * $u }; if ($Anim.Umbrella) { $headroom = 7.5 * $u }
        $Bubble.Margin = New-Object Windows.Thickness($l, 0, 0, ($BubbleRoom + $Stage.Height + $headroom + 2))
        $TailDown.Visibility = 'Visible'; $TailUp.Visibility = 'Collapsed'
        $TailDown.Margin = New-Object Windows.Thickness($tailX, -3, 0, 0)
        $Bubble.RenderTransformOrigin = New-Object Windows.Point((($tailX + 10) / $bw), 1)
    }
    # Plopp-Animation (leicht ueberschwingend)
    $k = [Math]::Min(1, ($Anim.T - $Anim.BubbleT0) / 0.22)
    $back = 1 + 2.2 * [Math]::Pow($k - 1, 3) + 1.2 * [Math]::Pow($k - 1, 2)
    $sc = 0.6 + 0.4 * $back
    $BubbleScale.ScaleX = $sc; $BubbleScale.ScaleY = $sc
    $Bubble.Opacity = [Math]::Min(1, $k * 2)
}

function Register-Interaction { $Anim.LastInteract = Get-Date }

function Request-Answer([string]$prompt, [string]$kind, $q = $null) {
    if ($Anim.Hidden) { Show-Pet }
    $Anim.Ask = @{ Kind = $kind; Q = $q }
    $BubbleText.Text = Tr $prompt
    $AnswerBox.Text = ''
    $AnswerPanel.Visibility = 'Visible'
    Open-Bubble
    if ($kind -eq 'name') {
        $Anim.BubbleUntil = 0
        $win.Activate() | Out-Null
        $AnswerBox.Focus() | Out-Null
    } elseif ($kind -eq 'claude') {
        $Anim.BubbleUntil = $Anim.T + 90
        $win.Activate() | Out-Null
        $AnswerBox.Focus() | Out-Null
    } else {
        $Anim.BubbleUntil = $Anim.T + 120
    }
}

function Get-Mood([string]$a) {
    $l = $a.ToLower()
    if ($l -match 'bad|tired|sad|stressed|awful|terrible|sick|exhausted|not great|not good|not so|schlecht|mies|müde|traurig|stress|gestresst|nicht so|naja|meh|scheiße|kacke|kaputt|krank|schlimm|furchtbar|wenig') { return 'neg' }
    if ($l -match 'good|fine|well|amazing|awesome|gut|super|toll|klasse|prima|top|genial|great|happy|fein|perfekt|wunderbar|bestens|geil|nice|okay|ok') { return 'pos' }
    return 'mid'
}

function Get-YesNo([string]$a) {
    $l = $a.ToLower().Trim()
    if ($l -match '^(nah|nein|nö|noe|ne|nee|no|nope|noch nicht|nicht|kaum|leider)') { return 'no' }
    if ($l -match '^(yeah|yup|of course|definitely|ja|jo|jep|jap|yes|yep|klar|sicher|natürlich|logo|jup|ok|mhm|schon)') { return 'yes' }
    return '?'
}

function Set-PetName([string]$n) {
    $n = $n.Trim()
    if (-not $n) { return }
    if ($n.Length -gt 24) { $n = $n.Substring(0, 24) }
    $State.Name = $n
    $State.Happy = [Math]::Min(100, $State.Happy + 10)
    Show-Bubble "Juhu! Ab jetzt heiße ich $n! 💛" 5
    1..4 | ForEach-Object { Add-Particle '♥' }
    Save-PetState
}

function Submit-Answer {
    $ans = $AnswerBox.Text.Trim()
    if (-not $ans -or -not $Anim.Ask) { return }
    Register-Interaction
    $ask = $Anim.Ask
    $Anim.Ask = $null
    if ($ask.Kind -eq 'name') { Set-PetName $ans; return }
    if ($ask.Kind -eq 'claude') { Start-ClaudeAsk $ans; return }
    $q = $ask.Q
    $State.Answers[$q.Key] = $ans
    $State.Answered++
    $State.Happy = [Math]::Min(100, $State.Happy + 5)
    switch ($q.Type) {
        'yn' {
            $r = Get-YesNo $ans
            if ($r -eq 'yes') { $reply = $q.Yes } elseif ($r -eq 'no') { $reply = $q.No } else { $reply = 'Hmm, okay! Ich nehm das mal als »so halb«. 😄' }
        }
        'mood' {
            $m = Get-Mood $ans
            if ($m -eq 'pos') { $reply = 'Yay, das freut mich! 😊'; 1..3 | ForEach-Object { Add-Particle '♥' } }
            elseif ($m -eq 'neg') { $reply = 'Oh nein… 🫂 Ich bin hier, falls du was brauchst. Mach dir einen Tee?' }
            else { $reply = 'Verstehe. Danke, dass du''s mir erzählst. 💛' }
        }
        default { $reply = $q.Reply.Replace('{a}', $ans) }
    }
    Show-Bubble $reply 7
    Save-PetState
    if ($Mg.Win) { Update-MemoryList }
}

function Get-NextQuestionTime {
    switch ($State.Freq) {
        0 { return (Get-Date).AddMinutes(5 + $rand.Next(6)) }
        2 { return (Get-Date).AddMinutes(30 + $rand.Next(31)) }
        3 { return [datetime]::MaxValue }
        default { return (Get-Date).AddMinutes(12 + $rand.Next(14)) }
    }
}

function Invoke-Question {
    if ($Anim.Ask) { return }
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet }
    $cands = @($Questions | Where-Object { $_.Key -ne $Anim.LastQ -and ($_.Type -ne 'open' -or -not $State.Answers.ContainsKey($_.Key)) })
    if ($cands.Count -eq 0) { $cands = @($Questions | Where-Object { $_.Key -ne $Anim.LastQ }) }
    $q = $cands[$rand.Next($cands.Count)]
    $Anim.LastQ = $q.Key
    Request-Answer $q.Q 'q' $q
}

function Invoke-Chatter {
    if ($Anim.Ask) { return }
    $pl = Get-PhaseLine
    if ($pl -and $rand.NextDouble() -lt 0.5) { Show-Bubble $pl 6; return }
    $lines = New-Object System.Collections.ArrayList
    $lines.AddRange($IdleLines)
    if ($State.Answers['ziel'])    { [void]$lines.Add("Wie läuft's mit »$($State.Answers['ziel'])«? 📝") }
    if ($State.Answers['projekt']) { [void]$lines.Add("Wie kommst du mit »$($State.Answers['projekt'])« voran?") }
    if ($State.Answers['essen'])   { [void]$lines.Add("Ich hab grad voll Lust auf $($State.Answers['essen'])… 🤤") }
    if ($State.Answers['ort'])     { [void]$lines.Add("Ich stell mir grad vor, wir wären in $($State.Answers['ort']). 🌴") }
    Show-Bubble $lines[$rand.Next($lines.Count)] 6
}

function Invoke-Pet {
    Register-Interaction
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep; return }
    $State.Pets++
    $State.Happy = [Math]::Min(100, $State.Happy + 4)
    $Anim.BlushUntil = $Anim.T + 3.5
    $Anim.HappyUntil = $Anim.T + 0.8
    1..3 | ForEach-Object { Add-Particle '♥' }
    if (-not $Anim.Ask) {
        $line = $PetLines[$rand.Next($PetLines.Count)]
        if ($Anim.Phase -eq 'night' -and $rand.NextDouble() -lt 0.5) { $line = $NightLines[$rand.Next($NightLines.Count)] }
        elseif ($Anim.Tired -and $rand.NextDouble() -lt 0.4) { $line = $MorningLines[$rand.Next($MorningLines.Count)] }
        Show-Bubble $line 3
    }
}

# Streicheln, indem man mit der Maus mehrmals hin und her ueber ihn faehrt
$StrokeLines = @('Mmmh, das tut gut… 😌', '*schmilzt dahin*', 'Mehr! Mehr!', 'Ooh, genau da! 💛', '*schnurr*')
function Invoke-Stroke {
    Register-Interaction
    $State.Pets++
    $State.Happy = [Math]::Min(100, $State.Happy + 3)
    $Anim.BlushUntil = $Anim.T + 4
    1..2 | ForEach-Object { Add-Particle '♥' }
    if ($Anim.Mode -eq 'sleep' -or $Anim.Mode -eq 'wake') {
        # Im Schlaf streicheln weckt ihn nicht - er laechelt nur im Traum
        if (-not $Anim.Ask -and $rand.NextDouble() -lt 0.3) { Show-Bubble '*schnarch*… hehe… 💤' 2.5 }
        return
    }
    if ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk') {
        if ($Anim.Mode -eq 'walk') { Set-Legs 0; Set-Look 0; $Anim.Mode = 'idle' }
        $Anim.ModeUntil = $Anim.T + 3
    }
    $Anim.HappyUntil = $Anim.T + 1.0
    if (-not $Anim.Ask -and $Bubble.Visibility -ne 'Visible') { Show-Bubble $StrokeLines[$rand.Next($StrokeLines.Count)] 2.5 }
}

function Start-PetSleep {
    if ($Anim.Mode -eq 'eat') { return }
    if ($Anim.Ask) { Hide-Bubble }
    Set-Legs 0; Set-Look 0
    $PetScale.ScaleX = 1; $PetScale.ScaleY = 1; $PetMove.Y = 0
    if ($Anim.Mode -eq 'sleep') { return }
    # Animation: Bett taucht auf, er huepft rein und zieht die Decke hoch
    $Anim.Mode = 'sleep'
    $Anim.SleepAt = 0
    $Anim.BedPhase = 'in'
    $Anim.BedT0 = $Anim.T
    $Anim.Cap = $false; $Anim.EyesShut = $false
    $Anim.BedBack.Visibility = 'Visible'; $Anim.BedFront.Visibility = 'Visible'
    $Anim.BedBack.Opacity = 0; $Anim.BedFront.Opacity = 0
    $Anim.BedScale.ScaleY = 0.3
    Update-Face
}

function Stop-PetSleep([switch]$Quiet, [switch]$Instant) {
    $wasInBed = ($Anim.Mode -eq 'sleep' -or $Anim.Mode -eq 'wake')
    $Anim.ModeUntil = $Anim.T + 3
    foreach ($z in $Anim.Zs) { $z.Visibility = 'Collapsed' }
    if ($Instant -or -not $wasInBed) {
        $Anim.Mode = 'idle'
        Update-Bed
    } else {
        # Animation: Decke runter, rausspringen, Bett verschwindet
        $Anim.Mode = 'wake'
        $Anim.BedT0 = $Anim.T
        $Anim.Cap = $false; $Anim.EyesShut = $false
        $Anim.HappyUntil = 0
        Update-Face
    }
    Register-Interaction
    if (-not $Quiet) {
        if ($Anim.Phase -eq 'night') { Show-Bubble '*gähn*… ist schon Morgen? 🌙' 3 }
        else { Show-Bubble '*gähn*… oh, hi! 👋' 3 }
    }
}

function Start-Feeding($item) {
    # Achtung: Parameter heisst $item, weil $food (= $Food, das Bild-Element) sonst ueberdeckt wuerde
    Register-Interaction
    if ($Anim.Hidden) { Show-Pet }
    if ($Anim.Mode -eq 'eat') { return }
    if ($Anim.Mode -eq 'sleep' -or $Anim.Mode -eq 'wake') { Stop-PetSleep -Quiet -Instant }
    if ($State.Hunger -gt 95 -and -not $item.Coffee) { Show-Bubble 'Ich bin pappsatt… vielleicht später! 😮‍💨' 4; return }
    if ($Anim.Ask) { Hide-Bubble }
    Set-Legs 0
    $PetMove.Y = 0
    $Anim.Mode = 'eat'
    $Anim.EatFood = $item
    $Anim.EatPhase = 'drop'
    $Anim.EatT0 = $Anim.T
    $Anim.NodUntil = 0; $PetMove.X = 0
    $Anim.Laptop.Visibility = 'Collapsed'
    $Food.Visibility = 'Collapsed'
    Build-FoodArt $item
    Set-FoodPos (-3 * $State.PixelSize)
}

function Select-NextMode {
    $t = $Anim.T
    $walkChance = 0.35; if ($Anim.Tired -or $Anim.Phase -eq 'night') { $walkChance = 0.12 }
    # Frei platziert (nicht am Boden)? Dann bleibt er brav sitzen.
    if (-not (Test-OnFloor)) { $walkChance = 0 }
    if ($rand.NextDouble() -lt $walkChance) {
        $Anim.Mode = 'walk'
        # Er spaziert nur ein Stueckchen um seinen Lieblingsplatz herum
        if ($null -eq $Anim.HomeX) { $Anim.HomeX = $win.Left }
        if ($win.Left -lt $Anim.HomeX) { $Anim.Dir = 1 } else { $Anim.Dir = -1 }
        if ($rand.NextDouble() -lt 0.3) { $Anim.Dir = -$Anim.Dir }
        $Anim.ModeUntil = $t + 1.5 + $rand.NextDouble() * 3.5
    } else {
        $Anim.Mode = 'idle'
        $Anim.ModeUntil = $t + 4 + $rand.NextDouble() * 8
    }
}

function Show-Pet { $Anim.Hidden = $false; $win.Show() }
function Hide-Pet { Hide-Bubble; $Anim.Hidden = $true; $win.Hide() }
function Switch-PetVisibility { if ($Anim.Hidden) { Show-Pet } else { Hide-Pet } }
function Move-PetHome {
    if ($Anim.Hidden) { Show-Pet }
    $win.Left = $wa.Right - $win.Width + (Get-Pad) - 20
    $win.Top = $wa.Bottom - $BubbleRoom - 9 * $State.PixelSize
    $Anim.HomeX = $win.Left
    Save-PetState
    if ($Anim.Mode -ne 'sleep' -and $Anim.Mode -ne 'eat') { $Anim.Mode = 'idle'; $Anim.ModeUntil = $Anim.T + 3 }
    Show-Bubble 'Da bin ich! 👋' 2
}

# ================================================================ Essen, Kruemel, Dampf
function Build-FoodArt($item) {
    $art = $FoodArt[$item.Name]
    if (-not $art) { $art = $FoodArt['Keks'] }
    $cv = $Anim.FoodCv; $cv.Children.Clear()
    $fu = [Math]::Max(2, [Math]::Round($State.PixelSize * 0.6))
    $rows = $art.Rows
    $w = ($rows | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
    $px = New-Object System.Collections.ArrayList
    for ($y = 0; $y -lt $rows.Count; $y++) {
        $line = $rows[$y]
        for ($x = 0; $x -lt $line.Length; $x++) {
            $ch = [string]$line[$x]
            if ($ch -eq '.') { continue }
            $col = $art.Pal[$ch]
            if (-not $col) { continue }
            $r = New-Object Windows.Shapes.Rectangle
            $r.Width = $fu; $r.Height = $fu; $r.Fill = New-Brush $col
            [Windows.Controls.Canvas]::SetLeft($r, $x * $fu); [Windows.Controls.Canvas]::SetTop($r, $y * $fu)
            [void]$cv.Children.Add($r)
            # Biss-Reihenfolge: von oben nach unten, mit gezackter Bisskante
            $key = $y + ((($x * 7 + 3) % 5) / 5.0) * 0.9
            [void]$px.Add(@{ El = $r; X = $x; Y = $y; Key = $key; Col = $col })
        }
    }
    $cv.Width = $w * $fu; $cv.Height = $rows.Count * $fu
    $Anim.FoodPx = $px; $Anim.FoodFu = $fu; $Anim.FoodW = $w * $fu
    $Anim.FoodTopRow = 0; $Anim.FoodBites = $art.Bites; $Anim.BiteN = 0
    $Anim.FoodRows = $rows.Count
    $Anim.FoodRot.Angle = 0
    $cv.Visibility = 'Visible'
}

function Set-FoodPos([double]$top) {
    $u = $State.PixelSize
    [Windows.Controls.Canvas]::SetLeft($Anim.FoodCv, 8 * $u - $Anim.FoodW / 2)
    [Windows.Controls.Canvas]::SetTop($Anim.FoodCv, $top)
    $Anim.FoodY = $top
}

# Oberkante so, dass der (Rest vom) Essen genau an seinem Mund ist bzw. darunter ruht
function Get-FoodBiteY { $u = $State.PixelSize; return 4.9 * $u - $Anim.FoodTopRow * $Anim.FoodFu }
function Get-FoodRestY { return (Get-FoodBiteY) + 0.55 * $State.PixelSize }

function Invoke-Bite {
    $Anim.BiteN++
    $limit = $Anim.FoodRows * $Anim.BiteN / [double]$Anim.FoodBites
    if ($Anim.BiteN -ge $Anim.FoodBites) { $limit = 999 }
    $gone = @()
    $top = 999
    foreach ($p in $Anim.FoodPx) {
        if ($p.El.Visibility -ne 'Visible') { continue }
        if ($p.Key -lt $limit) { $p.El.Visibility = 'Hidden'; $gone += $p } elseif ($p.Y -lt $top) { $top = $p.Y }
    }
    if ($top -lt 999) { $Anim.FoodTopRow = $top }
    # Kruemel fliegen weg
    $fu = $Anim.FoodFu
    $left = [Windows.Controls.Canvas]::GetLeft($Anim.FoodCv)
    $n = [Math]::Min(5, $gone.Count)
    for ($i = 0; $i -lt $n; $i++) {
        $p = $gone[$rand.Next($gone.Count)]
        Add-Bit ($left + $p.X * $fu) ($Anim.FoodY + $p.Y * $fu) $p.Col ([Math]::Max(2, $fu * 0.7)) `
            (($rand.NextDouble() - 0.5) * 120) (-40 - $rand.NextDouble() * 60) 520 0.8 $false
    }
}

function Add-Bit([double]$x, [double]$y, [string]$col, [double]$size, [double]$vx, [double]$vy, [double]$g, [double]$life, [bool]$fade) {
    $r = New-Object Windows.Shapes.Rectangle
    $r.Width = $size; $r.Height = $size; $r.Fill = New-Brush $col; $r.IsHitTestVisible = $false
    [Windows.Controls.Canvas]::SetLeft($r, $x); [Windows.Controls.Canvas]::SetTop($r, $y)
    [void]$Stage.Children.Add($r)
    [void]$Anim.Bits.Add(@{ El = $r; X = $x; Y = $y; Vx = $vx; Vy = $vy; G = $g; Life = $life; Max = $life; Fade = $fade })
}

function Update-Bits([double]$dt) {
    $floorY = 9 * $State.PixelSize
    for ($i = $Anim.Bits.Count - 1; $i -ge 0; $i--) {
        $b = $Anim.Bits[$i]
        $b.Life -= $dt
        $b.Vy += $b.G * $dt; $b.X += $b.Vx * $dt; $b.Y += $b.Vy * $dt
        if ($b.G -gt 0 -and $b.Y -gt $floorY - $b.El.Height) { $b.Y = $floorY - $b.El.Height; $b.Vx *= 0.5; $b.Vy = 0 }  # Kruemel landen am Boden
        [Windows.Controls.Canvas]::SetLeft($b.El, $b.X); [Windows.Controls.Canvas]::SetTop($b.El, $b.Y)
        if ($b.Fade) { $b.El.Opacity = [Math]::Max(0, $b.Life / $b.Max) }
        elseif ($b.Life -lt 0.3) { $b.El.Opacity = [Math]::Max(0, $b.Life / 0.3) }
        if ($b.Life -le 0) { $Stage.Children.Remove($b.El); $Anim.Bits.RemoveAt($i) }
    }
}

function Complete-Eating {
    $t = $Anim.T
    $f = $Anim.EatFood
    $Anim.FoodCv.Visibility = 'Collapsed'
    $PetScale.ScaleX = 1; $PetScale.ScaleY = 1; $PetMove.X = 0
    $State.Hunger = [Math]::Min(100, $State.Hunger + $f.Val)
    $State.Happy = [Math]::Min(100, $State.Happy + 6)
    $State.Fed++
    if ($f.Coffee) { $Anim.CaffeineUntil = (Get-Date).AddMinutes(45); $Anim.Tired = $false; $Anim.DrowsyUntil = 0; $Anim.NodUntil = 0 }
    $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
    $Anim.HappyUntil = $t + 0.8; $Anim.ArmsUpUntil = $t + 1.0
    $msg = Tr $f.Say
    $fav = $State.Answers['essen']
    if ($fav -and $fav.ToLower().Contains($f.Name.ToLower())) { $msg += (Tr ' Und das ist ja sogar dein Lieblingsessen!') }
    if ($State.Hunger -ge 95) { $msg += (Tr ' Jetzt bin ich voll. 😌') }
    Show-Bubble $msg 4
    1..4 | ForEach-Object { Add-Particle '♥' }
    Save-PetState
}

# Ess-/Trink-Animation, pro Frame
function Update-Eating([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $k = $t - $Anim.EatT0
    $coffee = [bool]$Anim.EatFood.Coffee
    switch ($Anim.EatPhase) {
        'swingIn' {
            # Schaukel rollt sich ab, er dreht sich richtig rum und setzt sich drauf
            $L = $Anim.SwingLen
            $q1 = Get-Smooth ([Math]::Min(1, $k / 0.45))
            $Anim.SwingScale.ScaleY = $q1
            $q = Get-Smooth ([Math]::Max(0, [Math]::Min(1, ($k - 0.25) / 0.6)))
            $PetRot.Angle = $Anim.EdgeRot0 * (1 - $q)
            $PetMove.X = 0; $PetMove.Y = $L * $q
            $Anim.ArmsUpUntil = $t + 0.1
            if ($k -ge 0.9) {
                $PetRot.Angle = 0; $PetMove.Y = $L
                $Anim.EdgePhase = 'swing'; $Anim.EdgeT0 = $t
                $Anim.SwingDur = 7 + $rand.NextDouble() * 4
                $Anim.NextWiii = $t + 1.5
            }
        }
        'swing' {
            # Schwung holen, schaukeln, ausschwingen lassen
            $L = $Anim.SwingLen
            $dur = $Anim.SwingDur
            $amp = 32 * [Math]::Min(1, $k / 2.5)
            if ($k -gt $dur - 2.5) { $amp = 32 * [Math]::Max(0, ($dur - $k) / 2.5) }
            $th = $amp * [Math]::Sin($k * 2 * [Math]::PI / 1.9)
            $Anim.SwingRot.Angle = $th
            $r = $th * [Math]::PI / 180
            $PetRot.Angle = $th
            $PetMove.X = -$L * [Math]::Sin($r); $PetMove.Y = $L * [Math]::Cos($r)
            # Beine baumeln mit dem Schwung, Arme halten sich an den Seilen fest
            if ([Math]::Cos($k * 2 * [Math]::PI / 1.9) -gt 0) { Set-Legs 1 } else { Set-Legs 2 }
            $Anim.ArmsUpUntil = $t + 0.1
            if ($amp -gt 20) { $Anim.HappyUntil = $t + 0.1; Set-Mouth 'small' } else { Set-Mouth 'none' }
            if ($t -ge $Anim.NextWiii -and $amp -gt 15) {
                $Anim.NextWiii = $t + 2 + $rand.NextDouble() * 2
                $w = @('Wiii!', 'Wuuuh!', '♪', 'Höher!', '♥')
                Add-Particle $w[$rand.Next($w.Count)] '#FFE25A7A'
                $pt = $Anim.Particles[$Anim.Particles.Count - 1]
                $pt.Y = 9 * $u + $L - 11 * $u; $pt.X = 8 * $u + $PetMove.X - 2 * $u
            }
            if ($k -ge $dur) { $Anim.EdgePhase = 'swingOut'; $Anim.EdgeT0 = $t; $Anim.SwingRot.Angle = 0; Set-Legs 0 }
        }
        'swingOut' {
            # wieder kopfueber an den Rand, Schaukel rollt sich auf
            $L = $Anim.SwingLen
            $q = Get-Smooth ([Math]::Min(1, $k / 0.6))
            $PetRot.Angle = $Anim.EdgeRot0 * $q
            $PetMove.X = 0; $PetMove.Y = $L * (1 - $q)
            $q2 = Get-Smooth ([Math]::Max(0, [Math]::Min(1, ($k - 0.35) / 0.45)))
            $Anim.SwingScale.ScaleY = 1 - $q2
            if ($k -ge 0.85) {
                $PetMove.Y = 0; $PetRot.Angle = $Anim.EdgeRot0
                $Anim.SwingCv.Visibility = 'Collapsed'
                $Anim.EdgePhase = 'ceilPause'; $Anim.EdgeT0 = $t
            }
        }
        'drop' {
            # faellt von oben in seine Haende, kleiner Huepfer beim Fangen
            $p = [Math]::Min(1, $k / 0.45)
            $from = -3 * $u; $to = Get-FoodRestY
            $e = 1 - [Math]::Pow(1 - $p, 3)
            Set-FoodPos ($from + ($to - $from) * $e)
            $Anim.FoodRot.Angle = (1 - $p) * 25
            Set-Mouth 'open'; $Anim.EatArms = 'up'
            if ($p -ge 1) {
                $Anim.EatPhase = 'look'; $Anim.EatT0 = $t
                $PetScale.ScaleY = 0.92; $PetScale.ScaleX = 1.05
            }
        }
        'look' {
            # strahlt das Essen an, Essen wackelt vor Vorfreude
            $Anim.EatArms = 'hold'
            $PetScale.ScaleY = [Math]::Min(1, $PetScale.ScaleY + $dt * 0.5); $PetScale.ScaleX = [Math]::Max(1, $PetScale.ScaleX - $dt * 0.3)
            $Anim.FoodRot.Angle = [Math]::Sin($k * 18) * 6
            Set-FoodPos (Get-FoodRestY)
            Set-Mouth 'small'
            if ($k -lt 0.5) { $Anim.HappyUntil = $t + 0.05 }
            if ($k -ge 0.7) {
                $PetScale.ScaleX = 1; $PetScale.ScaleY = 1; $Anim.FoodRot.Angle = 0
                $Anim.EatT0 = $t; $Anim.BiteDone = $false
                if ($coffee) { $Anim.EatPhase = 'sip'; $Anim.BiteN = 0 } else { $Anim.EatPhase = 'bite' }
            }
        }
        'bite' {
            # zum Mund heben -> abbeissen (Kruemel) -> runter und kauen
            $Anim.EatArms = 'hold'
            $cyc = 0.8
            $p = $k / $cyc
            $rest = Get-FoodRestY; $bite = Get-FoodBiteY
            if ($p -lt 0.3) {
                $e = Get-Smooth ($p / 0.3)
                Set-FoodPos ($rest + ($bite - $rest) * $e)
                Set-Mouth 'open'
            } else {
                if (-not $Anim.BiteDone) {
                    $Anim.BiteDone = $true
                    Invoke-Bite
                    $Anim.HappyUntil = $t + 0.25
                    $rest = Get-FoodRestY; $bite = Get-FoodBiteY
                    if ($Anim.BiteN -ge $Anim.FoodBites) { $Anim.FoodCv.Visibility = 'Collapsed' }
                }
                $e = Get-Smooth ([Math]::Min(1, ($p - 0.3) / 0.25))
                Set-FoodPos ($bite + ($rest - $bite) * $e)
                # kauen: Mund auf/zu, Koerper federt mit
                $chew = [Math]::Abs([Math]::Sin($t * 16))
                if ($chew -gt 0.5) { Set-Mouth 'small' } else { Set-Mouth 'none' }
                $PetScale.ScaleY = 1 - 0.035 * $chew; $PetScale.ScaleX = 1 + 0.02 * $chew
            }
            if ($p -ge 1) {
                $Anim.EatT0 = $t; $Anim.BiteDone = $false
                if ($Anim.BiteN -ge $Anim.FoodBites) { $Anim.EatPhase = 'finish' }
            }
        }
        'finish' {
            # letzte Kauer, dann zufrieden
            $Anim.EatArms = 'down'
            $chew = [Math]::Abs([Math]::Sin($t * 14))
            if ($k -lt 0.6) {
                if ($chew -gt 0.5) { Set-Mouth 'small' } else { Set-Mouth 'none' }
                $PetScale.ScaleY = 1 - 0.035 * $chew
            } else { Set-Mouth 'none'; $PetScale.ScaleY = 1; $Anim.HappyUntil = $t + 0.1 }
            if ($k -ge 0.9) { Complete-Eating }
        }
        'sip' {
            # Tasse heben, kippen, genuesslich schluerfen (Augen zu), wieder runter
            $Anim.EatArms = 'hold'
            $cyc = 1.3
            $p = $k / $cyc
            $rest = Get-FoodRestY; $lift = 4.4 * $u
            if ($p -lt 0.25) {
                $e = Get-Smooth ($p / 0.25)
                Set-FoodPos ($rest + ($lift - $rest) * $e); $Anim.FoodRot.Angle = -22 * $e
                Set-Mouth 'small'
            } elseif ($p -lt 0.8) {
                Set-FoodPos ($lift + [Math]::Sin($t * 9) * 0.5); $Anim.FoodRot.Angle = -22 - [Math]::Sin(($p - 0.25) / 0.55 * [Math]::PI) * 10
                $Anim.HappyUntil = $t + 0.1
                Set-Mouth 'none'
                if (-not $Anim.BiteDone) {
                    $Anim.BiteDone = $true; $Anim.BiteN++
                    $sl = @('*schlürf*', '*sluuurp*', 'mmmh…')
                    Add-Particle $sl[[Math]::Min(2, $Anim.BiteN - 1)] '#FF8A5A3C'
                }
            } else {
                $e = Get-Smooth (($p - 0.8) / 0.2)
                Set-FoodPos ($lift + ($rest - $lift) * $e); $Anim.FoodRot.Angle = -22 * (1 - $e)
                Set-Mouth 'small'
            }
            if ($p -ge 1) {
                $Anim.EatT0 = $t; $Anim.BiteDone = $false
                if ($Anim.BiteN -ge 3) {
                    $Anim.EatPhase = 'buzz'; $Anim.FoodCv.Visibility = 'Collapsed'
                    Add-Particle '⚡' '#FFF2B233'; Add-Particle '⚡' '#FFF2B233'
                }
            }
        }
        'buzz' {
            # Koffein-Kick: hellwach, zittert vor Energie
            $Anim.EatArms = 'up'
            $PetMove.X = ($rand.NextDouble() - 0.5) * 0.5 * $u
            Set-Mouth 'small'
            if ($k -ge 1.0) { $PetMove.X = 0; Complete-Eating }
        }
    }
    # Kaffee dampft
    if ($coffee -and $Anim.FoodCv.Visibility -eq 'Visible' -and $t -ge $Anim.NextSteam) {
        $Anim.NextSteam = $t + 0.22
        $fu = $Anim.FoodFu
        $x = [Windows.Controls.Canvas]::GetLeft($Anim.FoodCv) + (1 + $rand.Next(4)) * $fu
        Add-Bit $x ($Anim.FoodY - $fu) '#CCFFFFFF' $fu (($rand.NextDouble() - 0.5) * 14) (-22 - $rand.NextDouble() * 10) 0 1.1 $true
    }
}

# ================================================================ Ausflug am Bildschirmrand entlang
# Er laeuft unten bis zum Rand, klettert die Seite hoch, schaut sich um, klettert runter und geht heim.
$PetRot = New-Object Windows.Media.RotateTransform(0)
$PetCanvas.RenderTransform.Children.Insert(1, $PetRot)

function Get-Feet { $u = $State.PixelSize; return @{ X = $win.Left + $win.Width / 2; Y = $win.Top + $BubbleRoom + 9 * $u } }
function Set-Feet([double]$x, [double]$y) { $u = $State.PixelSize; $win.Left = $x - $win.Width / 2; $win.Top = $y - $BubbleRoom - 9 * $u }

function Start-EdgeWalk {
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { return }
    if (-not (Test-OnFloor)) { return }
    $s = Get-PetScreen
    $f = Get-Feet
    $Anim.EdgeScr = $s
    $Anim.EdgeHome = $f.X
    # meistens zur naeheren Seite
    $side = 1; if (($f.X - $s.WL) -lt ($s.WR - $f.X)) { $side = -1 }
    if ($rand.NextDouble() -lt 0.25) { $side = -$side }
    $Anim.EdgeSide = $side
    $Anim.Mode = 'edge'; $Anim.EdgePhase = 'toSide'; $Anim.EdgeT0 = $Anim.T; $Anim.EdgeFallChecked = $false
    Set-Look $side
    if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.5) {
        $l = @('Ich geh mal auf Entdeckungstour! 🧭', 'Mal schauen, was da drüben ist… 👀', 'Kleiner Spaziergang! 🚶')
        Show-Bubble $l[$rand.Next($l.Count)] 3
    }
}

function Update-Edge([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $s = $Anim.EdgeScr
    $side = $Anim.EdgeSide
    $f = Get-Feet
    $wallX = $s.WR; if ($side -lt 0) { $wallX = $s.WL }
    $nearX = $wallX - $side * 6 * $u          # Fuesse am Boden, Koerper gerade noch am Rand
    $wallY = $s.WB - 6 * $u                    # Fuesse an der Wand, Koerper ueber der Taskleiste
    $k = $t - $Anim.EdgeT0
    $walking = $false
    switch ($Anim.EdgePhase) {
        'toSide' {
            $walking = $true
            $x = $f.X + $side * 60 * $dt
            if (($side -gt 0 -and $x -ge $nearX) -or ($side -lt 0 -and $x -le $nearX)) { $x = $nearX; $Anim.EdgePhase = 'turnUp'; $Anim.EdgeT0 = $t }
            Set-Feet $x $s.WB
        }
        'turnUp' {
            # dreht sich an die Wand (Fuesse an den Rand)
            $q = Get-Smooth ([Math]::Min(1, $k / 0.5))
            $PetRot.Angle = -90 * $side * $q
            Set-Feet ($nearX + ($wallX - $nearX) * $q) ($s.WB + ($wallY - $s.WB) * $q)
            Set-Legs 0
            if ($k -ge 0.5) {
                $Anim.EdgePhase = 'climb'; $Anim.EdgeT0 = $t
                $maxUp = ($wallY - ($s.WT + 8 * $u + 40))
                $Anim.EdgeTarget = $wallY - [Math]::Min($maxUp, 140 + $rand.NextDouble() * 260)
                # manchmal klettert er bis ganz nach oben und weiter am oberen Rand entlang
                $Anim.EdgeTop = $Anim.EdgeForceTop -or ($rand.NextDouble() -lt 0.5)
                $Anim.EdgeForceTop = $false
                if ($Anim.EdgeTop) { $Anim.EdgeTarget = $s.WT + 6 * $u }
            }
        }
        'climb' {
            $walking = $true
            $sp = 42; if ($Anim.EdgeTop) { $sp = 65 }
            $y = $f.Y - $sp * $dt
            if ($y -le $Anim.EdgeTarget) {
                $y = $Anim.EdgeTarget; $Anim.EdgeT0 = $t
                if ($Anim.EdgeTop) { $Anim.EdgePhase = 'toTop' } else { $Anim.EdgePhase = 'pause' }
            }
            Set-Feet $wallX $y
        }
        'toTop' {
            # um die obere Ecke herum: jetzt haengt er kopfueber am oberen Rand
            $q = Get-Smooth ([Math]::Min(1, $k / 0.5))
            $PetRot.Angle = -90 * $side - 90 * $side * $q
            $topY = $s.WT; $cornerX = $wallX - $side * 6 * $u
            Set-Feet ($wallX + ($cornerX - $wallX) * $q) (($s.WT + 6 * $u) + ($topY - ($s.WT + 6 * $u)) * $q)
            Set-Legs 0
            if ($k -ge 0.5) {
                $Anim.EdgePhase = 'ceil'; $Anim.EdgeT0 = $t
                $maxDist = ($s.WR - $s.WL) - 24 * $u
                $Anim.EdgeCeilX = $cornerX - $side * [Math]::Min($maxDist, 160 + $rand.NextDouble() * 320)
            }
        }
        'ceil' {
            $walking = $true
            if (($rand.NextDouble() -lt 0.05 * $dt -and -not $Anim.EdgeForceSwing) -or $Anim.EdgeForceFall) { Start-EdgeFall; return }
            $x = $f.X - $side * 55 * $dt
            if (($side -gt 0 -and $x -le $Anim.EdgeCeilX) -or ($side -lt 0 -and $x -ge $Anim.EdgeCeilX)) {
                $x = $Anim.EdgeCeilX; $Anim.EdgeT0 = $t
                if ($Anim.EdgeForceSwing -or $rand.NextDouble() -lt 0.55) {
                    $Anim.EdgeForceSwing = $false
                    $Anim.EdgePhase = 'swingIn'; $Anim.EdgeRot0 = $PetRot.Angle
                    $Anim.SwingRot.Angle = 0; $Anim.SwingScale.ScaleY = 0
                    $Anim.SwingCv.Visibility = 'Visible'
                    Set-Legs 0
                } else { $Anim.EdgePhase = 'ceilPause' }
            }
            Set-Feet $x $s.WT
        }
        'ceilPause' {
            # haengt kopfueber und strampelt/winkt
            if ([int][Math]::Floor($k * 3) % 2 -eq 0 -and $k -lt 1.5) { $Anim.ArmsUpUntil = $t + 0.1 }
            if ($k -lt 0.6) { $Anim.HappyUntil = $t + 0.1 }
            if ($k -ge 0.7 -and -not $Anim.EdgeFallChecked) {
                $Anim.EdgeFallChecked = $true
                if ($rand.NextDouble() -lt 0.35) { Start-EdgeFall; return }   # ups, losgelassen!
            }
            if ($k -ge 2.0) { $Anim.EdgePhase = 'ceilBack'; $Anim.EdgeT0 = $t }
        }
        'swingIn' {
            # Schaukel rollt sich ab, er dreht sich richtig rum und setzt sich drauf
            $L = $Anim.SwingLen
            $q1 = Get-Smooth ([Math]::Min(1, $k / 0.45))
            $Anim.SwingScale.ScaleY = $q1
            $q = Get-Smooth ([Math]::Max(0, [Math]::Min(1, ($k - 0.25) / 0.6)))
            $PetRot.Angle = $Anim.EdgeRot0 * (1 - $q)
            $PetMove.X = 0; $PetMove.Y = $L * $q
            $Anim.ArmsUpUntil = $t + 0.1
            if ($k -ge 0.9) {
                $PetRot.Angle = 0; $PetMove.Y = $L
                $Anim.EdgePhase = 'swing'; $Anim.EdgeT0 = $t
                $Anim.SwingDur = 7 + $rand.NextDouble() * 4
                $Anim.NextWiii = $t + 1.5
            }
        }
        'swing' {
            # Schwung holen, schaukeln, ausschwingen lassen
            $L = $Anim.SwingLen
            $dur = $Anim.SwingDur
            $amp = 32 * [Math]::Min(1, $k / 2.5)
            if ($k -gt $dur - 2.5) { $amp = 32 * [Math]::Max(0, ($dur - $k) / 2.5) }
            $th = $amp * [Math]::Sin($k * 2 * [Math]::PI / 1.9)
            $Anim.SwingRot.Angle = $th
            $r = $th * [Math]::PI / 180
            $PetRot.Angle = $th
            $PetMove.X = -$L * [Math]::Sin($r); $PetMove.Y = $L * [Math]::Cos($r)
            # Beine baumeln mit dem Schwung, Arme halten sich an den Seilen fest
            if ([Math]::Cos($k * 2 * [Math]::PI / 1.9) -gt 0) { Set-Legs 1 } else { Set-Legs 2 }
            $Anim.ArmsUpUntil = $t + 0.1
            if ($amp -gt 20) { $Anim.HappyUntil = $t + 0.1; Set-Mouth 'small' } else { Set-Mouth 'none' }
            if ($t -ge $Anim.NextWiii -and $amp -gt 15) {
                $Anim.NextWiii = $t + 2 + $rand.NextDouble() * 2
                $w = @('Wiii!', 'Wuuuh!', '♪', 'Höher!', '♥')
                Add-Particle $w[$rand.Next($w.Count)] '#FFE25A7A'
                $pt = $Anim.Particles[$Anim.Particles.Count - 1]
                $pt.Y = 9 * $u + $L - 11 * $u; $pt.X = 8 * $u + $PetMove.X - 2 * $u
            }
            if ($k -ge $dur) { $Anim.EdgePhase = 'swingOut'; $Anim.EdgeT0 = $t; $Anim.SwingRot.Angle = 0; Set-Legs 0 }
        }
        'swingOut' {
            # wieder kopfueber an den Rand, Schaukel rollt sich auf
            $L = $Anim.SwingLen
            $q = Get-Smooth ([Math]::Min(1, $k / 0.6))
            $PetRot.Angle = $Anim.EdgeRot0 * $q
            $PetMove.X = 0; $PetMove.Y = $L * (1 - $q)
            $q2 = Get-Smooth ([Math]::Max(0, [Math]::Min(1, ($k - 0.35) / 0.45)))
            $Anim.SwingScale.ScaleY = 1 - $q2
            if ($k -ge 0.85) {
                $PetMove.Y = 0; $PetRot.Angle = $Anim.EdgeRot0
                $Anim.SwingCv.Visibility = 'Collapsed'
                $Anim.EdgePhase = 'ceilPause'; $Anim.EdgeT0 = $t
            }
        }
        'drop' {
            # faellt runter und dreht sich dabei richtig herum
            $Anim.EdgeVy += 1500 * $dt
            $Anim.EdgeCy += $Anim.EdgeVy * $dt
            $q = Get-Smooth ([Math]::Min(1, $k / 0.55))
            $PetRot.Angle = $Anim.EdgeRot0 * (1 - $q)
            $th = $PetRot.Angle * [Math]::PI / 180
            $fx = $Anim.EdgeCx - 4 * $u * [Math]::Sin($th)
            $fy = $Anim.EdgeCy + 4 * $u * [Math]::Cos($th)
            $Anim.ArmsUpUntil = $t + 0.1
            Set-Mouth 'open'
            if ($fy -ge $s.WB) {
                $PetRot.Angle = 0
                Set-Feet $Anim.EdgeCx $s.WB
                $Anim.EdgePhase = 'ouch'; $Anim.EdgeT0 = $t
                $l = @('Aua! 😵', 'Autsch!! 💫', 'Uff… das tat weh. 🤕', 'Aua aua… alles dreht sich… 😵‍💫')
                Show-Bubble $l[$rand.Next($l.Count)] 3
                1..4 | ForEach-Object { Add-Particle '★' '#FFF2B233' }
                $State.Happy = [Math]::Max(0, $State.Happy - 2)
            } else {
                Set-Feet $fx $fy
            }
        }
        'ouch' {
            # plattgedrueckt, dann benommen (Augen zu, wackelt), dann geht's weiter
            $PetScale.ScaleY = [Math]::Min(1, 0.6 + 0.4 * ($k / 0.35)); $PetScale.ScaleX = [Math]::Max(1, 1.35 - 0.35 * ($k / 0.35))
            if ($k -lt 1.4) {
                $Anim.BlinkEnd = $t + 0.1
                $PetMove.X = [Math]::Sin($k * 14) * 0.25 * $u
                Set-Mouth 'small'
            } else { $PetMove.X = 0; Set-Mouth 'none' }
            if ($k -ge 1.9) {
                $PetScale.ScaleX = 1; $PetScale.ScaleY = 1; $PetMove.X = 0
                $Anim.EdgePhase = 'home'; $Anim.EdgeT0 = $t
                Set-Look ([Math]::Sign($Anim.EdgeHome - (Get-Feet).X))
            }
        }
        'ceilBack' {
            $walking = $true
            $cornerX = $wallX - $side * 6 * $u
            $x = $f.X + $side * 55 * $dt
            if (($side -gt 0 -and $x -ge $cornerX) -or ($side -lt 0 -and $x -le $cornerX)) { $x = $cornerX; $Anim.EdgePhase = 'fromTop'; $Anim.EdgeT0 = $t }
            Set-Feet $x $s.WT
        }
        'fromTop' {
            $q = Get-Smooth ([Math]::Min(1, $k / 0.5))
            $PetRot.Angle = -180 * $side + 90 * $side * $q
            $cornerX = $wallX - $side * 6 * $u
            Set-Feet ($cornerX + ($wallX - $cornerX) * $q) ($s.WT + 6 * $u * $q)
            Set-Legs 0
            if ($k -ge 0.5) { $PetRot.Angle = -90 * $side; $Anim.EdgePhase = 'down'; $Anim.EdgeT0 = $t }
        }
        'pause' {
            # haengt an der Wand und winkt / schaut sich um
            if ([int][Math]::Floor($k * 3) % 2 -eq 0 -and $k -lt 1.4) { $Anim.ArmsUpUntil = $t + 0.1 }
            if ($k -lt 0.05 -and $Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.6) {
                $l = @('Schau mal, ich kann klettern! 🦎', 'Huch, ganz schön hoch hier! 😳', 'Hallooo von hier oben! 👋', 'Ich bin ein Gecko! 🦎')
                Show-Bubble $l[$rand.Next($l.Count)] 2.5
            }
            if ($k -ge 2.2) { $Anim.EdgePhase = 'down'; $Anim.EdgeT0 = $t }
        }
        'down' {
            $walking = $true
            $sp = 55; if ($Anim.EdgeTop) { $sp = 75 }
            $y = $f.Y + $sp * $dt
            if ($y -ge $wallY) { $y = $wallY; $Anim.EdgePhase = 'turnDown'; $Anim.EdgeT0 = $t }
            Set-Feet $wallX $y
        }
        'turnDown' {
            $q = Get-Smooth ([Math]::Min(1, $k / 0.5))
            $PetRot.Angle = -90 * $side * (1 - $q)
            Set-Feet ($wallX + ($nearX - $wallX) * $q) ($wallY + ($s.WB - $wallY) * $q)
            Set-Legs 0
            if ($k -ge 0.5) { $PetRot.Angle = 0; $Anim.EdgePhase = 'home'; $Anim.EdgeT0 = $t; Set-Look (-$side) }
        }
        'home' {
            $walking = $true
            $dir = [Math]::Sign($Anim.EdgeHome - $f.X)
            $x = $f.X + $dir * 60 * $dt
            if ($dir -eq 0 -or ($dir -gt 0 -and $x -ge $Anim.EdgeHome) -or ($dir -lt 0 -and $x -le $Anim.EdgeHome)) {
                $x = $Anim.EdgeHome
                $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3; Set-Look 0; Set-Legs 0
                Save-PetState
            }
            Set-Feet $x $s.WB
        }
    }
    if ($walking) { Set-Legs (1 + ([int][Math]::Floor($t * 7) % 2)) }
}

function Start-EdgeFall {
    $u = $State.PixelSize
    $f = Get-Feet
    $th = $PetRot.Angle * [Math]::PI / 180
    # Koerpermitte aus Fusspunkt + Drehung berechnen, die faellt dann
    $Anim.EdgeCx = $f.X + 4 * $u * [Math]::Sin($th)
    $Anim.EdgeCy = $f.Y - 4 * $u * [Math]::Cos($th)
    $Anim.EdgeVy = 0
    $Anim.EdgeRot0 = $PetRot.Angle
    $Anim.EdgeForceFall = $false
    $Anim.EdgePhase = 'drop'; $Anim.EdgeT0 = $Anim.T
    Set-Legs 0
}

# ================================================================ Herumhuepfen
function Start-Hop([string]$Prop = '') {
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { return }
    $t = $Anim.T
    $Anim.Mode = 'hop'; $Anim.HopT0 = $t
    $Anim.HopN = 2 + $rand.Next(3)                       # 2-4 Huepfer
    $Anim.HopDir = 0
    # Herbst/Fruehling/Regen: manchmal in Laub, Blumen oder Pfuetze huepfen
    if (-not $Prop -and $rand.NextDouble() -lt 0.35) {
        switch ($Anim.SeasonNow) { 'autumn' { $Prop = 'leaves' } 'spring' { $Prop = 'flowers' } 'rain' { $Prop = 'puddle' } }
    }
    $Anim.HopProp = $Prop; $Anim.HopLanded = -1
    if ($Prop) {
        $Anim.HopN = 3 + $rand.Next(2)
        Show-HopProp $Prop
        Set-Legs 0; Set-Look 0
        if ($Bubble.Visibility -ne 'Visible') {
            switch ($Prop) {
                'leaves'  { Show-Bubble 'Raschel, raschel! 🍂' 2.5 }
                'flowers' { Show-Bubble 'Frühling! 🌸 Hüpf durch die Blumen!' 2.5 }
                'puddle'  { Show-Bubble 'Pfützenspringen! 💦☂️' 2.5 }
            }
        }
        return
    }
    # am Boden huepft er manchmal ein Stueck zur Seite
    if ((Test-OnFloor) -and $rand.NextDouble() -lt 0.6) {
        $Anim.HopDir = (-1, 1)[$rand.Next(2)]
        if ($null -ne $Anim.HomeX) {
            if ($win.Left -gt $Anim.HomeX + 60) { $Anim.HopDir = -1 } elseif ($win.Left -lt $Anim.HomeX - 60) { $Anim.HopDir = 1 }
        }
    }
    Set-Legs 0; Set-Look $Anim.HopDir
    if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.3) {
        $l = @('Hüpf, hüpf! 🐇', 'Juhuu! ✨', 'Boing boing! 😄', 'Ich hab so viel Energie!')
        Show-Bubble $l[$rand.Next($l.Count)] 2.5
    }
}

function Update-Hop([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $cyc = 0.55
    $k = $t - $Anim.HopT0
    $i = [Math]::Floor($k / $cyc)
    $p = ($k - $i * $cyc) / $cyc
    if ($i -ge $Anim.HopN) {
        $PetMove.Y = 0; $PetScale.ScaleX = 1; $PetScale.ScaleY = 1
        $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 2 + $rand.NextDouble() * 2
        Set-Look 0
        return
    }
    $hgt = 2.6 * $u; if ($i -eq $Anim.HopN - 1) { $hgt = 3.4 * $u }   # letzter Huepfer am hoechsten
    if ($p -lt 0.18) {
        # in die Hocke
        $q = $p / 0.18
        $PetScale.ScaleY = 1 - 0.18 * $q; $PetScale.ScaleX = 1 + 0.12 * $q
        $PetMove.Y = 0
        Set-Arms 'down'
    } elseif ($p -lt 0.78) {
        # Flug: gestreckt, Arme hoch
        $q = ($p - 0.18) / 0.6
        $PetMove.Y = -$hgt * 4 * $q * (1 - $q)
        $st = 1 - [Math]::Abs($q - 0.5) * 2
        $PetScale.ScaleY = 1 + 0.1 * $st; $PetScale.ScaleX = 1 - 0.07 * $st
        Set-Arms 'up'
        if ($Anim.HopDir -ne 0) {
            $x = $win.Left + $Anim.HopDir * 70 * $dt
            $x = [Math]::Max((Get-MinLeft), [Math]::Min((Get-MaxLeft), $x))
            $win.Left = $x
        }
    } else {
        # Landung: federn
        $q = ($p - 0.78) / 0.22
        if ($Anim.HopProp -and $Anim.HopLanded -ne $i) { $Anim.HopLanded = $i; Add-PropBurst }
        $PetMove.Y = 0
        $PetScale.ScaleY = 0.86 + 0.14 * $q; $PetScale.ScaleX = 1.1 - 0.1 * $q
        Set-Arms 'down'
        $Anim.HappyUntil = $t + 0.08
    }
}

# ================================================================ Draussen spielen (je nach Jahreszeit)
function Start-Outdoor {
    switch (Get-Season) {
        'winter' { Start-Snow }
        'summer' { Start-Pool }
        'autumn' { Start-Hop 'leaves' }
        'spring' { Start-Hop 'flowers' }
        'rain'   { Start-Hop 'puddle' }
    }
}

function Add-Flake([double]$x, [double]$y, [double]$vy, [double]$life) {
    $u = $State.PixelSize
    $s = [Math]::Max(2, [Math]::Round((0.3 + $rand.NextDouble() * 0.3) * $u))
    Add-Bit $x $y '#FFF7FBFF' $s (($rand.NextDouble() - 0.5) * 12) $vy 0 $life $false
    $el = $Anim.Bits[$Anim.Bits.Count - 1].El
    $el.Stroke = Get-CachedBrush '#FFA9C1E0'; $el.StrokeThickness = 1
}

# Wetter rund ums Pet: Schneeflocken, Blaetter, Bluetenblaetter oder Regen
function Update-Weather([double]$t) {
    if (-not $State.WeatherFx -or $Anim.Hidden -or $Anim.Mode -match '^(edge|fall|drag)$') { return }
    if ($t -lt $Anim.NextFlake) { return }
    $u = $State.PixelSize
    $x = (-3 + $rand.NextDouble() * 22) * $u
    switch ($Anim.SeasonNow) {
        'winter' {
            $Anim.NextFlake = $t + 0.35 + $rand.NextDouble() * 0.5
            if ($Anim.Mode -eq 'snow') { $Anim.NextFlake = $t + 0.07 + $rand.NextDouble() * 0.1 }
            $vy = 14 + $rand.NextDouble() * 16
            Add-Flake $x (-5 * $u) $vy ((14 * $u) / $vy)
        }
        'autumn' {
            $Anim.NextFlake = $t + 1.2 + $rand.NextDouble() * 1.6
            $cols = @('#FFE07B39', '#FFC4502E', '#FFE8B14A', '#FF9C5B2E')
            $vy = 22 + $rand.NextDouble() * 12
            Add-Bit $x (-5 * $u) $cols[$rand.Next($cols.Count)] ([Math]::Max(2, [Math]::Round(0.55 * $u))) (($rand.NextDouble() - 0.5) * 28) $vy 0 ((14 * $u) / $vy) $false
        }
        'spring' {
            $Anim.NextFlake = $t + 1.0 + $rand.NextDouble() * 1.2
            $cols = @('#FFF7B6C8', '#FFFFD6E2', '#FFFFF1A8')
            $vy = 18 + $rand.NextDouble() * 10
            Add-Bit $x (-5 * $u) $cols[$rand.Next($cols.Count)] ([Math]::Max(2, [Math]::Round(0.4 * $u))) (($rand.NextDouble() - 0.5) * 24) $vy 0 ((14 * $u) / $vy) $false
        }
        'rain' {
            $Anim.NextFlake = $t + 0.05 + $rand.NextDouble() * 0.05
            $y0 = -9 * $u; $stop = 9 * $u
            # Tropfen, die auf den Schirm fallen, hoeren dort auf
            if ($Anim.Umbrella) {
                $px = [Windows.Controls.Canvas]::GetLeft($PetCanvas) + $PetMove.X
                if ($x -gt $px + 3 * $u -and $x -lt $px + 15 * $u) { $stop = [Windows.Controls.Canvas]::GetTop($PetCanvas) + $PetMove.Y - 6 * $u }
            }
            $vy = 300
            Add-Bit $x $y0 '#CC6FA8DC' 2 -12 $vy 0 ([Math]::Max(0.05, ($stop - $y0) / $vy)) $false
            $el = $Anim.Bits[$Anim.Bits.Count - 1].El
            $el.Width = [Math]::Max(1, 0.2 * $u); $el.Height = 0.9 * $u
        }
        default { $Anim.NextFlake = $t + 2 }
    }
}

# ---------------------------------------------------------------- Winter: im Schnee spielen
function Start-Snow {
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { return }
    $t = $Anim.T
    $Anim.Mode = 'snow'; $Anim.SnowT0 = $t; $Anim.SnowPat = -1; $Anim.SnowSaid = $false; $Anim.SnowThrown = $false; $Anim.SnowNext = $t
    $Anim.NodUntil = 0
    Set-Legs 0; Set-Look 0; $PetMove.X = 0; $PetMove.Y = 0
    $Anim.SnowCv.Opacity = 1; $Anim.SnowCv.Visibility = 'Visible'
    $Anim.SnowGround.Opacity = 0; $Anim.SnowBall.Visibility = 'Collapsed'
    foreach ($s in $Anim.SmBaseSc, $Anim.SmHeadSc, $Anim.SmDecoSc) { $s.ScaleX = 0; $s.ScaleY = 0 }
    if ($Bubble.Visibility -ne 'Visible') {
        $l = @('Schnee! ❄️ Ich bau einen Schneemann!', 'Juhu, es schneit! ☃️', 'Schneeflocken fangen! ❄️😛')
        Show-Bubble $l[$rand.Next($l.Count)] 3
    }
}

function Update-Snow([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $k = $t - $Anim.SnowT0
    $Anim.SnowGround.Opacity = [Math]::Min(1, $k / 0.8)
    $PetMove.X = 0
    if ($k -lt 2.4) {
        # Schneeflocken mit der Zunge fangen
        $PetMove.X = [Math]::Sin($k * 4) * 0.4 * $u
        Set-Arms 'up'; Set-Mouth 'small'; Set-Look 0
        if ($k -gt 0.2 -and $t -ge $Anim.SnowNext) {
            $Anim.SnowNext = $t + 0.15
            Add-Flake ((5.5 + $rand.NextDouble() * 5) * $u) (-4 * $u) 45 ((7 * $u) / 45)
        }
    } elseif ($k -lt 6.8) {
        # Schneemann bauen: abwechselnd klopfen und formen
        Set-Mouth 'none'; Set-Look 1
        $pat = [int][Math]::Floor($k / 0.22) % 2
        if ($pat -eq 0) { Set-Arms 'hold' } else { Set-Arms 'down' }
        $PetScale.ScaleY = 1 - 0.04 * $pat; $PetScale.ScaleX = 1 + 0.03 * $pat
        $b = Get-Pop (($k - 2.5) / 1.2); $Anim.SmBaseSc.ScaleX = $b; $Anim.SmBaseSc.ScaleY = $b
        $h = Get-Pop (($k - 4.0) / 0.6); $Anim.SmHeadSc.ScaleX = $h; $Anim.SmHeadSc.ScaleY = $h
        $d = Get-Pop (($k - 5.3) / 0.5); $Anim.SmDecoSc.ScaleX = $d; $Anim.SmDecoSc.ScaleY = $d
        if ($pat -ne $Anim.SnowPat) {
            $Anim.SnowPat = $pat
            if ($pat -eq 0) {
                foreach ($i in 1..2) { Add-Flake ((13 + $rand.NextDouble() * 4) * $u) ((6.5 + $rand.NextDouble() * 2) * $u) -60 0.5 }
            }
        }
    } elseif ($k -lt 8.6) {
        # stolz bewundern
        $PetScale.ScaleX = 1; $PetScale.ScaleY = 1
        Set-Arms 'up'; Set-Look 1; Set-Mouth 'none'; $Anim.HappyUntil = $t + 0.1
        if (-not $Anim.SnowSaid) {
            $Anim.SnowSaid = $true; Add-Particle '♥'
            if ($Bubble.Visibility -ne 'Visible') {
                $l = @('Darf ich vorstellen: Herr Schneemann! ☃️', 'Tadaa! ☃️ Schön, oder?', 'Mein Schneemann hat sogar einen Schal! ☃️')
                Show-Bubble $l[$rand.Next($l.Count)] 3
            }
        }
    } elseif ($k -lt 10.6) {
        # Schneeball formen und werfen
        $q = $k - 8.6
        Set-Look -1
        if ($q -lt 0.4) {
            $PetScale.ScaleY = 1 - 0.15 * ($q / 0.4); $PetScale.ScaleX = 1 + 0.1 * ($q / 0.4)
            Set-Arms 'down'
        } elseif ($q -lt 1.1) {
            $PetScale.ScaleY = 1; $PetScale.ScaleX = 1
            Set-Arms 'hold'
            $bs = (0.7 + 1.0 * [Math]::Min(1, ($q - 0.4) / 0.5)) * $u
            $ball = $Anim.SnowBall
            $ball.Width = $bs; $ball.Height = $bs; $ball.Visibility = 'Visible'
            [Windows.Controls.Canvas]::SetLeft($ball, 8 * $u - $bs / 2); [Windows.Controls.Canvas]::SetTop($ball, 4.9 * $u - $bs / 2)
        } else {
            if (-not $Anim.SnowThrown) {
                $Anim.SnowThrown = $true
                $Anim.SnowBall.Visibility = 'Collapsed'
                Add-Bit (7.2 * $u) (2.5 * $u) '#FFF7FBFF' ([Math]::Round(1.5 * $u)) -150 -230 650 1.7 $false
                $el = $Anim.Bits[$Anim.Bits.Count - 1].El
                $el.Stroke = Get-CachedBrush '#FFA9C1E0'; $el.StrokeThickness = [Math]::Max(1, 0.15 * $u)
            }
            if ($q -lt 1.5) { Set-Arms 'up' } else { Set-Arms 'down' }
        }
    } elseif ($k -lt 11.8) {
        $PetScale.ScaleX = 1; $PetScale.ScaleY = 1
        Set-Look 0; Set-Arms 'up'; $Anim.HappyUntil = $t + 0.1
    } elseif ($k -lt 12.8) {
        Set-Arms 'down'
        $Anim.SnowCv.Opacity = [Math]::Max(0, 1 - ($k - 11.8))
    } else {
        $Anim.SnowCv.Visibility = 'Collapsed'; $Anim.SnowCv.Opacity = 1
        $PetScale.ScaleX = 1; $PetScale.ScaleY = 1; $PetMove.X = 0; $PetMove.Y = 0
        $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
        Set-Look 0
        $State.Happy = [Math]::Min(100, $State.Happy + 4)
    }
}

# ---------------------------------------------------------------- Sommer: Planschbecken
function Start-Pool {
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { return }
    $t = $Anim.T
    $Anim.Mode = 'pool'; $Anim.PoolT0 = $t; $Anim.PoolUntil = $t + 11 + $rand.NextDouble() * 4
    $Anim.PoolSplashed = $false; $Anim.PoolSlap = -1; $Anim.PoolNextLine = $t + 4
    $Anim.DuckX = 11.0; $Anim.DuckDir = -1
    $Anim.NodUntil = 0
    Set-Legs 0; Set-Look 0; $PetMove.X = 0; $PetMove.Y = 0
    foreach ($s in $Anim.PoolBackSc, $Anim.PoolFrontSc) { $s.ScaleX = 0; $s.ScaleY = 0 }
    $Anim.PoolBack.Visibility = 'Visible'; $Anim.PoolFront.Visibility = 'Visible'
    if ($Bubble.Visibility -ne 'Visible') {
        $l = @('Planschbecken! 😎💦', 'Sommer, Sonne, Planschen! ☀️', 'Ab ins kühle Nass! 💦')
        Show-Bubble $l[$rand.Next($l.Count)] 3
    }
}

function Add-Splash([double]$x, [int]$n, [double]$up) {
    $u = $State.PixelSize
    $cols = @('#DD6FC6F0', '#EEBFEAFF', '#DD4FB3E8')
    for ($i = 0; $i -lt $n; $i++) {
        $vx = ($rand.NextDouble() - 0.5) * 140
        Add-Bit ($x + ($rand.NextDouble() - 0.5) * 2 * $u) (6.5 * $u) $cols[$rand.Next($cols.Count)] ([Math]::Max(2, [Math]::Round(0.35 * $u))) $vx (-$up - $rand.NextDouble() * 90) 700 0.9 $true
    }
}

function Update-Pool([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $k = $t - $Anim.PoolT0
    $end = $Anim.PoolUntil - $t
    # Becken ploppt auf und schrumpft am Ende wieder
    $sc = Get-Pop ($k / 0.5)
    if ($end -lt 0.6) { $sc = 1 - (Get-Smooth ((0.6 - $end) / 0.6)) }
    foreach ($s in $Anim.PoolBackSc, $Anim.PoolFrontSc) { $s.ScaleX = $sc; $s.ScaleY = $sc }
    # Quietscheente schwimmt hin und her
    $Anim.DuckX += $Anim.DuckDir * 1.3 * $dt
    if ($Anim.DuckX -lt 1.2) { $Anim.DuckX = 1.2; $Anim.DuckDir = 1 } elseif ($Anim.DuckX -gt 12.2) { $Anim.DuckX = 12.2; $Anim.DuckDir = -1 }
    $Anim.DuckFlip.ScaleX = $Anim.DuckDir
    [Windows.Controls.Canvas]::SetLeft($Anim.Duck, $Anim.DuckX * $u)
    [Windows.Controls.Canvas]::SetTop($Anim.Duck, 7.25 * $u - $Anim.Duck.Height + [Math]::Sin($t * 2.6) * 0.15 * $u)
    if ($k -lt 1.0) {
        # reinhuepfen
        $q = [Math]::Max(0, [Math]::Min(1, ($k - 0.35) / 0.6))
        $PetMove.Y = -3 * $u * 4 * $q * (1 - $q)
        Set-Arms 'up'; Set-Mouth 'none'
    } elseif ($end -gt 0.9) {
        if (-not $Anim.PoolSplashed) { $Anim.PoolSplashed = $true; Add-Splash (8 * $u) 12 140 }
        # planschen: abwechselnd mit den Armen aufs Wasser hauen
        $PetMove.Y = -[Math]::Abs([Math]::Sin($t * 3)) * 0.35 * $u
        $slap = [int][Math]::Floor($k / 0.32) % 2
        if ($slap -ne $Anim.PoolSlap) {
            $Anim.PoolSlap = $slap
            if ($slap -eq 1) {
                Set-Arms 'hold'; Set-Mouth 'small'
                $hx = 3 * $u; if ([int][Math]::Floor($k / 0.64) % 2 -eq 1) { $hx = 13 * $u }
                Add-Splash $hx (3 + $rand.Next(3)) 120
                if ($rand.NextDouble() -lt 0.3) { $Anim.HappyUntil = $t + 0.35 }
            } else { Set-Arms 'up'; Set-Mouth 'none' }
        }
        if ($t -ge $Anim.PoolNextLine) {
            $Anim.PoolNextLine = $t + 3.5 + $rand.NextDouble() * 2
            if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.55) {
                $l = @('Platsch! 💦', 'Herrlich kühl! 😎', 'Quietscheentchen, du bist mein Freund! 🦆', 'Wasserschlacht! 💦💦', 'Sommer ist die beste Jahreszeit! ☀️')
                Show-Bubble $l[$rand.Next($l.Count)] 2.5
            }
        }
    } elseif ($end -gt 0) {
        # raushuepfen, tropfnass
        $q = [Math]::Max(0, [Math]::Min(1, (0.9 - $end) / 0.7))
        $PetMove.Y = -3 * $u * 4 * $q * (1 - $q)
        Set-Arms 'up'; Set-Mouth 'none'
        if ($rand.NextDouble() -lt 0.25) { Add-Splash (8 * $u) 1 0 }
    } else {
        $Anim.PoolBack.Visibility = 'Collapsed'; $Anim.PoolFront.Visibility = 'Collapsed'
        $PetMove.X = 0; $PetMove.Y = 0
        $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
        Set-Mouth 'none'
        $State.Happy = [Math]::Min(100, $State.Happy + 4)
    }
}

# ---------------------------------------------------------------- Herbst/Fruehling/Regen: Requisite zum Reinhuepfen
function Show-HopProp([string]$kind) {
    $u = $State.PixelSize
    $pc = $Anim.PropCv
    $pc.Children.Clear()
    switch ($kind) {
        'leaves' {
            $fu = [Math]::Max(2, [Math]::Round(0.6 * $u))
            Add-PixelArt $pc $fu (8 * $u - 6 * $fu) (9 * $u - 5 * $fu) $LeafArt.Rows $LeafArt.Pal
        }
        'puddle' {
            $w1 = Get-CachedBrush '#CC5B9BD5'; $w2 = Get-CachedBrush '#CC7FB6E6'; $hl = Get-CachedBrush '#DDE3F2FF'
            [void](New-Px $pc $u 4.5 8.35 7 0.25 $w2)
            [void](New-Px $pc $u 2.5 8.6 11 0.25 $w1)
            [void](New-Px $pc $u 3.5 8.85 9 0.15 $w1)
            [void](New-Px $pc $u 5 8.4 2.5 0.12 $hl)
        }
        'flowers' {
            $fu = [Math]::Max(2, [Math]::Round(0.5 * $u))
            $i = 0
            foreach ($fx in 0.3, 2.0, 12.6, 14.4, -1.4) {
                Add-PixelArt $pc $fu ($fx * $u) (9 * $u - 5 * $fu) $FlowerArt.Rows $FlowerArt.Pals[$i % 3]
                $i++
            }
        }
    }
    $pc.Opacity = 1; $pc.Visibility = 'Visible'
}

function Add-PropBurst {
    $u = $State.PixelSize
    switch ($Anim.HopProp) {
        'leaves'  { $cols = @('#FFE07B39', '#FFC4502E', '#FFE8B14A', '#FF9C5B2E'); $n = 9; $s = 0.55 }
        'flowers' { $cols = @('#FFF7A1C4', '#FFB79CF0', '#FFFFFFFF', '#FFFFE066'); $n = 6; $s = 0.4 }
        'puddle'  { $cols = @('#DD6FA8DC', '#EEBFE3FA'); $n = 10; $s = 0.35 }
        default   { return }
    }
    for ($i = 0; $i -lt $n; $i++) {
        Add-Bit ((5 + $rand.NextDouble() * 6) * $u) (8.2 * $u) $cols[$rand.Next($cols.Count)] ([Math]::Max(2, [Math]::Round($s * $u))) (($rand.NextDouble() - 0.5) * 170) (-110 - $rand.NextDouble() * 120) 650 1.1 $true
    }
}

# ================================================================ Teddy knuddeln
function Start-Hug {
    if ($Anim.Mode -eq 'eat' -or $Anim.Mode -eq 'sleep' -or $Anim.Mode -eq 'wake' -or $Anim.Mode -eq 'fall') { return }
    if ($Anim.Hidden) { Show-Pet }
    $t = $Anim.T
    $Anim.Mode = 'hug'; $Anim.HugT0 = $t; $Anim.HugUntil = $t + 4.5 + $rand.NextDouble() * 2.5
    $Anim.NodUntil = 0
    Set-Legs 0; Set-Look 0; $PetMove.Y = 0
    $Anim.TeddyScale.ScaleX = 0.2; $Anim.TeddyScale.ScaleY = 0.2
    $Anim.TeddyCv.Visibility = 'Visible'
    $Anim.NextHeart = $t + 0.6
    if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.6) {
        $l = @('Mein Teddy! 🧸💕', '*knuddel* 🧸', 'Teddy und ich sind beste Freunde! 🧸', 'Kurz kuscheln… 🧸')
        Show-Bubble $l[$rand.Next($l.Count)] 3
    }
}

function Update-Hug([double]$t) {
    $u = $State.PixelSize
    $k = $t - $Anim.HugT0
    $end = $Anim.HugUntil - $t
    # Teddy ploppt in seine Arme, er wiegt ihn hin und her
    $sc = [Math]::Min(1, $k / 0.25); if ($end -lt 0.25) { $sc = [Math]::Max(0, $end / 0.25) }
    $Anim.TeddyScale.ScaleX = $sc; $Anim.TeddyScale.ScaleY = $sc
    $sway = [Math]::Sin($k * 2.8)
    $PetMove.X = $sway * 0.3 * $u
    $Anim.TeddyRot.Angle = $sway * 9
    $tw = $Anim.TeddyCv.Width
    [Windows.Controls.Canvas]::SetLeft($Anim.TeddyCv, 8 * $u - $tw / 2 + $PetMove.X)
    [Windows.Controls.Canvas]::SetTop($Anim.TeddyCv, 4.6 * $u)
    if ($k -gt 0.4) { $Anim.HappyUntil = $t + 0.1 }
    $Anim.BlushUntil = $t + 0.8
    Set-Mouth 'none'
    if ($t -ge $Anim.NextHeart) { $Anim.NextHeart = $t + 0.9 + $rand.NextDouble() * 0.6; Add-Particle '♥' }
    if ($end -le 0) {
        $Anim.TeddyCv.Visibility = 'Collapsed'; $PetMove.X = 0
        $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
        $State.Happy = [Math]::Min(100, $State.Happy + 3)
    }
}

# ================================================================ Laptop (wenn du am PC arbeitest)
$script:IdleApi = $false
try {
    Add-Type -Namespace PetNative -Name Idle -MemberDefinition @'
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
public struct LII { public uint cbSize; public uint dwTime; }
[System.Runtime.InteropServices.DllImport("user32.dll")]
static extern bool GetLastInputInfo(ref LII p);
public static long IdleMs() {
    LII l = new LII(); l.cbSize = (uint)System.Runtime.InteropServices.Marshal.SizeOf(typeof(LII));
    if (!GetLastInputInfo(ref l)) return -1;
    return (long)(uint)((uint)System.Environment.TickCount - l.dwTime);
}
'@ -ErrorAction Stop
    $script:IdleApi = $true
} catch { }

# Wie laut spielt dein Geraet gerade etwas ab? (nur der Pegel 0..1 - es wird nichts aufgenommen)
$script:AudioApi = $false
try {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
namespace PetAudio {
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCom { }
    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator {
        [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
        [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice device);
    }
    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice {
        [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
    }
    [ComImport, Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioMeterInformation { [PreserveSig] int GetPeakValue(out float peak); }
    public static class Meter {
        static IAudioMeterInformation meter;
        static int lastFetch;
        public static float Peak() {
            try {
                int now = Environment.TickCount;
                if (meter == null || unchecked(now - lastFetch) > 10000) {
                    lastFetch = now; meter = null;
                    IMMDeviceEnumerator en = (IMMDeviceEnumerator)new MMDeviceEnumeratorCom();
                    IMMDevice dev;
                    if (en.GetDefaultAudioEndpoint(0, 1, out dev) != 0 || dev == null) return -1f;
                    Guid iid = typeof(IAudioMeterInformation).GUID;
                    object o;
                    if (dev.Activate(ref iid, 23, IntPtr.Zero, out o) != 0 || o == null) return -1f;
                    meter = (IAudioMeterInformation)o;
                }
                float pk;
                if (meter.GetPeakValue(out pk) != 0) { meter = null; return -1f; }
                return pk;
            } catch { meter = null; return -1f; }
        }
    }
}
"@ -ErrorAction Stop
    $script:AudioApi = $true
} catch { }

function Get-AudioPeak {
    if (-not $script:AudioApi) { return -1 }
    try { return [double][PetAudio.Meter]::Peak() } catch { return -1 }
}

# Laeuft Spotify gerade? Dann steht "Kuenstler - Titel" im Fenstertitel (bleibt lokal)
function Get-SpotifySong {
    try {
        $pr = Get-Process Spotify -ErrorAction Stop | Where-Object { $_.MainWindowTitle } | Select-Object -First 1
        if ($pr -and $pr.MainWindowTitle -notmatch '^Spotify') { return $pr.MainWindowTitle }
    } catch { }
    return ''
}

# ================================================================ Tanzen bei Musik
function Start-Dance {
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { return }
    $t = $Anim.T
    $Anim.Mode = 'dance'; $Anim.DanceT0 = $t; $Anim.DanceMove = -1; $Anim.NextNote = $t + 0.2; $Anim.DanceDirty = $true
    $Anim.NodUntil = 0
    Set-Legs 0; Set-Look 0
    if ($Bubble.Visibility -ne 'Visible' -and -not $Anim.Ask -and $t - $Anim.DanceGreetAt -gt 60) {
        $Anim.DanceGreetAt = $t
        if ($Anim.Song) { Show-Bubble "🎵 Oh, »$($Anim.Song)«! Da muss ich tanzen!" 4 }
        else {
            $l = @('🎵 Musik! Da muss ich tanzen!', 'Oh, ich mag das Lied! 🎶', '*wipp, wipp* 🎵', 'Party! 🎉🎶')
            Show-Bubble $l[$rand.Next($l.Count)] 3
        }
    }
}

function Reset-DancePose {
    $PetMove.X = 0; $PetMove.Y = 0; $PetScale.ScaleX = 1; $PetScale.ScaleY = 1
    if ($PetRot.Angle -ne 0) { $PetRot.Angle = 0 }
    $Anim.DanceDirty = $false
}

function Stop-Dance {
    $t = $Anim.T
    Reset-DancePose
    Set-Legs 0; Set-Look 0; Set-Mouth 'none'
    $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
    $State.Happy = [Math]::Min(100, $State.Happy + [Math]::Min(5, ($t - $Anim.DanceT0) / 20))
    if ($Bubble.Visibility -ne 'Visible' -and -not $Anim.Ask -and $t - $Anim.DanceT0 -gt 8 -and $rand.NextDouble() -lt 0.5) {
        $l = @('Oh, die Musik ist aus… 🥺', 'Das war ein guter Song! 🎶', '*schnauf* Tanzen macht müde! 😅')
        Show-Bubble $l[$rand.Next($l.Count)] 3
    }
}

function Update-Dance([double]$t, [double]$dt) {
    $u = $State.PixelSize
    $k = $t - $Anim.DanceT0
    $beat = 0.5                                       # 120 BPM
    $bp = $k / $beat
    $bi = [int][Math]::Floor($bp)
    $ph = $bp - $bi
    $amp = [Math]::Min(1.0, 0.55 + 2.0 * $Anim.MusicLoud)   # lautere Musik = wildere Moves
    # alle 4 s ein neuer Move, jede Minute ein paar Sekunden einfach nur viben
    $cyc = $k % 60
    if ($cyc -gt 46) { $move = 4 } else { $move = [int][Math]::Floor($cyc / 4) % 4 }
    if ($Anim.Tired) { $move = 4 }
    if ($move -ne $Anim.DanceMove) { $Anim.DanceMove = $move; Reset-DancePose; $Anim.DanceDirty = $true; Set-Legs 0 }
    switch ($move) {
        0 {
            # Wippen: auf jedem Beat hoch, unten kurz einfedern
            $b = [Math]::Sin($ph * [Math]::PI)
            $PetMove.Y = -$b * 0.9 * $u * $amp
            $sq = 1 - $b
            $PetScale.ScaleY = 1 - 0.08 * $sq * $amp; $PetScale.ScaleX = 1 + 0.06 * $sq * $amp
            if ($bi % 2 -eq 0) { Set-Arms 'up' } else { Set-Arms 'down' }
            Set-Look 0
        }
        1 {
            # Hueftschwung: hin und her mit Neigung, Arme schuetteln
            $s = [Math]::Sin($bp * [Math]::PI / 2)
            $PetMove.X = $s * 1.0 * $u * $amp
            $PetRot.Angle = $s * 9 * $amp
            $PetMove.Y = -[Math]::Abs([Math]::Sin($bp * [Math]::PI)) * 0.3 * $u
            if ($bi % 2 -eq 0) { Set-Arms 'type1' } else { Set-Arms 'type2' }
            if ($s -gt 0.2) { Set-Look 1 } elseif ($s -lt -0.2) { Set-Look -1 }
        }
        2 {
            # Tanzschritte: Beine abwechselnd, Arme hoch, Blick mit
            Set-Legs (1 + ($bi % 2)); Set-Arms 'up'
            $s = [Math]::Sin($bp * [Math]::PI / 4)
            $PetMove.X = $s * 1.3 * $u * $amp
            $PetMove.Y = -[Math]::Abs([Math]::Sin($ph * [Math]::PI)) * 0.4 * $u
            if ([Math]::Cos($bp * [Math]::PI / 4) -gt 0) { Set-Look 1 } else { Set-Look -1 }
        }
        3 {
            # Sprung mit Drehung auf jedem zweiten Beat
            $q = ($bp / 2) - [Math]::Floor($bp / 2)
            $PetMove.Y = -4 * $q * (1 - $q) * 2.2 * $u * $amp
            $cx = [Math]::Cos($q * 2 * [Math]::PI)
            if ([Math]::Abs($cx) -lt 0.12) { if ($cx -lt 0) { $cx = -0.12 } else { $cx = 0.12 } }
            $PetScale.ScaleX = $cx; $PetScale.ScaleY = 1
            if ($q -gt 0.1 -and $q -lt 0.9) { Set-Arms 'up' } else { Set-Arms 'down' }
            Set-Look 0
        }
        4 {
            # Viben: Augen zu, langsam mitnicken und leicht schunkeln
            $PetMove.Y = -[Math]::Abs([Math]::Sin($bp * [Math]::PI)) * 0.25 * $u
            $PetRot.Angle = [Math]::Sin($bp * [Math]::PI / 2) * 5
            $Anim.HappyUntil = $t + 0.1
            Set-Arms 'down'; Set-Look 0
        }
    }
    # mitsingen
    if ($move -eq 0 -or $move -eq 2) { if ($bi % 2 -eq 1) { Set-Mouth 'small' } else { Set-Mouth 'none' } } else { Set-Mouth 'none' }
    if ($move -ne 4 -and $bi % 4 -eq 3) { $Anim.HappyUntil = $t + 0.05 }
    # Musiknoten
    if ($t -ge $Anim.NextNote) {
        $Anim.NextNote = $t + 0.45 + $rand.NextDouble() * 0.6
        $notes = @('♪', '♫', '♬', '♩')
        $cols = @('#FFD97757', '#FF7C9CD6', '#FFB06AD9', '#FF3FA2DE', '#FFE25A7A', '#FF5FAE4E')
        Add-Particle $notes[$rand.Next($notes.Count)] $cols[$rand.Next($cols.Count)]
        # Noten steigen links und rechts neben ihm auf, nicht vor dem Gesicht
        $pt = $Anim.Particles[$Anim.Particles.Count - 1]
        $side = (-1, 1)[$rand.Next(2)]
        $pt.El.FontSize = [Math]::Max(13, 3.2 * $u)
        $pt.X = (8 + $side * (6.5 + $rand.NextDouble() * 2.5)) * $u - $pt.El.FontSize * 0.3
        $pt.Y = (0.5 + $rand.NextDouble() * 2) * $u
        $pt.Vx = $side * (8 + $rand.NextDouble() * 14)
        [Windows.Controls.Canvas]::SetLeft($pt.El, $pt.X); [Windows.Controls.Canvas]::SetTop($pt.El, $pt.Y)
    }
}

# ================================================================ Fragen an Claude weiterleiten
# Weg 1: Claude Code (wenn du dort angemeldet bist) - Weg 2: eigener API-Schluessel (verschluesselt gespeichert)
$ClaudeKeyPath = Join-Path $PetDir 'claude-key.dat'
$ClaudeModel = 'claude-opus-5-5'
$script:CliNeedsLogin = $false
$Anim.ChatLog = New-Object System.Collections.ArrayList
$Anim.ClaudeJob = $null
$Chat = @{ Win = $null }
try { Add-Type -AssemblyName System.Net.Http -ErrorAction Stop } catch { }

function Find-ClaudeCli {
    $cands = New-Object System.Collections.ArrayList
    $cmd = Get-Command claude.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { [void]$cands.Add($cmd.Source) }
    [void]$cands.Add((Join-Path $env:USERPROFILE '.local\bin\claude.exe'))
    # Claude Code, das mit der Claude-Desktop-App kommt (neueste Version)
    Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Claude-Data\*\claude-code\*\*\claude.exe') -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | ForEach-Object { [void]$cands.Add($_.FullName) }
    foreach ($x in $cands) { if ($x -and (Test-Path $x)) { return $x } }
    return $null
}

function Get-ClaudeKey {
    if (-not (Test-Path $ClaudeKeyPath)) { return $null }
    try {
        $sec = ([string](Get-Content $ClaudeKeyPath -Raw)).Trim() | ConvertTo-SecureString
        $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
    } catch { return $null }
}
function Save-ClaudeKey([string]$plain) {
    $plain = $plain.Trim()
    if (-not $plain) { return }
    ConvertTo-SecureString $plain -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -Path $ClaudeKeyPath -Encoding ASCII
}

function Get-ClaudeRouteText {
    if (Test-Path $ClaudeKeyPath) { return Tr '✅ Verbunden über deinen API-Schlüssel.' }
    $cli = Find-ClaudeCli
    if ($cli -and -not $script:CliNeedsLogin) { return Tr '✅ Nutzt Claude Code auf diesem PC (deine Claude-Anmeldung).' }
    if ($cli) { return Tr '⚠ Claude Code ist da, aber nicht angemeldet. Einmal anmelden oder unten einen API-Schlüssel eintragen.' }
    return Tr '⚠ Noch keine Verbindung. Claude Code installieren und anmelden, oder unten einen API-Schlüssel eintragen.'
}

function ConvertTo-CmdArg([string]$s) {
    if ($s -eq '') { return '""' }
    if ($s -notmatch '[\s"]') { return $s }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"'); $bs = 0
    foreach ($ch in $s.ToCharArray()) {
        if ($ch -eq '\') { $bs++; continue }
        if ($ch -eq '"') { [void]$sb.Append(('\' * ($bs * 2 + 1)) + '"'); $bs = 0; continue }
        [void]$sb.Append(('\' * $bs) + $ch); $bs = 0
    }
    [void]$sb.Append(('\' * ($bs * 2)) + '"')
    return $sb.ToString()
}

function Get-ClaudeSystemPrompt {
    $n = $State.Name; if (-not $n) { $n = 'das Pet' }
    return "Du bist Claude, ein KI-Assistent von Anthropic. Der Nutzer stellt dir Fragen über sein kleines Desktop-Haustier ($n, ein orangefarbenes Pixel-Wesen), das die Fragen an dich weiterleitet. Antworte hilfreich und ehrlich, in der Sprache der Frage, freundlich und eher kurz (meist 1–4 Sätze, bei Bedarf länger). Die Antwort erscheint in einer kleinen Sprechblase bzw. einem einfachen Chatfenster: keine Tabellen, keine Überschriften, höchstens einfache Aufzählungen." + $(if ($State.Lang -eq 'en') { ' The user prefers English: answer in English unless the question is clearly in another language.' } else { '' })
}

# Laufende Anfrage abfragen (wird vom Timer aufgerufen, blockiert nichts)
function Start-ClaudeAsk([string]$question) {
    $question = $question.Trim()
    if (-not $question) { return }
    if ($Anim.ClaudeJob) { Show-Bubble 'Ich warte noch auf Claudes Antwort… ⏳' 3; return }
    [void]$Anim.ChatLog.Add(@{ Role = 'user'; Text = $question })
    $key = Get-ClaudeKey
    $job = $null
    if ($key) { $job = Start-ClaudeApiJob $key $false }
    else {
        $cli = Find-ClaudeCli
        if ($cli) { $job = Start-ClaudeCliJob $cli }
    }
    if (-not $job) {
        $Anim.ChatLog.RemoveAt($Anim.ChatLog.Count - 1)
        Show-Bubble 'Ich kann Claude noch nicht erreichen. 🥺 Schau mal im Pet-Manager unter „Claude fragen“.' 7
        Update-ChatWindow
        return
    }
    $job.Q = $question; $job.T0 = $Anim.T
    $Anim.ClaudeJob = $job
    $Anim.ThinkDots = 0; $Anim.NextThinkDots = 0.0
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet -Instant }
    if ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk' -or $Anim.Mode -eq 'dance') {
        if ($Anim.Mode -eq 'dance') { Reset-DancePose }
        $Anim.Mode = 'think'; $Anim.ThinkT0 = $Anim.T; $Anim.NextThinkQ = $Anim.T + 0.5; $Anim.NextLook = $Anim.T + 0.8
        Set-Legs 0
    }
    Show-Bubble 'Moment, ich frag Claude… 🤔' 200
    Update-ChatWindow
}

function Get-ChatHistory([int]$maxMsgs) {
    # die letzten Nachrichten (ohne die gerade gestellte Frage), beginnend mit einer Nutzerfrage
    $hist = @($Anim.ChatLog | Select-Object -SkipLast 1 | Where-Object { $_.Role -ne 'info' })
    if ($hist.Count -gt $maxMsgs) { $hist = $hist[($hist.Count - $maxMsgs)..($hist.Count - 1)] }
    while ($hist.Count -gt 0 -and $hist[0].Role -ne 'user') { $hist = @($hist | Select-Object -Skip 1) }
    return , $hist
}

function Start-ClaudeCliJob([string]$cli) {
    try {
        $q = $Anim.ChatLog[$Anim.ChatLog.Count - 1].Text
        $hist = Get-ChatHistory 6
        $prompt = $q
        if ($hist.Count -gt 0) {
            $lines = foreach ($m in $hist) { if ($m.Role -eq 'user') { "Nutzer: $($m.Text)" } else { "Claude: $($m.Text)" } }
            $prompt = "Bisheriges Gespräch:`n" + ($lines -join "`n") + "`n`nNeue Frage: $q"
        }
        $wd = Join-Path $env:TEMP 'claudepet-chat'
        if (-not (Test-Path $wd)) { New-Item -ItemType Directory -Path $wd -Force | Out-Null }
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $cli
        $psi.Arguments = (@('-p', $prompt, '--tools', '', '--no-session-persistence', '--output-format', 'text', '--system-prompt', (Get-ClaudeSystemPrompt)) | ForEach-Object { ConvertTo-CmdArg $_ }) -join ' '
        $psi.WorkingDirectory = $wd
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.RedirectStandardInput = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
        $pr = [Diagnostics.Process]::Start($psi)
        $pr.StandardInput.Close()
        return @{ Kind = 'cli'; Proc = $pr; Out = $pr.StandardOutput.ReadToEndAsync(); Err = $pr.StandardError.ReadToEndAsync() }
    } catch { return $null }
}

function Start-ClaudeApiJob([string]$key, [bool]$noFallback) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if (-not $script:Http) { $script:Http = New-Object System.Net.Http.HttpClient; $script:Http.Timeout = [TimeSpan]::FromSeconds(150) }
        $msgs = New-Object System.Collections.ArrayList
        foreach ($m in (Get-ChatHistory 8)) { [void]$msgs.Add(@{ role = $m.Role; content = $m.Text }) }
        [void]$msgs.Add(@{ role = 'user'; content = $Anim.ChatLog[$Anim.ChatLog.Count - 1].Text })
        $body = [ordered]@{ model = $ClaudeModel; max_tokens = 4000; system = (Get-ClaudeSystemPrompt); messages = $msgs; output_config = @{ effort = 'low' } }
        if (-not $noFallback) { $body.fallbacks = 'default' }
        $json = $body | ConvertTo-Json -Depth 8 -Compress
        $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, 'https://api.anthropic.com/v1/messages')
        [void]$req.Headers.TryAddWithoutValidation('x-api-key', $key)
        [void]$req.Headers.TryAddWithoutValidation('anthropic-version', '2023-06-01')
        if (-not $noFallback) { [void]$req.Headers.TryAddWithoutValidation('anthropic-beta', 'server-side-fallback-2026-07-01') }
        $req.Content = New-Object System.Net.Http.StringContent($json, [Text.Encoding]::UTF8, 'application/json')
        return @{ Kind = 'api'; Send = $script:Http.SendAsync($req); Read = $null; Status = 0; NoFallback = $noFallback; Key = $key }
    } catch { return $null }
}

function Complete-ClaudeJob([string]$answer, [bool]$ok) {
    $job = $Anim.ClaudeJob
    $Anim.ClaudeJob = $null
    if ($Anim.Mode -eq 'think') { $Anim.Mode = 'idle'; $Anim.ModeUntil = $Anim.T + 4; $PetMove.X = 0; Set-Look 0 }
    $answer = ([string]$answer).Trim()
    if ($ok -and $answer) {
        [void]$Anim.ChatLog.Add(@{ Role = 'assistant'; Text = $answer })
        $State.Happy = [Math]::Min(100, $State.Happy + 2)
        if ($answer.Length -le 140) {
            Show-Bubble "💬 $answer" ([Math]::Max(5, [Math]::Min(14, 4 + $answer.Length / 15)))
        } else {
            Show-Bubble 'Claude hat geantwortet! 📜 Ich zeig dir alles im Chatfenster.' 5
            Show-ClaudeChat
        }
        $Anim.HappyUntil = $Anim.T + 0.6
    } else {
        if (-not $answer) { $answer = 'Claude hat gerade nicht geantwortet. Versuch es gleich nochmal.' }
        [void]$Anim.ChatLog.Add(@{ Role = 'info'; Text = $answer })
        Show-Bubble "🥺 $answer" 7
    }
    Update-ChatWindow
}

function Update-ClaudeJob {
    $job = $Anim.ClaudeJob
    if (-not $job) { return }
    $t = $Anim.T
    # "Ich frag Claude..." mit wanderndem Punkt-Animation
    if ($t -ge $Anim.NextThinkDots -and $Anim.Ask -eq $null -and $Bubble.Visibility -eq 'Visible' -and $BubbleText.Text -like ('*' + (Tr 'Moment, ich frag Claude') + '*')) {
        $Anim.NextThinkDots = $t + 0.45
        $Anim.ThinkDots = ($Anim.ThinkDots + 1) % 4
        $BubbleText.Text = (Tr 'Moment, ich frag Claude') + ('.' * $Anim.ThinkDots) + (' ' * (3 - $Anim.ThinkDots)) + ' 🤔'
    }
    if ($t - $job.T0 -gt 150) {
        if ($job.Kind -eq 'cli') { try { $job.Proc.Kill() } catch { } }
        Complete-ClaudeJob 'Claude hat zu lange gebraucht. Frag mich gleich nochmal!' $false
        return
    }
    if ($job.Kind -eq 'cli') {
        if (-not $job.Proc.HasExited -or -not $job.Out.IsCompleted -or -not $job.Err.IsCompleted) { return }
        $out = [string]$job.Out.Result; $err = [string]$job.Err.Result
        if ($job.Proc.ExitCode -eq 0 -and $out.Trim()) { Complete-ClaudeJob $out $true; return }
        if (($out + $err) -match 'Not logged in|/login|log in') {
            $script:CliNeedsLogin = $true
            $key = Get-ClaudeKey
            if ($key) { $nj = Start-ClaudeApiJob $key $false; if ($nj) { $nj.Q = $job.Q; $nj.T0 = $job.T0; $Anim.ClaudeJob = $nj; return } }
            Complete-ClaudeJob 'Claude Code ist noch nicht angemeldet. Im Pet-Manager unter „Claude fragen“ steht, wie du mich verbindest.' $false
            return
        }
        $msg = ($err + ' ' + $out).Trim(); if ($msg.Length -gt 160) { $msg = $msg.Substring(0, 160) + '…' }
        Complete-ClaudeJob "Das hat nicht geklappt: $msg" $false
        return
    }
    # API: erst die Antwort, dann den Text lesen
    if (-not $job.Read) {
        if (-not $job.Send.IsCompleted) { return }
        if ($job.Send.IsFaulted -or $job.Send.IsCanceled) { Complete-ClaudeJob 'Ich komme gerade nicht ins Internet. 📡' $false; return }
        $resp = $job.Send.Result
        $job.Status = [int]$resp.StatusCode
        $job.Read = $resp.Content.ReadAsStringAsync()
        return
    }
    if (-not $job.Read.IsCompleted) { return }
    $txt = [string]$job.Read.Result
    try { $j = $txt | ConvertFrom-Json } catch { $j = $null }
    if ($job.Status -ne 200) {
        $em = ''; if ($j -and $j.error) { $em = [string]$j.error.message }
        if ($job.Status -eq 400 -and -not $job.NoFallback -and $em -match 'fallback') {
            $nj = Start-ClaudeApiJob $job.Key $true
            if ($nj) { $nj.Q = $job.Q; $nj.T0 = $job.T0; $Anim.ClaudeJob = $nj; return }
        }
        switch ($job.Status) {
            401 { Complete-ClaudeJob 'Der API-Schlüssel stimmt nicht. Schau mal im Pet-Manager nach. 🔑' $false }
            403 { Complete-ClaudeJob 'Der API-Schlüssel darf das leider nicht. 🔑' $false }
            429 { Complete-ClaudeJob 'Zu viele Fragen auf einmal – kurz durchatmen und gleich nochmal! 😅' $false }
            529 { Complete-ClaudeJob 'Claude ist gerade sehr beschäftigt. Gleich nochmal probieren!' $false }
            default { Complete-ClaudeJob "Das hat nicht geklappt ($($job.Status)): $em" $false }
        }
        return
    }
    if ($j.stop_reason -eq 'refusal') { Complete-ClaudeJob 'Darauf möchte Claude lieber nicht antworten.' $false; return }
    $ans = (@($j.content) | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text }) -join "`n"
    Complete-ClaudeJob $ans $true
}

# Nachdenken: schaut hin und her, Hand am Kinn, Fragezeichen steigen auf
function Update-Think([double]$t) {
    $u = $State.PixelSize
    $k = $t - $Anim.ThinkT0
    $PetMove.X = [Math]::Sin($k * 1.6) * 0.3 * $u
    Set-Arms 'hold'; Set-Mouth 'none'
    if ($t -ge $Anim.NextLook) { $Anim.NextLook = $t + 1.1; if ($Anim.Look -ge 0) { Set-Look -1 } else { Set-Look 1 } }
    if ($t -ge $Anim.NextThinkQ) { $Anim.NextThinkQ = $t + 1.2 + $rand.NextDouble() * 0.6; Add-Particle '?' '#FF8A7AB8'
        $pt = $Anim.Particles[$Anim.Particles.Count - 1]
        $side = (-1, 1)[$rand.Next(2)]
        $pt.X = (8 + $side * (5.5 + $rand.NextDouble() * 1.5)) * $u; $pt.Y = (0.2 + $rand.NextDouble()) * $u; $pt.Vx = $side * 8
        [Windows.Controls.Canvas]::SetLeft($pt.El, $pt.X); [Windows.Controls.Canvas]::SetTop($pt.El, $pt.Y)
    }
    if (-not $Anim.ClaudeJob) { $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3; $PetMove.X = 0; Set-Look 0 }
}

# ---------------------------------------------------------------- Chatfenster
[xml]$chatXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Claude fragen" Width="440" Height="560" WindowStartupLocation="CenterScreen"
        Background="#FFFAF6F0" FontFamily="Segoe UI" FontSize="13">
  <Grid Margin="14">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock x:Name="CTitle" FontFamily="Consolas" FontWeight="Bold" FontSize="16" Foreground="#FFD97757" Margin="0,0,0,8"/>
    <Border Grid.Row="1" Background="White" BorderBrush="#FFEADBCF" BorderThickness="2" CornerRadius="12">
      <ScrollViewer x:Name="CScroll" VerticalScrollBarVisibility="Auto" Padding="8">
        <StackPanel x:Name="CList"/>
      </ScrollViewer>
    </Border>
    <TextBlock x:Name="CStatus" Grid.Row="2" Foreground="#FF8A6F5E" FontSize="12" Margin="2,6,0,6" TextWrapping="Wrap"/>
    <Grid Grid.Row="3">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBox x:Name="CInput" Padding="8,6" BorderBrush="#FFD97757" BorderThickness="2" TextWrapping="Wrap" MaxHeight="90" VerticalScrollBarVisibility="Auto"/>
      <Button x:Name="CSend" Grid.Column="1" Content="Fragen ➤" Margin="8,0,0,0" Padding="14,6" Background="#FFD97757" Foreground="White" BorderThickness="0" FontWeight="Bold" Cursor="Hand"/>
    </Grid>
  </Grid>
</Window>
"@

function Show-ClaudeChat {
    if (-not $Chat.Win) {
        $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $chatXaml))
        $Chat.Win = $w
        Register-UiTr $w; Set-UiTr
        foreach ($n in 'CTitle', 'CScroll', 'CList', 'CStatus', 'CInput', 'CSend') { $Chat[$n] = $w.FindName($n) }
        $Chat.CSend.add_Click({ $q = $Chat.CInput.Text; $Chat.CInput.Text = ''; Register-Interaction; Start-ClaudeAsk $q })
        $Chat.CInput.add_KeyDown({
            param($src, $e)
            if ($e.Key -eq 'Return' -and -not ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Shift)) {
                $e.Handled = $true; $q = $Chat.CInput.Text; $Chat.CInput.Text = ''; Register-Interaction; Start-ClaudeAsk $q
            }
        })
        $w.add_Closing({ param($src, $e) if (-not $Anim.Quitting) { $e.Cancel = $true; $Chat.Win.Hide() } })
    }
    Update-ChatWindow
    $Chat.Win.Show(); $Chat.Win.Activate() | Out-Null
    $Chat.CInput.Focus() | Out-Null
}

function Update-ChatWindow {
    if (-not $Chat.Win) { return }
    $n = $State.Name; if (-not $n) { $n = 'Dein Pet' }
    $Chat.Win.Title = Tr "$n fragt Claude"
    $Chat.CTitle.Text = Tr "💬 $n fragt Claude"
    $Chat.CList.Children.Clear()
    if ($Anim.ChatLog.Count -eq 0) {
        $tb = New-Object Windows.Controls.TextBlock
        $tb.Text = Tr "Stell eine Frage – $n leitet sie an Claude weiter und bringt dir die Antwort. ✨"
        $tb.TextWrapping = 'Wrap'; $tb.Foreground = New-Brush '#FF8A6F5E'; $tb.Margin = New-Object Windows.Thickness(4)
        [void]$Chat.CList.Children.Add($tb)
    }
    $items = @($Anim.ChatLog)
    if ($Anim.ClaudeJob) { $items += @{ Role = 'wait'; Text = 'Claude denkt nach…' } }
    foreach ($m in $items) {
        $b = New-Object Windows.Controls.Border
        $b.CornerRadius = New-Object Windows.CornerRadius(14)
        $b.Padding = New-Object Windows.Thickness(11, 7, 11, 8)
        $b.Margin = New-Object Windows.Thickness(0, 4, 0, 4)
        $b.MaxWidth = 320
        $tx = New-Object Windows.Controls.TextBox
        $tx.Text = $(if ($m.Role -eq 'info' -or $m.Role -eq 'wait') { Tr $m.Text } else { $m.Text }); $tx.IsReadOnly = $true; $tx.TextWrapping = 'Wrap'
        $tx.BorderThickness = New-Object Windows.Thickness(0); $tx.Background = [Windows.Media.Brushes]::Transparent
        switch ($m.Role) {
            'user'      { $b.HorizontalAlignment = 'Right'; $b.Background = New-Brush '#FFD97757'; $tx.Foreground = [Windows.Media.Brushes]::White }
            'assistant' { $b.HorizontalAlignment = 'Left'; $b.Background = New-Brush '#FFF6EEE6'; $tx.Foreground = New-Brush '#FF3B2A20' }
            default     { $b.HorizontalAlignment = 'Left'; $b.Background = New-Brush '#FFFFF4D6'; $tx.Foreground = New-Brush '#FF8A6F5E'; $tx.FontStyle = [Windows.FontStyles]::Italic }
        }
        $b.Child = $tx
        [void]$Chat.CList.Children.Add($b)
    }
    $Chat.CStatus.Text = Get-ClaudeRouteText
    $Chat.CSend.IsEnabled = -not $Anim.ClaudeJob
    $Chat.CScroll.ScrollToEnd()
}

function Get-UserIdleMs {
    if (-not $script:IdleApi) { return -1 }
    try { return [PetNative.Idle]::IdleMs() } catch { return -1 }
}

function Start-Work {
    $t = $Anim.T
    $Anim.Mode = 'work'; $Anim.WorkPhase = 'open'; $Anim.WorkT0 = $t
    $Anim.WorkUntil = $t + 45 + $rand.NextDouble() * 75
    Set-Legs 0; Set-Look 0; $PetMove.Y = 0
    $Anim.LidScale.ScaleY = 0
    $Anim.Laptop.Visibility = 'Visible'
    if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.5) {
        $l = @('Du arbeitest? Dann arbeite ich mit! 💻', 'Ich tippe auch mal was… 💻', 'Team-Work! ⌨️', 'Ich schreib schnell ein bisschen Code… ✨')
        Show-Bubble $l[$rand.Next($l.Count)] 3.5
    }
}

function Update-Work([double]$t, [double]$dt) {
    $k = $t - $Anim.WorkT0
    $u = $State.PixelSize
    switch ($Anim.WorkPhase) {
        'open' {
            # holt den Laptop raus und klappt ihn auf
            $Anim.LidScale.ScaleY = Get-Smooth ([Math]::Min(1, $k / 0.4))
            Set-Arms 'hold'
            if ($k -ge 0.45) { $Anim.WorkPhase = 'type'; $Anim.WorkT0 = $t }
        }
        'type' {
            # tippt im Wechsel, macht ab und zu Denkpausen
            $pause = ([int][Math]::Floor($k / 2.2) % 4) -eq 3
            if ($pause) {
                Set-Arms 'hold'
                if ([int][Math]::Floor($k * 1.2) % 2 -eq 0) { Set-Look 1 } else { Set-Look 0 }
            } else {
                Set-Look 0
                if ([int][Math]::Floor($t * 9) % 2 -eq 0) { Set-Arms 'type1' } else { Set-Arms 'type2' }
                if ($t -ge $Anim.NextCode) {
                    $Anim.NextCode = $t + 1.2 + $rand.NextDouble() * 1.5
                    $codes = @('{ }', '</>', ';', '01', '( )', '#', '=>', '✓')
                    Add-Particle $codes[$rand.Next($codes.Count)] '#FF5B8DB8'
                }
            }
            $Anim.Glow.Opacity = 0.55 + 0.45 * [Math]::Abs([Math]::Sin($t * 3.1))
            if ($t -ge $Anim.WorkUntil -or $Anim.WorkScore -le 1) { $Anim.WorkPhase = 'close'; $Anim.WorkT0 = $t; Set-Look 0 }
        }
        'close' {
            # Laptop zu, kurz strecken
            $Anim.LidScale.ScaleY = 1 - (Get-Smooth ([Math]::Min(1, $k / 0.35)))
            Set-Arms 'hold'
            if ($k -ge 0.4) {
                $Anim.Laptop.Visibility = 'Collapsed'
                $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3
                $Anim.WorkCool = $t + 120 + $rand.NextDouble() * 180
                $Anim.ArmsUpUntil = $t + 0.9
                if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.4) {
                    $l = @('Puh, genug getippt! 🙆', 'Commit & Pause! ☕', 'Fertig für jetzt! ✨')
                    Show-Bubble $l[$rand.Next($l.Count)] 3
                }
            }
        }
    }
}

# ================================================================ Muedigkeit (auch mal tagsueber, im Stehen einnicken)
function Start-Drowsy {
    $t = $Anim.T
    $Anim.DrowsyUntil = $t + 60 + $rand.NextDouble() * 90
    $Anim.NextNod = $t + 4 + $rand.NextDouble() * 4
    if ($Bubble.Visibility -ne 'Visible') {
        $l = @('Hmm… ich bin auf einmal sooo müde… 😪', '*gääähn* … nur kurz die Augen ausruhen…', 'Warum ist es so gemütlich hier… 😴')
        Show-Bubble $l[$rand.Next($l.Count)] 4
    }
}

function Update-Nodding([double]$t) {
    # waehrend er muede ist: nickt im Stehen weg, wackelt, z's steigen auf, schreckt hoch
    $u = $State.PixelSize
    if ($Anim.NodUntil -gt $t) {
        $left = $Anim.NodUntil - $t
        $PetScale.ScaleY = 0.97 + 0.015 * [Math]::Sin($t * 2.2)            # langsames Atmen
        $PetScale.ScaleX = 1
        $PetMove.X = [Math]::Sin($t * 1.4) * 0.25 * $u                       # leichtes Schwanken
        if ($t -ge $Anim.NextCode) { $Anim.NextCode = $t + 0.9; Add-Particle 'z' '#FF8FA3C8' }
        Set-Mouth 'small'
        if ($left -lt 0.05) {
            # aufgeschreckt!
            $PetScale.ScaleY = 1; $PetMove.X = 0
            $Anim.ArmsUpUntil = $t + 0.5
            $Anim.Mode = 'land'; $Anim.LandStart = $t
            if ($Anim.NodDeep -and $Bubble.Visibility -ne 'Visible') {
                $l = @('Huch! Ich hab NICHT geschlafen! 😳', 'W-was? Ich war wach! 👀', '*schreck* … ich hab nur nachgedacht!')
                Show-Bubble $l[$rand.Next($l.Count)] 3
            }
            $Anim.NodUntil = 0
        }
        $Anim.Nodding = $true
        return
    }
    $Anim.Nodding = $false
    if ($Anim.DrowsyUntil -gt $t -and $t -ge $Anim.NextNod) {
        $Anim.NodDeep = $rand.NextDouble() -lt 0.45
        $dur = 1.6 + $rand.NextDouble() * 1.2
        if ($Anim.NodDeep) { $dur = 5 + $rand.NextDouble() * 5 }                # richtig im Stehen eingeschlafen
        $Anim.NodUntil = $t + $dur
        $Anim.NextNod = $t + $dur + 6 + $rand.NextDouble() * 8
        $Anim.NextCode = $t + 0.6
    }
}

# ================================================================ Animation
function Update-Pet {
    $now = $clock.Elapsed.TotalSeconds
    $dt = [Math]::Min(0.1, $now - $Anim.Last)
    $Anim.Last = $now
    $Anim.T = $now
    $t = $now
    $u = $State.PixelSize
    $Anim.Tired = (($Anim.Phase -eq 'morning') -or ($Anim.DrowsyUntil -gt $t)) -and [datetime]::Now -gt $Anim.CaffeineUntil

    # Rosa Baeckchen nach dem Streicheln
    $blush = $Anim.BlushUntil -gt $t
    if ($Anim.Blush -ne $blush) { $Anim.Blush = $blush; Update-Face }

    # Arbeitest du gerade am PC? (alle 2 s nachsehen, wann die letzte Eingabe war)
    if ($t -ge $Anim.NextActCheck) {
        $Anim.NextActCheck = $t + 2
        $idleMs = Get-UserIdleMs
        if ($idleMs -ge 0) {
            if ($idleMs -lt 2500) { $Anim.WorkScore = [Math]::Min(12, $Anim.WorkScore + 1) }
            else { $Anim.WorkScore = [Math]::Max(0, $Anim.WorkScore - 0.75) }
        }
    }
    # Aufraeumen, falls ein Modus unterbrochen wurde (z.B. Ziehen, Fuettern, Bett)
    if ($Anim.Mode -ne 'work' -and $Anim.Laptop -and $Anim.Laptop.Visibility -eq 'Visible') { $Anim.Laptop.Visibility = 'Collapsed' }
    if ($Anim.Mode -ne 'eat' -and $Anim.FoodCv -and $Anim.FoodCv.Visibility -eq 'Visible') { $Anim.FoodCv.Visibility = 'Collapsed' }
    if ($Anim.Mode -ne 'edge' -and $Anim.Mode -ne 'dance' -and $PetRot.Angle -ne 0) { $PetRot.Angle = 0; Limit-PetPosition }
    if ($Anim.Mode -ne 'dance' -and $Anim.DanceDirty) { Reset-DancePose }
    # Laeuft Musik? (Pegel alle 0,1 s; erst nach ein paar Sekunden Ton gilt es als Musik, kurze Pling-Toene zaehlen nicht)
    if ($t -ge $Anim.NextAudio) {
        $Anim.NextAudio = $t + 0.1
        $pk = Get-AudioPeak
        if ($pk -ge 0) {
            $on = 0.0; if ($pk -gt 0.01) { $on = 1.0 }
            $Anim.MusicLevel += ($on - $Anim.MusicLevel) * 0.04
            $Anim.MusicLoud += ($pk - $Anim.MusicLoud) * 0.25
            if (-not $Anim.MusicOn -and $Anim.MusicLevel -gt 0.75) { $Anim.MusicOn = $true }
            elseif ($Anim.MusicOn -and $Anim.MusicLevel -lt 0.25) { $Anim.MusicOn = $false }
        }
    }
    if ($t -ge $Anim.NextSongCheck) {
        $Anim.NextSongCheck = $t + 4
        $song = Get-SpotifySong
        if ($song -and $song -ne $Anim.Song -and $Anim.Mode -eq 'dance' -and $Bubble.Visibility -ne 'Visible' -and -not $Anim.Ask -and $rand.NextDouble() -lt 0.6) {
            Show-Bubble "🎶 »$song« – guter Song!" 3.5
        }
        $Anim.Song = $song
    }
    if ($State.Dance -and $Anim.MusicOn -and ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk') -and -not $Anim.Hidden) { Start-Dance }
    if ($Anim.Mode -ne 'edge' -and $Anim.SwingCv -and $Anim.SwingCv.Visibility -eq 'Visible') { $Anim.SwingCv.Visibility = 'Collapsed'; $PetMove.X = 0; $PetMove.Y = 0 }
    if ($Anim.Mode -ne 'hug' -and $Anim.TeddyCv -and $Anim.TeddyCv.Visibility -eq 'Visible') { $Anim.TeddyCv.Visibility = 'Collapsed'; $PetMove.X = 0 }
    if ($Anim.Mode -ne 'snow' -and $Anim.SnowCv -and $Anim.SnowCv.Visibility -eq 'Visible') { $Anim.SnowCv.Visibility = 'Collapsed'; $PetMove.X = 0; $PetScale.ScaleX = 1; $PetScale.ScaleY = 1 }
    if ($Anim.Mode -ne 'pool' -and $Anim.PoolFront -and $Anim.PoolFront.Visibility -eq 'Visible') { $Anim.PoolFront.Visibility = 'Collapsed'; $Anim.PoolBack.Visibility = 'Collapsed'; $PetMove.Y = 0 }
    if ($Anim.Mode -ne 'hop' -and $Anim.PropCv -and $Anim.PropCv.Visibility -eq 'Visible') {
        $Anim.PropCv.Opacity -= 2 * $dt
        if ($Anim.PropCv.Opacity -le 0) { $Anim.PropCv.Visibility = 'Collapsed' }
    }
    # Jahreszeit (alle 2 s) und Regenschirm
    if ($t -ge $Anim.NextSeasonCheck) {
        $Anim.NextSeasonCheck = $t + 2
        $sn = Get-Season
        if ($Anim.SeasonNow -ne $sn) { $Anim.SeasonNow = $sn; Update-Face }
    }
    $umb = $Anim.SeasonNow -eq 'rain' -and $Anim.Mode -match '^(idle|walk|hop|land)$'
    if ($Anim.Umbrella -ne $umb) { $Anim.Umbrella = $umb; Update-Face }
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'land' -and $Anim.NodUntil -gt 0) { $Anim.NodUntil = 0; $PetMove.X = 0 }

    if (-not $Anim.Started -and $t -gt 1.2) {
        $Anim.Started = $true
        if (-not $State.Name) {
            Request-Answer 'Hi! 👋 Ich bin dein neues Claude-Pet. Wie willst du mich nennen?' 'name'
        } elseif ($State.Hunger -lt 30) {
            Show-Bubble "Da bist du ja! $($State.Name) hat Huuunger… 🥺" 6
        } else {
            switch ($Anim.Phase) {
                'morning' { Show-Bubble "*gähn*… Guten Morgen! $($State.Name) ist noch ganz verschlafen. ☀️" 5 }
                'evening' { Show-Bubble "Guten Abend! $($State.Name) hat schon die Kuscheldecke an. ✨" 5 }
                'night'   { Show-Bubble "Psst… $($State.Name) wollte eigentlich gerade schlafen gehen. 🌙" 5; $Anim.SleepAt = $t + 8 }
                default   { Show-Bubble "Hey, $($State.Name) ist wieder da! 👋" 4 }
            }
        }
    }

    if ($Anim.SleepAt -gt 0 -and $t -ge $Anim.SleepAt -and ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk') -and -not $Anim.Ask) {
        Start-PetSleep
    }

    switch ($Anim.Mode) {
        'idle' {
            Set-Legs 0
            $PetMove.Y = 0
            Update-Nodding $t
            if ($Anim.Nodding) { break }
            if ($t -ge $Anim.NextLook) {
                if ($Anim.Look -eq 0) { Set-Look ((-1, 1)[$rand.Next(2)]); $Anim.NextLook = $t + 0.8 + $rand.NextDouble() }
                else { Set-Look 0; $Anim.NextLook = $t + 3 + $rand.NextDouble() * 6 }
            }
            if ($Anim.Tired -and $t -ge $Anim.NextYawn) {
                $Anim.YawnUntil = $t + 1.6
                $Anim.NextYawn = $t + 25 + $rand.NextDouble() * 50
                if ($Bubble.Visibility -ne 'Visible' -and $rand.NextDouble() -lt 0.4) { Show-Bubble '*gäääähn*' 2 }
            }
            if ($t -ge $Anim.ModeUntil) {
                $canWork = $Anim.WorkScore -ge 6 -and $t -ge $Anim.WorkCool -and -not $Anim.Ask -and $Anim.Phase -ne 'night' -and -not $Anim.Tired
                $hugChance = 0.07; if ($State.Happy -lt 40 -or $Anim.Phase -eq 'evening') { $hugChance = 0.15 }
                if ($canWork -and $rand.NextDouble() -lt 0.6) { Start-Work }
                elseif ($rand.NextDouble() -lt $hugChance) { Start-Hug }
                elseif (-not $Anim.Tired -and $Anim.Phase -ne 'night' -and $Anim.SeasonNow -match '^(winter|summer)$' -and $rand.NextDouble() -lt 0.1) { Start-Outdoor }
                elseif (-not $Anim.Tired -and $Anim.Phase -ne 'night' -and $rand.NextDouble() -lt (0.1 + 0.12 * [int]($State.Happy -gt 70))) { Start-Hop }
                elseif (-not $Anim.Tired -and $Anim.Phase -ne 'night' -and (Test-OnFloor) -and $rand.NextDouble() -lt 0.07) { Start-EdgeWalk }
                else { Select-NextMode }
            }
        }
        'work' { Update-Work $t $dt }
        'hug'  { Update-Hug $t }
        'hop'  { Update-Hop $t $dt }
        'edge' { Update-Edge $t $dt }
        'snow' { Update-Snow $t $dt }
        'think' { Update-Think $t }
        'dance' { if (-not $Anim.MusicOn -or -not $State.Dance) { Stop-Dance } else { Update-Dance $t $dt } }
        'pool' { Update-Pool $t $dt }
        'walk' {
            $speed = 36; if ($Anim.Tired) { $speed = 18 }
            $x = $win.Left + $Anim.Dir * $speed * $dt
            $minL = Get-MinLeft; $maxL = Get-MaxLeft
            if ($null -ne $Anim.HomeX) {
                $minL = [Math]::Max($minL, $Anim.HomeX - 90); $maxL = [Math]::Min($maxL, $Anim.HomeX + 90)
            }
            if ($x -lt $minL) { $x = $minL; $Anim.Dir = 1 } elseif ($x -gt $maxL) { $x = $maxL; $Anim.Dir = -1 }
            $win.Left = $x
            Set-Look $Anim.Dir
            $rate = 7; if ($Anim.Tired) { $rate = 4 }
            $frame = 1 + ([int][Math]::Floor($t * $rate) % 2)
            Set-Legs $frame
            if ($t -ge $Anim.ModeUntil) {
                Set-Legs 0; Set-Look 0
                $Anim.Mode = 'idle'
                $Anim.ModeUntil = $t + 4 + $rand.NextDouble() * 8
            }
        }
        'sleep' {
            if ($Anim.BedPhase -eq 'in') {
                # Bett blendet ein, er huepft im Bogen rein, Decke wird hochgezogen
                $k = [Math]::Min(1, ($t - $Anim.BedT0) / 1.0)
                $op = [Math]::Min(1, $k * 3)
                $Anim.BedBack.Opacity = $op; $Anim.BedFront.Opacity = $op
                $e = Get-Smooth (($k - 0.2) / 0.5)
                $hop = [Math]::Sin([Math]::PI * [Math]::Max(0, [Math]::Min(1, ($k - 0.2) / 0.5))) * 1.6 * $u
                [Windows.Controls.Canvas]::SetTop($PetCanvas, $u + 0.5 * $u * $e - $hop)
                $Anim.BedScale.ScaleY = 0.3 + 0.7 * (Get-Smooth (($k - 0.55) / 0.35))
                if ($k -ge 0.2 -and $k -lt 0.7) { $Anim.ArmsUpUntil = $t + 0.1 }
                if ($k -ge 0.75 -and -not $Anim.Cap) { $Anim.Cap = $true; $Anim.EyesShut = $true; Update-Face }
                if ($k -ge 1) { $Anim.BedPhase = 'sleep' }
            } else {
                # ruhiges Atmen: Decke hebt und senkt sich, Kopf geht leicht mit
                $b = ([Math]::Sin($t * 1.7) + 1) / 2
                $Anim.BedScale.ScaleY = 1 + 0.06 * $b
                $PetMove.Y = -[Math]::Round($b * 0.35 * $u)
                for ($i = 0; $i -lt $Anim.Zs.Count; $i++) {
                    $z = $Anim.Zs[$i]
                    $ph = (($t * 0.35) + $i / 3.0) % 1.0
                    $z.Visibility = 'Visible'
                    $z.FontSize = (1.4 + $ph * 1.8) * $u
                    [Windows.Controls.Canvas]::SetLeft($z, 12 * $u + $ph * 3 * $u + [Math]::Sin($ph * 6) * 0.5 * $u)
                    [Windows.Controls.Canvas]::SetTop($z, 2 * $u - $ph * 6 * $u)
                    if ($ph -lt 0.15) { $z.Opacity = $ph / 0.15 } else { $z.Opacity = 1 - ($ph - 0.15) / 0.85 }
                }
            }
        }
        'wake' {
            # Decke runter, raushuepfen, Bett blendet aus
            $k = [Math]::Min(1, ($t - $Anim.BedT0) / 0.8)
            $Anim.BedScale.ScaleY = 1 - 0.7 * (Get-Smooth ($k / 0.35))
            $e = Get-Smooth (($k - 0.15) / 0.5)
            $hop = [Math]::Sin([Math]::PI * [Math]::Max(0, [Math]::Min(1, ($k - 0.15) / 0.5))) * 1.6 * $u
            [Windows.Controls.Canvas]::SetTop($PetCanvas, 1.5 * $u - 0.5 * $u * $e - $hop)
            $PetMove.Y = 0
            $op = 1 - (Get-Smooth (($k - 0.45) / 0.55))
            $Anim.BedBack.Opacity = $op; $Anim.BedFront.Opacity = $op
            if ($k -lt 0.6) { $Anim.ArmsUpUntil = $t + 0.1 }
            if ($k -ge 1) { $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3; Update-Bed }
        }
        'fall' {
            $Anim.Vy += 2200 * $dt
            $y = $win.Top + $Anim.Vy * $dt
            $floor = Get-Floor
            if ($y -ge $floor) { $y = $floor; $Anim.Vy = 0; $Anim.Mode = 'land'; $Anim.LandStart = $t }
            $win.Top = $y
            $PetScale.ScaleY = 1.08; $PetScale.ScaleX = 0.94
        }
        'land' {
            $p = [Math]::Min(1, ($t - $Anim.LandStart) / 0.3)
            $PetScale.ScaleY = 0.75 + 0.25 * $p
            $PetScale.ScaleX = 1.2 - 0.2 * $p
            if ($p -ge 1) { $PetScale.ScaleY = 1; $PetScale.ScaleX = 1; $Anim.Mode = 'idle'; $Anim.ModeUntil = $t + 3 }
        }
        'eat' { Update-Eating $t $dt }
    }

    # Augen
    $base = 'open'
    if (($Anim.Mode -eq 'sleep' -and $Anim.EyesShut) -or $Anim.YawnUntil -gt $t) { $base = 'closed' }
    elseif ($Anim.NodUntil -gt $t) { $base = 'closed' }
    elseif ($Anim.Mode -eq 'eat' -and $Anim.EatPhase -eq 'buzz') { $base = 'wide' }
    elseif ($Anim.Tired) { $base = 'tired' }
    elseif ($Anim.Mode -eq 'work' -and $Anim.WorkPhase -eq 'type' -and $Anim.Arms -ne 'hold') { $base = 'down' }
    elseif ($State.Hunger -lt 30 -or $State.Happy -lt 25) { $base = 'sad' }
    $eyes = $base
    if ($base -ne 'closed') {
        if ($Anim.HappyUntil -gt $t -or $Anim.BlinkEnd -gt $t) { $eyes = 'closed' }
        elseif ($t -ge $Anim.NextBlink) {
            $Anim.BlinkEnd = $t + 0.13
            $Anim.NextBlink = $t + 2.5 + $rand.NextDouble() * 4
            if ($Anim.Tired) { $Anim.BlinkEnd = $t + 0.4; $Anim.NextBlink = $t + 1.5 + $rand.NextDouble() * 2 }
            $eyes = 'closed'
        }
    }
    Set-Eyes $eyes

    # Mund & Arme
    if ($Anim.Mode -notmatch '^(eat|snow|pool|dance|think)$') {
        if ($Anim.YawnUntil -gt $t -or $Anim.Mode -eq 'fall') { Set-Mouth 'open' } else { Set-Mouth 'none' }
    }
    if ($Anim.Mode -eq 'eat') { Set-Arms $Anim.EatArms }
    elseif ($Anim.Mode -eq 'work') { }   # Update-Work setzt die Arme selbst
    elseif ($Anim.Mode -eq 'hug') { Set-Arms 'hold' }
    elseif ($Anim.Mode -eq 'hop') { }   # Update-Hop setzt die Arme selbst
    elseif ($Anim.Mode -eq 'snow' -or $Anim.Mode -eq 'pool' -or $Anim.Mode -eq 'dance' -or $Anim.Mode -eq 'think') { }
    elseif ($Anim.ArmsUpUntil -gt $t -or $Anim.HappyUntil -gt $t -or $Anim.YawnUntil -gt $t -or $Anim.Mode -eq 'fall') { Set-Arms 'up' } else { Set-Arms 'down' }
    Update-Bits $dt
    Update-Weather $t
    Update-ClaudeJob

    # Herzchen
    for ($i = $Anim.Particles.Count - 1; $i -ge 0; $i--) {
        $pt = $Anim.Particles[$i]
        $pt.Life -= $dt; $pt.Y -= 40 * $dt; $pt.X += $pt.Vx * $dt
        [Windows.Controls.Canvas]::SetTop($pt.El, $pt.Y); [Windows.Controls.Canvas]::SetLeft($pt.El, $pt.X)
        $pt.El.Opacity = [Math]::Max(0, $pt.Life / 1.3)
        if ($pt.Life -le 0) { $Stage.Children.Remove($pt.El); $Anim.Particles.RemoveAt($i) }
    }

    # Sprechblase
    if ($Bubble.Visibility -eq 'Visible') { Update-BubblePos }
    if ($Anim.BubbleUntil -gt 0 -and $t -ge $Anim.BubbleUntil) {
        if ($Anim.Ask) { $Anim.Ask = $null; Show-Bubble 'Okay, vielleicht ein andermal. 🙂' 3 }
        else { Hide-Bubble }
    }
}

# ================================================================ "Leben" (jede Minute)
function Update-Life {
    $State.Hunger = [Math]::Max(0, $State.Hunger - 1.3)
    $decay = 0.25; if ($State.Hunger -lt 30) { $decay = 1.0 }
    $State.Happy = [Math]::Max(0, [Math]::Min(100, $State.Happy - $decay))
    Save-PetState
    Update-Phase
    if ($Anim.Hidden) { return }

    $now = Get-Date
    $idleMin = ($now - $Anim.LastInteract).TotalMinutes
    if ($Anim.Mode -eq 'sleep') {
        if ($State.Hunger -lt 20) { Stop-PetSleep -Quiet; Show-Bubble 'Ich bin vor Hunger aufgewacht… 🥺' 6 }
        return
    }
    if ($Anim.Ask -or $Anim.ClaudeJob -or $Anim.Mode -match '^(eat|drag|wake|work|edge|snow|pool|dance|think)$') { return }

    # Manchmal wird er einfach so muede (nicht nachts, nicht mit Kaffee intus)
    if ($Anim.Phase -ne 'night' -and $Anim.DrowsyUntil -lt $Anim.T -and [datetime]::Now -gt $Anim.CaffeineUntil -and
        ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk') -and $rand.NextDouble() -lt 0.07) {
        Start-Drowsy
        return
    }

    $sleepAfter = 12
    if ($Anim.Phase -eq 'night') { $sleepAfter = 2 } elseif ($Anim.Phase -eq 'evening') { $sleepAfter = 8 }

    if ($State.Hunger -lt 25 -and $rand.NextDouble() -lt 0.4) {
        $h = @('Mein Bauch grummelt… 🥺 (Rechtsklick → Füttern)', 'Hast du vielleicht einen Keks für mich? 🍪', 'Huuuunger…')
        Show-Bubble $h[$rand.Next($h.Count)] 6
    } elseif ($Anim.Phase -ne 'night' -and $now -ge $Anim.NextQuestion) {
        Invoke-Question
        $Anim.NextQuestion = Get-NextQuestionTime
    } elseif ($now -ge $Anim.NextChatter) {
        Invoke-Chatter
        $Anim.NextChatter = $now.AddMinutes(4 + $rand.Next(6))
    } elseif ($idleMin -gt $sleepAfter -and $Bubble.Visibility -ne 'Visible') {
        Start-PetSleep
    }
}

# ================================================================ Pet-Manager
[xml]$mgrXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Claude Pet – Manager" Width="460" Height="720" WindowStartupLocation="CenterScreen"
        Background="#FFFAF6F0" ResizeMode="CanMinimize" FontFamily="Segoe UI" FontSize="13">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Background" Value="#FFD97757"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Margin" Value="0,0,6,6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" Padding="11,6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#FFF0E2D6"/>
      <Setter Property="Foreground" Value="#FF5A3E30"/>
    </Style>
    <Style x:Key="H" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="Consolas"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="#FFD97757"/>
      <Setter Property="Margin" Value="0,18,0,8"/>
    </Style>
    <Style TargetType="ProgressBar">
      <Setter Property="Height" Value="14"/>
      <Setter Property="Maximum" Value="100"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid>
              <Border Background="#FFEADBCF"/>
              <Border x:Name="PART_Track"/>
              <Border x:Name="PART_Indicator" HorizontalAlignment="Left" Background="{TemplateBinding Foreground}"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <ScrollViewer VerticalScrollBarVisibility="Auto">
    <StackPanel Margin="22,18,22,22">
      <Border Background="#FFF3E6DA" Padding="16" BorderBrush="#FFD97757" BorderThickness="0,0,0,3">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <Canvas x:Name="MPreview" Width="96" Height="64" Margin="0,34,0,0" VerticalAlignment="Center"/>
          <StackPanel Grid.Column="1" Margin="18,0,0,0" VerticalAlignment="Center">
            <TextBlock x:Name="MTitle" FontFamily="Consolas" FontSize="22" FontWeight="Bold" Foreground="#FF3B2A20"/>
            <TextBlock x:Name="MMood" Foreground="#FF8A6F5E" Margin="0,2,0,0" TextWrapping="Wrap"/>
            <TextBlock x:Name="MAge" Foreground="#FFAA9080" FontSize="12" Margin="0,2,0,0"/>
          </StackPanel>
        </Grid>
      </Border>

      <TextBlock Style="{StaticResource H}" Text="// STATUS"/>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="60"/><ColumnDefinition Width="*"/><ColumnDefinition Width="44"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition/><RowDefinition/></Grid.RowDefinitions>
        <TextBlock Text="Satt" VerticalAlignment="Center"/>
        <ProgressBar x:Name="MHunger" Grid.Column="1" Foreground="#FFD97757"/>
        <TextBlock x:Name="MHungerT" Grid.Column="2" HorizontalAlignment="Right" VerticalAlignment="Center" FontFamily="Consolas"/>
        <TextBlock Grid.Row="1" Text="Laune" VerticalAlignment="Center" Margin="0,8,0,0"/>
        <ProgressBar x:Name="MHappy" Grid.Row="1" Grid.Column="1" Foreground="#FFE2A23B" Margin="0,8,0,0"/>
        <TextBlock x:Name="MHappyT" Grid.Row="1" Grid.Column="2" HorizontalAlignment="Right" VerticalAlignment="Center" FontFamily="Consolas" Margin="0,8,0,0"/>
      </Grid>
      <TextBlock x:Name="MCounts" Foreground="#FF8A6F5E" FontSize="12" Margin="0,8,0,0"/>

      <TextBlock Style="{StaticResource H}" Text="// NAME"/>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <TextBox x:Name="MName" Padding="5,4" BorderBrush="#FFD97757" BorderThickness="2" Margin="0,0,6,6" MaxLength="24"/>
        <Button x:Name="MNameSave" Grid.Column="1" Content="Umbenennen"/>
      </Grid>

      <TextBlock Style="{StaticResource H}" Text="// FÜTTERN"/>
      <WrapPanel x:Name="MFoods"/>

      <TextBlock Style="{StaticResource H}" Text="// AKTIONEN"/>
      <WrapPanel>
        <Button x:Name="MPet" Content="♥ Streicheln"/>
        <Button x:Name="MAsk" Content="❓ Frag mich was"/>
        <Button x:Name="MSleep" Content="☾ Ins Bett"/>
        <Button x:Name="MHome" Style="{StaticResource Soft}" Content="Herholen"/>
        <Button x:Name="MHide" Style="{StaticResource Soft}" Content="Verstecken"/>
      </WrapPanel>

      <TextBlock Style="{StaticResource H}" Text="// CLAUDE FRAGEN"/>
      <TextBlock TextWrapping="Wrap" Foreground="#FF5A3E30"
                 Text="Dein Pet leitet deine Fragen an Claude weiter. Rechtsklick → „Claude etwas fragen…“ oder hier den Chat öffnen."/>
      <TextBlock x:Name="MClaudeStatus" TextWrapping="Wrap" Margin="0,6,0,6" FontWeight="SemiBold" Foreground="#FF3B2A20"/>
      <WrapPanel>
        <Button x:Name="MChatOpen" Content="💬 Chat öffnen"/>
      </WrapPanel>
      <TextBlock TextWrapping="Wrap" Foreground="#FF8A6F5E" FontSize="12" Margin="0,4,0,4"
                 Text="Verbindung: entweder Claude Code auf diesem PC (einmal im Terminal „claude“ starten und anmelden) oder ein eigener API-Schlüssel von platform.claude.com. Der Schlüssel wird verschlüsselt nur auf diesem PC gespeichert; Anfragen über den Schlüssel werden über dein API-Konto abgerechnet."/>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <PasswordBox x:Name="MApiKey" Padding="5,4" BorderBrush="#FFD97757" BorderThickness="2" Margin="0,0,6,6"/>
        <Button x:Name="MKeySave" Grid.Column="1" Content="Speichern"/>
        <Button x:Name="MKeyDel" Grid.Column="2" Style="{StaticResource Soft}" Content="Entfernen"/>
      </Grid>
      <TextBlock Style="{StaticResource H}" Text="// EINSTELLUNGEN"/>
      <Grid Margin="0,0,0,10">
        <Grid.ColumnDefinitions><ColumnDefinition Width="110"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <TextBlock Text="🌐 Sprache" VerticalAlignment="Center"/>
        <ComboBox x:Name="MLang" Grid.Column="1">
          <ComboBoxItem Content="Deutsch"/>
          <ComboBoxItem Content="English"/>
        </ComboBox>
      </Grid>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="110"/><ColumnDefinition Width="*"/><ColumnDefinition Width="54"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition/><RowDefinition/><RowDefinition/></Grid.RowDefinitions>
        <TextBlock Text="Größe" VerticalAlignment="Center"/>
        <Slider x:Name="MSize" Grid.Column="1" Minimum="3" Maximum="12" TickFrequency="1" IsSnapToTickEnabled="True" VerticalAlignment="Center"/>
        <TextBlock x:Name="MSizeT" Grid.Column="2" HorizontalAlignment="Right" VerticalAlignment="Center" FontFamily="Consolas"/>
        <TextBlock Grid.Row="1" Text="Fragen" VerticalAlignment="Center" Margin="0,10,0,0"/>
        <ComboBox x:Name="MFreq" Grid.Row="1" Grid.Column="1" Grid.ColumnSpan="2" Margin="0,10,0,0">
          <ComboBoxItem Content="Oft (alle 5–10 Min.)"/>
          <ComboBoxItem Content="Normal (alle 12–25 Min.)"/>
          <ComboBoxItem Content="Selten (alle 30–60 Min.)"/>
          <ComboBoxItem Content="Nie (nur auf Wunsch)"/>
        </ComboBox>
        <TextBlock Grid.Row="2" Text="Tageszeit" VerticalAlignment="Center" Margin="0,10,0,0"/>
        <ComboBox x:Name="MPhase" Grid.Row="2" Grid.Column="1" Grid.ColumnSpan="2" Margin="0,10,0,0">
          <ComboBoxItem Content="Automatisch (nach Uhrzeit)"/>
          <ComboBoxItem Content="Morgen – müde &amp; verschlafen"/>
          <ComboBoxItem Content="Tag – fit &amp; munter"/>
          <ComboBoxItem Content="Abend – mit Kuscheldecke"/>
          <ComboBoxItem Content="Nacht – ab ins Bett"/>
        </ComboBox>
      </Grid>
      <Grid Margin="0,10,0,0">
        <Grid.ColumnDefinitions><ColumnDefinition Width="110"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <TextBlock Text="Jahreszeit" VerticalAlignment="Center"/>
        <ComboBox x:Name="MSeason" Grid.Column="1">
          <ComboBoxItem Content="Automatisch (nach Datum)"/>
          <ComboBoxItem Content="❄️ Winter – Schnee &amp; Schneemann"/>
          <ComboBoxItem Content="🌸 Frühling – Blumen"/>
          <ComboBoxItem Content="☀️ Sommer – Sonne &amp; Planschbecken"/>
          <ComboBoxItem Content="🍂 Herbst – Laub"/>
          <ComboBoxItem Content="🌧️ Regenwetter – mit Schirm"/>
        </ComboBox>
      </Grid>
      <CheckBox x:Name="MDance" Margin="0,12,0,0" Content="🎵 Tanzen, wenn auf dem Gerät Musik läuft (Spotify &amp; Co.)"/>
      <CheckBox x:Name="MWeatherFx" Margin="0,12,0,0" Content="❄ Fallende Schneeflocken, Blätter &amp; Regentropfen anzeigen"/>
      <CheckBox x:Name="MXmas" Margin="0,12,0,0" Content="👕 Saison-Outfit (Winter: Weihnachtsmütze · Sommer: Kappe &amp; Sonnenbrille)"/>
      <CheckBox x:Name="MGravity" Margin="0,12,0,0" Content="Schwerkraft – fällt nach dem Loslassen runter auf die Taskleiste"/>
      <TextBlock Foreground="#FF8A6F5E" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"
                 Text="Ohne Schwerkraft bleibt dein Pet genau da sitzen, wo du es hinziehst – überall am Bildschirm, auch auf anderen Monitoren."/>

      <TextBlock Style="{StaticResource H}" Text="// GEDÄCHTNIS"/>
      <TextBlock Foreground="#FF8A6F5E" FontSize="12" TextWrapping="Wrap" Margin="0,0,0,6"
                 Text="Das hat sich dein Pet aus euren Gesprächen gemerkt."/>
      <ListBox x:Name="MMem" Height="130" BorderBrush="#FFEADBCF" BorderThickness="2" Background="White"/>
      <WrapPanel Margin="0,8,0,0">
        <Button x:Name="MForget" Style="{StaticResource Soft}" Content="Vergessen"/>
        <Button x:Name="MForgetAll" Style="{StaticResource Soft}" Content="Alles vergessen"/>
      </WrapPanel>

      <Border Height="2" Background="#FFEADBCF" Margin="0,16,0,14"/>
      <Button x:Name="MQuit" Content="Pet beenden" Background="#FF6B4A3A" HorizontalAlignment="Left"/>
    </StackPanel>
  </ScrollViewer>
</Window>
'@

function Get-MoodText {
    $n = $State.Name; if (-not $n) { $n = 'Dein Pet' }
    if ($Anim.Hidden) { return "$n macht gerade Pause (versteckt)." }
    if ($Anim.Mode -eq 'sleep') { return "$n schläft gerade in seinem Bettchen. 💤" }
    if ($Anim.Mode -eq 'eat') { return "$n isst gerade. Mampf!" }
    if ($State.Hunger -lt 30) { return "$n hat Hunger! 🥺" }
    if ($Anim.Tired) { return "$n ist noch ganz verschlafen. ☕ würde helfen." }
    if ($Anim.Phase -eq 'evening') { return "$n kuschelt sich in seine Decke. ✨" }
    if ($Anim.Phase -eq 'night') { return "$n ist müde und will ins Bett. 🌙" }
    if ($State.Happy -ge 70) { return "$n ist richtig glücklich! 💛" }
    if ($State.Happy -lt 30) { return "$n ist ein bisschen traurig. Streichel ihn mal?" }
    return "$n chillt gemütlich am Bildschirmrand."
}

function Update-MemoryList {
    if (-not $Mg.Win) { return }
    $Mg.MMem.Items.Clear()
    foreach ($q in $Questions) {
        if ($State.Answers.ContainsKey($q.Key)) {
            $it = New-Object Windows.Controls.ListBoxItem
            $it.Content = "$(Tr $q.Label):  $($State.Answers[$q.Key])"
            $it.Tag = $q.Key
            $it.Padding = '6,3,6,3'
            [void]$Mg.MMem.Items.Add($it)
        }
    }
    if ($Mg.MMem.Items.Count -eq 0) {
        $it = New-Object Windows.Controls.ListBoxItem
        $it.Content = Tr '(noch nichts – beantworte ein paar Fragen!)'
        $it.IsEnabled = $false
        [void]$Mg.MMem.Items.Add($it)
    }
}

function Update-Manager {
    if (-not $Mg.Win) { return }
    $n = $State.Name; if (-not $n) { $n = '(noch namenlos)' }
    $Mg.MTitle.Text = Tr $n
    $Mg.MMood.Text = Tr (Get-MoodText)
    $born = [datetime]::Parse($State.Born)
    $days = [int][Math]::Floor(((Get-Date) - $born).TotalDays)
    if ($days -le 0) { $Mg.MAge.Text = Tr 'Heute geschlüpft 🐣' } elseif ($days -eq 1) { $Mg.MAge.Text = Tr 'Seit 1 Tag bei dir' } else { $Mg.MAge.Text = Tr "Seit $days Tagen bei dir" }
    $Mg.MHunger.Value = $State.Hunger; $Mg.MHungerT.Text = "$([int]$State.Hunger)%"
    $Mg.MHappy.Value = $State.Happy;   $Mg.MHappyT.Text = "$([int]$State.Happy)%"
    $Mg.MCounts.Text = Tr "Gefüttert: $($State.Fed)×   ·   Gestreichelt: $($State.Pets)×   ·   Fragen beantwortet: $($State.Answered)"
    if ($Anim.Mode -eq 'sleep') { $Mg.MSleep.Content = Tr '☀ Aufwecken' } else { $Mg.MSleep.Content = Tr '☾ Ins Bett' }
    if ($Anim.Hidden) { $Mg.MHide.Content = Tr 'Zeigen' } else { $Mg.MHide.Content = Tr 'Verstecken' }
    $Mg.MSizeT.Text = "$($State.PixelSize * 12) px"
}

function Initialize-Manager {
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $mgrXaml))
    $Mg.Win = $w
    foreach ($n in 'MPreview', 'MTitle', 'MMood', 'MAge', 'MHunger', 'MHungerT', 'MHappy', 'MHappyT', 'MCounts', 'MName', 'MNameSave',
                   'MFoods', 'MPet', 'MAsk', 'MSleep', 'MHome', 'MHide', 'MSize', 'MSizeT', 'MFreq', 'MPhase', 'MGravity', 'MXmas', 'MSeason', 'MWeatherFx', 'MDance', 'MLang', 'MClaudeStatus', 'MChatOpen', 'MApiKey', 'MKeySave', 'MKeyDel', 'MMem', 'MForget', 'MForgetAll', 'MQuit') {
        $Mg[$n] = $w.FindName($n)
    }
    $Anim.Prev = New-Sprite $Mg.MPreview 8 -NoCap
    Update-Face

    foreach ($f in $Foods) {
        $b = New-Object Windows.Controls.Button
        $b.Content = "$($f.Icon)  $($f.Name)"
        $b.Tag = $f
        $b.add_Click({ param($src, $e) Start-Feeding $src.Tag })
        [void]$Mg.MFoods.Children.Add($b)
    }

    $Mg.MName.Text = $State.Name
    Register-UiTr $w
    Set-UiTr
    $Mg.MNameSave.add_Click({ Set-PetName $Mg.MName.Text; Update-Manager })
    $Mg.MName.add_KeyDown({ param($src, $e) if ($e.Key -eq 'Return') { Set-PetName $Mg.MName.Text; Update-Manager } })

    $Mg.MPet.add_Click({ if ($Anim.Hidden) { Show-Pet }; Invoke-Pet })
    $Mg.MAsk.add_Click({ Register-Interaction; Invoke-Question })
    $Mg.MSleep.add_Click({
        Register-Interaction
        if ($Anim.Mode -eq 'sleep') { Stop-PetSleep } else { if ($Anim.Hidden) { Show-Pet }; Start-PetSleep }
        Update-Manager
    })
    $Mg.MHome.add_Click({ Move-PetHome })
    $Mg.MHide.add_Click({ Switch-PetVisibility; Update-Manager })

    $Mg.MSize.Value = $State.PixelSize
    $Mg.MSize.add_ValueChanged({
        $v = [int]$Mg.MSize.Value
        if ($v -ne $State.PixelSize) { Build-Stage $v; Save-PetState; Update-Manager }
    })
    $Mg.MFreq.SelectedIndex = $State.Freq
    $Mg.MFreq.add_SelectionChanged({ $State.Freq = $Mg.MFreq.SelectedIndex; $Anim.NextQuestion = Get-NextQuestionTime; Save-PetState })
    $Mg.MClaudeStatus.Text = Get-ClaudeRouteText
    $Mg.MChatOpen.add_Click({ Show-ClaudeChat })
    $Mg.MKeySave.add_Click({
        if ($Mg.MApiKey.Password.Trim()) {
            Save-ClaudeKey $Mg.MApiKey.Password
            $Mg.MApiKey.Clear()
            $Mg.MClaudeStatus.Text = Get-ClaudeRouteText
            Update-ChatWindow
        }
    })
    $Mg.MKeyDel.add_Click({
        if (Test-Path $ClaudeKeyPath) { Remove-Item $ClaudeKeyPath -Force -ErrorAction SilentlyContinue }
        $Mg.MApiKey.Clear()
        $Mg.MClaudeStatus.Text = Get-ClaudeRouteText
        Update-ChatWindow
    })
    $Mg.MDance.IsChecked = $State.Dance
    $Mg.MDance.add_Click({ $State.Dance = [bool]$Mg.MDance.IsChecked; Save-PetState })
    $Mg.MLang.SelectedIndex = [int]($State.Lang -eq 'en')
    $Mg.MLang.add_SelectionChanged({ Set-PetLang (@('de', 'en')[$Mg.MLang.SelectedIndex]) })
    $Mg.MWeatherFx.IsChecked = $State.WeatherFx
    $Mg.MWeatherFx.add_Click({ Set-WeatherFx ([bool]$Mg.MWeatherFx.IsChecked) })
    $Mg.MXmas.IsChecked = $State.XmasHat
    $Mg.MXmas.add_Click({ $State.XmasHat = [bool]$Mg.MXmas.IsChecked; Update-Face; Save-PetState })
    $Mg.MGravity.IsChecked = $State.Gravity
    $Mg.MGravity.add_Click({
        $State.Gravity = [bool]$Mg.MGravity.IsChecked
        if ($State.Gravity -and -not (Test-OnFloor) -and $Anim.Mode -ne 'sleep' -and $Anim.Mode -ne 'eat') {
            $Anim.Vy = 0; $Anim.Mode = 'fall'
        }
        Save-PetState
    })
    $seasons = @('', 'winter', 'spring', 'summer', 'autumn', 'rain')
    $Mg.MSeason.SelectedIndex = [Math]::Max(0, [array]::IndexOf($seasons, $State.Season))
    $Mg.MSeason.add_SelectionChanged({
        $sel = @('', 'winter', 'spring', 'summer', 'autumn', 'rain')[$Mg.MSeason.SelectedIndex]
        if ($sel -ne $State.Season) { Set-Season $sel }
    })
    $Mg.MPhase.SelectedIndex = 0
    $Mg.MPhase.add_SelectionChanged({
        $Anim.PhaseOverride = @('', 'morning', 'day', 'evening', 'night')[$Mg.MPhase.SelectedIndex]
        if ($Anim.PhaseOverride -eq 'morning') { $Anim.CaffeineUntil = [datetime]::MinValue }
        Update-Phase
        Update-Manager
    })

    $Mg.MForget.add_Click({
        $it = $Mg.MMem.SelectedItem
        if ($it -and $it.Tag) { $State.Answers.Remove([string]$it.Tag); Save-PetState; Update-MemoryList }
    })
    $Mg.MForgetAll.add_Click({
        if ($State.Answers.Count -eq 0) { return }
        $r = [System.Windows.MessageBox]::Show((Tr 'Soll dein Pet wirklich alles vergessen, was du ihm erzählt hast?'), (Tr 'Alles vergessen'), 'YesNo', 'Question')
        if ($r -eq 'Yes') { $State.Answers.Clear(); Save-PetState; Update-MemoryList }
    })
    $Mg.MQuit.add_Click({ Stop-PetApp })

    $w.add_Closing({
        param($src, $e)
        if (-not $Anim.Quitting) { $e.Cancel = $true; $Mg.Win.Hide(); $mgrTick.Stop() }
    })
}

function Show-Manager {
    if (-not $Mg.Win) { Initialize-Manager }
    $Mg.MName.Text = $State.Name
    Update-Manager
    Update-MemoryList
    $Mg.Win.Show()
    $Mg.Win.WindowState = 'Normal'
    [void]$Mg.Win.Activate()
    $mgrTick.Start()
}

# ================================================================ Tray-Icon
function New-PetIcon {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::Transparent)
    $ob = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 0xD9, 0x77, 0x57))
    $db = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 0x1E, 0x14, 0x10))
    $ux = 2; $ox = 4; $oy = 8
    foreach ($r in @(@(0, 2, 2, 2), @(10, 2, 2, 2), @(2, 0, 8, 6), @(2, 6, 1, 2), @(4, 6, 1, 2), @(7, 6, 1, 2), @(9, 6, 1, 2))) {
        $g.FillRectangle($ob, $ox + $r[0] * $ux, $oy + $r[1] * $ux, $r[2] * $ux, $r[3] * $ux)
    }
    $g.FillRectangle($db, $ox + 3 * $ux, $oy + 1 * $ux, 2 * $ux, 3 * $ux)
    $g.FillRectangle($db, $ox + 7 * $ux, $oy + 1 * $ux, 2 * $ux, 3 * $ux)
    $g.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = New-PetIcon
$tray.Text = 'Claude Pet'
$cms = New-Object System.Windows.Forms.ContextMenuStrip
[void]$cms.Items.Add('Pet-Manager öffnen', $null, { Show-Manager })
[void]$cms.Items.Add('Pet zeigen / verstecken', $null, { Switch-PetVisibility; Update-Manager })
[void]$cms.Items.Add('Pet herholen', $null, { Move-PetHome })
[void]$cms.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$cms.Items.Add('Beenden', $null, { Stop-PetApp })
$tray.ContextMenuStrip = $cms
Update-TrayLang
$tray.add_MouseDoubleClick({ Show-Manager })
$tray.Visible = $true

function Stop-PetApp {
    $Anim.Quitting = $true
    Save-PetState
    $tick.Stop(); $life.Stop(); $mgrTick.Stop()
    $tray.Visible = $false
    $tray.Dispose()
    if ($Mg.Win) { $Mg.Win.Close() }
    if ($Chat.Win) { $Chat.Win.Close() }
    if ($Anim.ClaudeJob -and $Anim.ClaudeJob.Kind -eq 'cli') { try { $Anim.ClaudeJob.Proc.Kill() } catch { } }
    $win.Close()
    $app.Shutdown()
}

# ================================================================ Kontextmenue am Pet
function New-MenuItem([string]$header, [scriptblock]$onClick) {
    $mi = New-Object Windows.Controls.MenuItem
    $mi.Header = $header
    if ($onClick) { $mi.add_Click($onClick) }
    return $mi
}

$menu = New-Object Windows.Controls.ContextMenu
$miStatus = New-MenuItem 'Status' $null
$miStatus.IsEnabled = $false
[void]$menu.Items.Add($miStatus)
[void]$menu.Items.Add((New-Object Windows.Controls.Separator))
$miFeed = New-MenuItem '🍽  Füttern' $null
foreach ($f in $Foods) {
    $sub = New-MenuItem "$($f.Icon)  $($f.Name)" { param($src, $e) Start-Feeding $src.Tag }
    $sub.Tag = $f
    [void]$miFeed.Items.Add($sub)
}
[void]$menu.Items.Add($miFeed)
[void]$menu.Items.Add((New-MenuItem '♥  Streicheln' { Invoke-Pet }))
[void]$menu.Items.Add((New-MenuItem '🎠  Schaukeln gehen' {
    Register-Interaction
    if ($Anim.Mode -eq 'edge') { return }
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet -Instant }
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { Show-Bubble 'Gleich! Ich bin noch beschäftigt. 🙂' 2.5; return }
    if (-not (Test-OnFloor)) { Show-Bubble 'Setz mich erst unten ab, dann klettere ich zur Schaukel! 🎠' 3; return }
    $Anim.EdgeForceTop = $true; $Anim.EdgeForceSwing = $true
    Start-EdgeWalk
    if ($Anim.Mode -eq 'edge') { Show-Bubble 'Juhu, ich geh schaukeln! 🎠' 3 } else { $Anim.EdgeForceTop = $false; $Anim.EdgeForceSwing = $false }
}))
[void]$menu.Items.Add((New-MenuItem '🧭  Ausflug machen' { Register-Interaction; if (-not (Test-OnFloor)) { Show-Bubble 'Setz mich erst unten ab, dann geh ich los! 🙂' 3 } else { Start-EdgeWalk } }))
[void]$menu.Items.Add((New-MenuItem '🌦  Draußen spielen' {
    Register-Interaction
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet -Instant }
    if ($Anim.Mode -ne 'idle' -and $Anim.Mode -ne 'walk') { Show-Bubble 'Gleich! Ich bin noch beschäftigt. 🙂' 2.5; return }
    Start-Outdoor
}))
$miSeason = New-MenuItem '🗓  Jahreszeit' $null
foreach ($so in @(@('', 'Automatisch (nach Datum)'), @('winter', '❄  Winter'), @('spring', '🌸  Frühling'), @('summer', '☀  Sommer'), @('autumn', '🍂  Herbst'), @('rain', '🌧  Regenwetter'))) {
    $smi = New-MenuItem $so[1] { param($src, $e) Register-Interaction; Set-Season ([string]$src.Tag); if ($Mg.Win) { $Mg.MSeason.SelectedIndex = [Math]::Max(0, [array]::IndexOf(@('', 'winter', 'spring', 'summer', 'autumn', 'rain'), $State.Season)) } }
    $smi.Tag = $so[0]; $smi.IsCheckable = $true
    [void]$miSeason.Items.Add($smi)
}
$miFx = New-MenuItem '❄  Fallende Partikel' { param($src, $e) Register-Interaction; Set-WeatherFx (-not $State.WeatherFx) }
$miFx.IsCheckable = $true
[void]$miSeason.Items.Add((New-Object Windows.Controls.Separator))
[void]$miSeason.Items.Add($miFx)
[void]$menu.Items.Add($miSeason)
$miDance = New-MenuItem '🎵  Bei Musik tanzen' {
    Register-Interaction
    $State.Dance = -not $State.Dance
    if ($Mg.Win) { $Mg.MDance.IsChecked = $State.Dance }
    Save-PetState
    if ($State.Dance) { Show-Bubble '🎶 Mach Musik an, dann tanz ich!' 3 } else { Show-Bubble 'Okay, ich hör nur still zu. 🎧' 3 }
}
$miDance.IsCheckable = $true
# Autostart mit Windows (nur fuer die exe)
$RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$SelfExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
function Test-Autostart { try { $v = (Get-ItemProperty -Path $RunKey -Name 'ClaudePet' -ErrorAction Stop).ClaudePet; return ($v -like "*$SelfExe*") } catch { return $false } }
$miAuto = New-MenuItem '🚀  Mit Windows starten' {
    Register-Interaction
    if ([IO.Path]::GetFileName($SelfExe) -ne 'ClaudePet.exe') { Show-Bubble 'Das geht nur, wenn ich als ClaudePet.exe laufe. 🙂' 4; return }
    if (Test-Autostart) {
        Remove-ItemProperty -Path $RunKey -Name 'ClaudePet' -ErrorAction SilentlyContinue
        Show-Bubble 'Okay, ich starte nicht mehr automatisch. 💤' 4
    } else {
        Set-ItemProperty -Path $RunKey -Name 'ClaudePet' -Value "`"$SelfExe`""
        Show-Bubble 'Juhu! Ab jetzt bin ich nach dem Hochfahren gleich da! 🚀' 4
    }
}
$miAuto.IsCheckable = $true
[void]$menu.Items.Add($miDance)
[void]$menu.Items.Add($miAuto)
[void]$menu.Items.Add((New-MenuItem '🐇  Hüpfen!' { Register-Interaction; if ($Anim.Mode -eq 'idle' -or $Anim.Mode -eq 'walk') { Start-Hop } }))
[void]$menu.Items.Add((New-MenuItem '🧸  Teddy geben' { Register-Interaction; if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet -Instant }; Start-Hug }))
[void]$menu.Items.Add((New-MenuItem '💬  Claude etwas fragen…' {
    Register-Interaction
    if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet -Instant }
    if ($Anim.ClaudeJob) { Show-Bubble 'Ich warte noch auf Claudes Antwort… ⏳' 3; return }
    Request-Answer 'Was soll ich Claude fragen? 🤔' 'claude'
}))
[void]$menu.Items.Add((New-MenuItem '🗨  Chat mit Claude öffnen' { Register-Interaction; Show-ClaudeChat }))
[void]$menu.Items.Add((New-MenuItem '❓  Frag mich was!' { Register-Interaction; Invoke-Question }))
[void]$menu.Items.Add((New-MenuItem '✏  Umbenennen…' { Register-Interaction; if ($Anim.Mode -eq 'sleep') { Stop-PetSleep -Quiet }; Request-Answer 'Wie soll ich ab jetzt heißen?' 'name' }))
$miSleep = New-MenuItem '☾  Ins Bett bringen' { Register-Interaction; if ($Anim.Mode -eq 'sleep') { Stop-PetSleep } else { Start-PetSleep } }
[void]$menu.Items.Add($miSleep)
[void]$menu.Items.Add((New-Object Windows.Controls.Separator))
$miLang = New-MenuItem '🌐  Sprache' $null
$miLangDe = New-MenuItem 'Deutsch' { Register-Interaction; Set-PetLang 'de' }
$miLangEn = New-MenuItem 'English' { Register-Interaction; Set-PetLang 'en' }
$miLangDe.IsCheckable = $true; $miLangEn.IsCheckable = $true
[void]$miLang.Items.Add($miLangDe); [void]$miLang.Items.Add($miLangEn)
[void]$menu.Items.Add($miLang)
[void]$menu.Items.Add((New-MenuItem '⚙  Pet-Manager…' { Show-Manager }))
[void]$menu.Items.Add((New-MenuItem '👁  Verstecken' { Hide-Pet }))
[void]$menu.Items.Add((New-MenuItem '👋  Tschüss (beenden)' { Stop-PetApp }))
$menu.add_Opened({
    Set-UiTr
    $n = if ($State.Name) { $State.Name } else { '(noch namenlos)' }
    $miStatus.Header = Tr "$n   ·   Satt $([int]$State.Hunger)%   ·   Laune $([int]$State.Happy)%"
    if ($Anim.Mode -eq 'sleep') { $miSleep.Header = Tr '☀  Aufwecken' } else { $miSleep.Header = Tr '☾  Ins Bett bringen' }
    foreach ($smi in $miSeason.Items) { if ($smi -is [Windows.Controls.MenuItem] -and $smi -ne $miFx) { $smi.IsChecked = ([string]$smi.Tag -eq [string]$State.Season) } }
    $miFx.IsChecked = $State.WeatherFx
    $miDance.IsChecked = $State.Dance
    $miAuto.IsChecked = Test-Autostart
    $miLangDe.IsChecked = ($State.Lang -ne 'en'); $miLangEn.IsChecked = ($State.Lang -eq 'en')
})
$Stage.ContextMenu = $menu
Register-UiTr $menu
Set-UiTr

# ================================================================ Maus & Tastatur
$Stage.add_MouseLeftButtonDown({
    param($src, $e)
    if ($Anim.Mode -eq 'eat') { return }
    $x0 = $win.Left; $y0 = $win.Top
    $prev = $Anim.Mode
    $Anim.Mode = 'drag'
    try { $win.DragMove() } catch { }
    $moved = [Math]::Abs($win.Left - $x0) + [Math]::Abs($win.Top - $y0)
    if ($moved -gt 4) {
        Register-Interaction
        $Anim.Mode = 'idle'
        Update-Bed
        Limit-PetPosition
        $Anim.HomeX = $win.Left
        $floor = Get-Floor
        if ($State.Gravity -and $win.Top -lt $floor - 3) {
            $Anim.Vy = 0
            $Anim.Mode = 'fall'
            if (-not $Anim.Ask) { Show-Bubble 'Wuiii! 🎢' 1.5 }
        } else {
            # Bleibt genau da, wo du ihn hingesetzt hast
            if ($win.Top -gt $floor - 3 -and $win.Top -lt $floor + 3) { $win.Top = $floor }
            $Anim.ModeUntil = $Anim.T + 3
            if (-not $Anim.Ask -and $rand.NextDouble() -lt 0.35) {
                $spots = @('Hier gefällt''s mir! 📍', 'Schöne Aussicht von hier!', 'Ooh, neuer Platz!', 'Hier bleib ich. 😌')
                Show-Bubble $spots[$rand.Next($spots.Count)] 2.5
            }
            Save-PetState
        }
    } else {
        $Anim.Mode = $prev
        Invoke-Pet
    }
})

$Stage.add_MouseMove({
    param($src, $e)
    if ($e.LeftButton -eq 'Pressed' -or $Anim.Mode -eq 'drag' -or $Anim.Mode -eq 'eat') { return }
    $x = $e.GetPosition($Stage).X
    $t = $Anim.T
    if ($null -eq $Anim.StrokeX -or ($t - $Anim.StrokeT) -gt 0.8) {
        $Anim.StrokeX = $x; $Anim.StrokeDir = 0; $Anim.StrokeCount = 0; $Anim.StrokeDist = 0.0; $Anim.StrokeT = $t
        return
    }
    $dx = $x - $Anim.StrokeX
    if ([Math]::Abs($dx) -lt 2) { return }
    $d = [Math]::Sign($dx)
    if ($Anim.StrokeDir -ne 0 -and $d -ne $Anim.StrokeDir) { $Anim.StrokeCount++ }
    $Anim.StrokeDir = $d
    $Anim.StrokeDist += [Math]::Abs($dx)
    $Anim.StrokeX = $x
    $Anim.StrokeT = $t
    # 3x Richtung gewechselt und genug Strecke -> zaehlt als Streicheln
    if ($Anim.StrokeCount -ge 3 -and $Anim.StrokeDist -gt 10 * $State.PixelSize -and $t -ge $Anim.StrokeCool) {
        $Anim.StrokeCount = 0; $Anim.StrokeDist = 0.0
        $Anim.StrokeCool = $t + 1.2
        Invoke-Stroke
    }
})

$Bubble.add_MouseLeftButtonUp({ if (-not $Anim.Ask) { Hide-Bubble } })
$AnswerOk.add_Click({ Submit-Answer })
$AnswerBox.add_KeyDown({
    param($src, $e)
    if ($e.Key -eq 'Return') { Submit-Answer; $e.Handled = $true }
    elseif ($e.Key -eq 'Escape') {
        if ($Anim.Ask -and $Anim.Ask.Kind -eq 'name' -and -not $State.Name) { return }
        Hide-Bubble; $e.Handled = $true
    }
})

# ================================================================ Los geht's
# Im Bett: Beine verstecken, sobald er unter die Decke/den Rahmen sinkt (sonst schauen die Fuesse unten raus)
function Update-BedLegs {
    $sp = $Anim.Live; if (-not $sp) { return }
    $u = $sp.U
    $hide = $false
    if ($Anim.BedFront -and $Anim.BedFront.Visibility -eq 'Visible' -and $Anim.BedFront.Opacity -gt 0.6) {
        $bottom = [Windows.Controls.Canvas]::GetTop($PetCanvas) + $PetMove.Y + 8 * $u
        $hide = $bottom -gt 8.3 * $u
    }
    $v = 'Visible'; if ($hide) { $v = 'Hidden' }
    foreach ($l in @($sp.LegA) + @($sp.LegB)) { if ($l.Visibility -ne $v) { $l.Visibility = $v } }
}
$tick = New-Object Windows.Threading.DispatcherTimer
$tick.Interval = [TimeSpan]::FromMilliseconds(33)
$tick.add_Tick({
    try { Update-Pet; Update-BedLegs } catch {
        if (-not $Anim.ErrLogged) { $Anim.ErrLogged = $true; "$(Get-Date) $_ $($_.InvocationInfo.PositionMessage)" | Add-Content $ErrLog }
    }
})
$life = New-Object Windows.Threading.DispatcherTimer
$life.Interval = [TimeSpan]::FromMinutes(1)
$life.add_Tick({ try { Update-Life } catch { "$(Get-Date) $_ $($_.InvocationInfo.PositionMessage)" | Add-Content $ErrLog } })
$mgrTick = New-Object Windows.Threading.DispatcherTimer
$mgrTick.Interval = [TimeSpan]::FromSeconds(1)
$mgrTick.add_Tick({ try { Update-Manager } catch { } })

$win.add_Closing({ Save-PetState })

# Bildschirmskalierung (z.B. 125 %) fuer die Monitor-Erkennung
try { $Anim.Dpi = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width / [System.Windows.SystemParameters]::PrimaryScreenWidth } catch { $Anim.Dpi = 1.0 }

$win.Left = $wa.Right - $win.Width
$win.Top = $wa.Bottom - $win.Height
Build-Stage $State.PixelSize
if ($null -ne $State.PosX -and $null -ne $State.PosY) {
    # Letzten Platz wiederherstellen
    $win.Left = $State.PosX; $win.Top = $State.PosY
    Limit-PetPosition
} else {
    $win.Left = $wa.Right - $win.Width + (Get-Pad) - 20
    $win.Top = $wa.Bottom - $BubbleRoom - 9 * $State.PixelSize
}
$Anim.HomeX = $win.Left
Update-Phase -Silent

$win.Show()
$tick.Start()
$life.Start()
[void]$app.Run()
