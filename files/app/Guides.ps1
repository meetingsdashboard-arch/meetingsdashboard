# Meeting Dashboard - quick guides (EN, EL, SQ, RO, FR). Saved as UTF-8 with BOM.
$script:Guides = @{
    EN = @{
        SetupTitle = 'Setup Guide'
        UserTitle = 'User Guide'
        Prev = 'Previous'
        Next = 'Next'
        Close = 'Close'
        Pdf = 'Full guide with pictures (PDF)'
        Setup = @(
            @('1. What you need', 'A Windows PC and an Android tablet with MacroDroid.
Both on the same Wi-Fi.
Zoom on this PC, if you want to control it from here.
Music: the songs from jw.org, or your own MP3 files.'),
            @('2. Tablet connection', 'Turn on your MacroDroid macros with the HTTP Server trigger.
Settings > General: type the tablet IP and port (usually 8080).
Save, then Test Connection: the top bar shows Connected.'),
            @('3. Tablet screen', 'Settings > Scrcpy: follow the steps on that page.
Pair the tablet once with the pairing code.
Type the connection port, press Connect, then Test and Save.'),
            @('4. Zoom', 'Settings > PC Zoom or Tablet Zoom: paste the meeting link.
Test each button or shortcut first, then tick Enable.'),
            @('5. Music', 'Settings > Media: choose the songs language, then Download songs from jw.org.
Or Add MP3 Files.
Play All plays them in random order until Stop.'),
            @('6. Meeting times', 'Settings > Media: choose the midweek and weekend meeting times.
Tick "Stop the music automatically".
Optional: start the music some minutes before.'),
            @('7. Choose what you see', 'Each section has "Show on main window".
Each button has "Enable". Names can be changed.
Settings > General > Setup wizard runs the first setup again.'),
            @('8. You are ready', 'Settings > General: start with Windows, keep the PC awake.
Settings > Backup & Restore: press Backup Now.
Next, see how to use the Dashboard during the meeting.')
        )
        User = @(
            @('1. Before the meeting', 'Turn on the tablet and check that MacroDroid is running.
The top bar must show Connected.
Join Zoom and start the music.'),
            @('2. Music', 'Play All starts, Stop stops.
While music plays, Stop shows the automatic stop time.
In the last 30 seconds: Keep playing, +1 min or Stop now.'),
            @('3. Stopwatch', 'Start, Pause and Reset control the timer on the tablet.
The round arrow reads the time again.
The speaker can also use it on the tablet: tap to start,
hold to reset, drag to move. Reset does not start it.'),
            @('4. Messages', 'Press a quick message or type your own, then Send Message.
Timed hides it by itself. Until dismissed: press Hide Message.
Read: shown when the speaker taps the message.'),
            @('5. Scheduled messages', 'Scheduled sends a message at a time you choose, today.
The Dashboard must stay open.'),
            @('6. Zoom', 'Use the Zoom buttons.
To move the Zoom window: first click on it,
then 2nd Screen Right or 2nd Screen Left.'),
            @('7. Tablet screen', 'The top bar shows battery, charging and screen; the arrow checks again.
Screen ON / OFF control the screen.
Remote Tablet shows it on this PC.'),
            @('8. Problems', 'Not connected: check Wi-Fi and press Test Connection.
No tablet screen: the Wireless debugging port may have changed.
Still stuck: Logs > Send logs.')
        )
    }
    EL = @{
        SetupTitle = 'Οδηγός ρύθμισης'
        UserTitle = 'Οδηγός χρήσης'
        Prev = 'Πίσω'
        Next = 'Επόμενο'
        Close = 'Κλείσιμο'
        Pdf = 'Αναλυτικός οδηγός με εικόνες (PDF)'
        Setup = @(
            @('1. Τι χρειάζεσαι', 'PC με Windows και tablet Android με MacroDroid.
Και τα δύο στο ίδιο Wi-Fi.
Zoom στο PC, αν θα το ελέγχεις από εδώ.
Μουσική: οι ύμνοι από το jw.org ή δικά σου MP3.'),
            @('2. Σύνδεση με το tablet', 'Άνοιξε στο MacroDroid τα macros με HTTP Server.
Settings > General: γράψε IP και Port του tablet (συνήθως 8080).
Save και μετά Test Connection: πάνω γράφει Connected.'),
            @('3. Οθόνη του tablet', 'Settings > Scrcpy: ακολούθησε τα βήματα της σελίδας.
Κάνε Pair το tablet μία φορά με τον κωδικό.
Γράψε τη θύρα σύνδεσης, πάτα Connect, μετά Test και Save.'),
            @('4. Zoom', 'Settings > PC Zoom ή Tablet Zoom: βάλε το link της συνάθροισης.
Δοκίμασε κάθε κουμπί πρώτα και μετά τσέκαρε Enable.'),
            @('5. Μουσική', 'Settings > Media: διάλεξε γλώσσα και πάτα Download songs from jw.org.
Ή Add MP3 Files.
Το Play All τα παίζει με τυχαία σειρά μέχρι το Stop.'),
            @('6. Ώρες συναθρόισης', 'Settings > Media: διάλεξε την ώρα μεσοβδομάδα και Σαββατοκύριακο.
Τσέκαρε "Stop the music automatically".
Προαιρετικά: αυτόματο ξεκίνημα λίγα λεπτά πριν.'),
            @('7. Τι φαίνεται στην οθόνη', 'Κάθε ενότητα έχει "Show on main window".
Κάθε κουμπί έχει "Enable". Τα ονόματα αλλάζουν.
Settings > General > Setup wizard: ξανατρέχει η πρώτη ρύθμιση.'),
            @('8. Έτοιμο', 'Settings > General: εκκίνηση με Windows, να μην κοιμάται το PC.
Settings > Backup & Restore: πάτα Backup Now.
Δες τώρα πώς χρησιμοποιείται στη συνάθροιση.')
        )
        User = @(
            @('1. Πριν τη συνάθροιση', 'Άναψε το tablet και δες ότι τρέχει το MacroDroid.
Πάνω πρέπει να γράφει Connected.
Μπες στο Zoom και ξεκίνα τη μουσική.'),
            @('2. Μουσική', 'Play All ξεκινάει, Stop σταματάει.
Όσο παίζει μουσική, το Stop δείχνει την ώρα που θα σταματήσει.
Στα τελευταία 30 δευτερόλεπτα: Keep playing, +1 min ή Stop now.'),
            @('3. Stopwatch', 'Start, Pause και Reset ελέγχουν το χρονόμετρο στο tablet.
Το στρογγυλό βέλος διαβάζει ξανά τον χρόνο.
Το χειρίζεται και ο ομιλητής στο tablet: πάτημα για έναρξη,
παρατεταμένο για μηδενισμό, σύρσιμο για μετακίνηση.'),
            @('4. Μηνύματα', 'Πάτα γρήγορο μήνυμα ή γράψε δικό σου και Send Message.
Timed: κρύβεται μόνο του. Until dismissed: πάτα Hide Message.
Not read yet αναβοσβήνει, Read: ο ομιλητής πάτησε το μήνυμα.'),
            @('5. Προγραμματισμένα', 'Το Scheduled στέλνει μήνυμα την ώρα που θέλεις, σήμερα.
Το πρόγραμμα πρέπει να μένει ανοιχτό.'),
            @('6. Zoom', 'Χρησιμοποίησε τα κουμπιά του Zoom.
Για να μετακινήσεις το παράθυρο: πρώτα κλικ πάνω του,
μετά 2nd Screen Right ή 2nd Screen Left.'),
            @('7. Οθόνη του tablet', 'Η πάνω μπάρα δείχνει μπαταρία, φόρτιση και οθόνη· το βέλος ξαναελέγχει.
Screen ON / OFF ανάβουν και σβήνουν την οθόνη.
Το Remote Tablet τη δείχνει στο PC.'),
            @('8. Αν κάτι δεν δουλεύει', 'Not connected: έλεγξε Wi-Fi και πάτα Test Connection.
Δεν φαίνεται η οθόνη: ίσως άλλαξε η θύρα Wireless debugging.
Αν μένει: Logs > Send logs.')
        )
    }
    SQ = @{
        SetupTitle = 'Udhëzuesi i konfigurimit'
        UserTitle = 'Udhëzuesi i përdorimit'
        Prev = 'Mbrapa'
        Next = 'Tjetra'
        Close = 'Mbyll'
        Pdf = 'Udhëzuesi i plotë me figura (PDF)'
        Setup = @(
            @('1. Çfarë ju duhet', 'Një PC me Windows dhe një tablet Android me MacroDroid.
Të dy në të njëjtin Wi-Fi.
Zoom në PC, nëse doni ta kontrolloni nga këtu.
Muzika: këngët nga jw.org ose skedarët tuaj MP3.'),
            @('2. Lidhja me tabletin', 'Aktivizoni makrot e MacroDroid me HTTP Server.
Settings > General: shkruani IP dhe portin e tabletit (zakonisht 8080).
Save, pastaj Test Connection: lart shfaqet Connected.'),
            @('3. Ekrani i tabletit', 'Settings > Scrcpy: ndiqni hapat në atë faqe.
Bëni Pair tabletin një herë me kodin.
Shkruani portin, shtypni Connect, pastaj Test dhe Save.'),
            @('4. Zoom', 'Settings > PC Zoom ose Tablet Zoom: vendosni lidhjen e mbledhjes.
Provoni çdo buton më parë, pastaj shënoni Enable.'),
            @('5. Muzika', 'Settings > Media: zgjidhni gjuhën, pastaj Download songs from jw.org.
Ose Add MP3 Files.
Play All i luan me radhë të rastësishme deri te Stop.'),
            @('6. Oraret e mbledhjeve', 'Settings > Media: zgjidhni orarin gjatë javës dhe në fundjavë.
Shënoni "Stop the music automatically".
Opsionale: nisja automatike disa minuta më parë.'),
            @('7. Çfarë shfaqet', 'Çdo seksion ka "Show on main window".
Çdo buton ka "Enable". Emrat mund të ndryshohen.
Settings > General > Setup wizard e nis përsëri konfigurimin.'),
            @('8. Gati', 'Settings > General: nisja me Windows, PC-ja të mos flejë.
Settings > Backup & Restore: shtypni Backup Now.
Tani shihni si përdoret gjatë mbledhjes.')
        )
        User = @(
            @('1. Para mbledhjes', 'Ndizni tabletin dhe kontrolloni që MacroDroid punon.
Lart duhet të shfaqet Connected.
Hyni në Zoom dhe nisni muzikën.'),
            @('2. Muzika', 'Play All e nis, Stop e ndal.
Kur luan muzika, Stop tregon orën e ndalimit automatik.
Në 30 sekondat e fundit: Keep playing, +1 min ose Stop now.'),
            @('3. Kronometri', 'Start, Pause dhe Reset kontrollojnë kronometrin në tablet.
Shigjeta e rrumbullakët e lexon përsëri kohën.
Edhe folësi mund ta përdorë në tablet: prekje për nisje,
mbajtje për zerim, tërheqje për ta lëvizur.'),
            @('4. Mesazhet', 'Shtypni një mesazh të shpejtë ose shkruani tuajin, pastaj Send Message.
Timed: fshihet vetë. Until dismissed: shtypni Hide Message.
Read: shfaqet kur folësi prek mesazhin.'),
            @('5. Mesazhe të planifikuara', 'Scheduled dërgon mesazhin në orën që zgjidhni, sot.
Programi duhet të qëndrojë i hapur.'),
            @('6. Zoom', 'Përdorni butonat e Zoom.
Për të lëvizur dritaren: fillimisht klikoni mbi të,
pastaj 2nd Screen Right ose 2nd Screen Left.'),
            @('7. Ekrani i tabletit', 'Shiriti lart tregon baterinë, karikimin dhe ekranin; shigjeta i kontrollon përsëri.
Screen ON / OFF e ndezin dhe fikin ekranin.
Remote Tablet e shfaq në PC.'),
            @('8. Probleme', 'Not connected: kontrolloni Wi-Fi dhe shtypni Test Connection.
Nuk shfaqet ekrani: porti i Wireless debugging mund të ketë ndryshuar.
Nëse vazhdon: Logs > Send logs.')
        )
    }
    RO = @{
        SetupTitle = 'Ghid de configurare'
        UserTitle = 'Ghid de utilizare'
        Prev = 'Înapoi'
        Next = 'Înainte'
        Close = 'Închide'
        Pdf = 'Ghid complet cu imagini (PDF)'
        Setup = @(
            @('1. Ce aveți nevoie', 'Un PC cu Windows și o tabletă Android cu MacroDroid.
Ambele în aceeași rețea Wi-Fi.
Zoom pe PC, dacă vreți să îl controlați de aici.
Muzica: cântările de pe jw.org sau fișierele dvs. MP3.'),
            @('2. Conectarea tabletei', 'Activați macrocomenzile MacroDroid cu HTTP Server.
Settings > General: scrieți IP-ul și portul tabletei (de obicei 8080).
Save, apoi Test Connection: sus apare Connected.'),
            @('3. Ecranul tabletei', 'Settings > Scrcpy: urmați pașii din pagină.
Asociați tableta o singură dată cu codul.
Scrieți portul, apăsați Connect, apoi Test și Save.'),
            @('4. Zoom', 'Settings > PC Zoom sau Tablet Zoom: lipiți linkul întrunirii.
Testați fiecare buton, apoi bifați Enable.'),
            @('5. Muzica', 'Settings > Media: alegeți limba, apoi Download songs from jw.org.
Sau Add MP3 Files.
Play All le redă în ordine aleatorie până la Stop.'),
            @('6. Orele întrunirilor', 'Settings > Media: alegeți ora din timpul săptămânii și din weekend.
Bifați "Stop the music automatically".
Opțional: pornire automată cu câteva minute înainte.'),
            @('7. Ce se afișează', 'Fiecare secțiune are "Show on main window".
Fiecare buton are "Enable". Numele se pot schimba.
Settings > General > Setup wizard reia configurarea.'),
            @('8. Gata', 'Settings > General: pornire cu Windows, PC-ul să nu adoarmă.
Settings > Backup & Restore: apăsați Backup Now.
Vedeți acum cum se folosește la întrunire.')
        )
        User = @(
            @('1. Înainte de întrunire', 'Porniți tableta și verificați că MacroDroid rulează.
Sus trebuie să apară Connected.
Intrați pe Zoom și porniți muzica.'),
            @('2. Muzica', 'Play All pornește, Stop oprește.
Cât timp cântă muzica, Stop arată ora opririi automate.
În ultimele 30 de secunde: Keep playing, +1 min sau Stop now.'),
            @('3. Cronometru', 'Start, Pause și Reset controlează cronometrul de pe tabletă.
Săgeata rotundă citește din nou timpul.
Și vorbitorul îl poate folosi pe tabletă: atingere pentru start,
ținut apăsat pentru resetare, tras pentru mutare.'),
            @('4. Mesaje', 'Apăsați un mesaj rapid sau scrieți unul, apoi Send Message.
Timed: dispare singur. Until dismissed: apăsați Hide Message.
Read: apare când vorbitorul atinge mesajul.'),
            @('5. Mesaje programate', 'Scheduled trimite mesajul la ora aleasă, astăzi.
Programul trebuie să rămână deschis.'),
            @('6. Zoom', 'Folosiți butoanele Zoom.
Pentru a muta fereastra: întâi clic pe ea,
apoi 2nd Screen Right sau 2nd Screen Left.'),
            @('7. Ecranul tabletei', 'Bara de sus arată bateria, încărcarea și ecranul; săgeata verifică din nou.
Screen ON / OFF aprind și sting ecranul.
Remote Tablet îl afișează pe PC.'),
            @('8. Probleme', 'Not connected: verificați Wi-Fi și apăsați Test Connection.
Nu apare ecranul: portul Wireless debugging s-a schimbat poate.
Dacă persistă: Logs > Send logs.')
        )
    }
    FR = @{
        SetupTitle = 'Guide de configuration'
        UserTitle = 'Guide d''utilisation'
        Prev = 'Précédent'
        Next = 'Suivant'
        Close = 'Fermer'
        Pdf = 'Guide complet illustré (PDF)'
        Setup = @(
            @('1. Ce qu''il vous faut', 'Un PC Windows et une tablette Android avec MacroDroid.
Les deux sur le même Wi-Fi.
Zoom sur le PC, si vous voulez le piloter d''ici.
Musique : les cantiques de jw.org ou vos fichiers MP3.'),
            @('2. Connexion de la tablette', 'Activez vos macros MacroDroid avec HTTP Server.
Settings > General : saisissez l''IP et le port (souvent 8080).
Save, puis Test Connection : Connected apparaît en haut.'),
            @('3. Écran de la tablette', 'Settings > Scrcpy : suivez les étapes de la page.
Associez la tablette une fois avec le code.
Saisissez le port, Connect, puis Test et Save.'),
            @('4. Zoom', 'Settings > PC Zoom ou Tablet Zoom : collez le lien de la réunion.
Testez chaque bouton avant de cocher Enable.'),
            @('5. Musique', 'Settings > Media : choisissez la langue, puis Download songs from jw.org.
Ou Add MP3 Files.
Play All les joue dans un ordre aléatoire jusqu''à Stop.'),
            @('6. Heures des réunions', 'Settings > Media : choisissez l''heure en semaine et le week-end.
Cochez "Stop the music automatically".
En option : démarrage automatique quelques minutes avant.'),
            @('7. Ce qui est affiché', 'Chaque section a "Show on main window".
Chaque bouton a "Enable". Les noms sont modifiables.
Settings > General > Setup wizard relance la configuration.'),
            @('8. C''est prêt', 'Settings > General : démarrer avec Windows, garder le PC éveillé.
Settings > Backup & Restore : Backup Now.
Voyez maintenant l''utilisation pendant la réunion.')
        )
        User = @(
            @('1. Avant la réunion', 'Allumez la tablette et vérifiez que MacroDroid tourne.
Connected doit apparaître en haut.
Rejoignez Zoom et lancez la musique.'),
            @('2. Musique', 'Play All démarre, Stop arrête.
Pendant la musique, Stop indique l''heure de l''arrêt automatique.
Les 30 dernières secondes : Keep playing, +1 min ou Stop now.'),
            @('3. Chronomètre', 'Start, Pause et Reset pilotent le chronomètre de la tablette.
La flèche ronde relit le temps.
L''orateur peut aussi l''utiliser sur la tablette : toucher pour démarrer,
appui long pour remettre à zéro, glisser pour déplacer.'),
            @('4. Messages', 'Choisissez un message rapide ou écrivez-en un, puis Send Message.
Timed : il disparaît seul. Until dismissed : Hide Message.
Read : affiché quand l''orateur touche le message.'),
            @('5. Messages programmés', 'Scheduled envoie le message à l''heure choisie, aujourd''hui.
Le programme doit rester ouvert.'),
            @('6. Zoom', 'Utilisez les boutons Zoom.
Pour déplacer la fenêtre : cliquez d''abord dessus,
puis 2nd Screen Right ou 2nd Screen Left.'),
            @('7. Écran de la tablette', 'La barre du haut montre batterie, charge et écran ; la flèche revérifie.
Screen ON / OFF allument et éteignent l''écran.
Remote Tablet l''affiche sur le PC.'),
            @('8. Problèmes', 'Not connected : vérifiez le Wi-Fi puis Test Connection.
Pas d''écran : le port Wireless debugging a peut-être changé.
Si cela persiste : Logs > Send logs.')
        )
    }
}
