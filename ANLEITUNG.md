# Schach-Meister auf dein iPhone bringen – Anleitung für Windows

Hallo Benedict! Diese Anleitung ist nur für dich und deinen Windows-PC.
Du musst **nichts programmieren**. Du klickst nur.
Alles ist **komplett kostenlos**. Du brauchst **keinen** bezahlten Apple-Account.

**Das Wichtigste zuerst:**

- 🔌 **Nur beim allerersten Mal** brauchst du ein Kabel zwischen iPhone und PC.
  Dein normales USB-C-Ladekabel vom iPhone 15 reicht, wenn es Daten übertragen kann
  (das Original-Kabel kann das).
- 📶 **Danach geht alles über WLAN**, ohne Kabel.
- ⏰ Die App muss alle **7 Tage** kurz erneuert werden. Das ist bei kostenlosen
  Apps normal und dauert mit WLAN nur ein paar Klicks. Dein Spielfortschritt
  bleibt dabei erhalten.
- 🔐 **Gib dein Apple-ID-Passwort niemals an andere Menschen** – auch nicht an mich.
  Du tippst es nur selbst in das Programm AltServer auf deinem eigenen PC ein.

**So funktioniert es, ganz einfach erklärt:**
Ein Apple-Computer bei der Firma GitHub baut die App kostenlos für dich
(Schritt 1). Danach bringt das kostenlose Programm AltStore die App auf dein
iPhone (Schritt 2). Du selbst programmierst gar nichts.

Am einfachsten: Öffne die Datei **START-HIER.html** per Doppelklick.
Dort steht alles als Checkliste mit klickbaren Links.

---

## Schritt 0: ZIP entpacken (2 Minuten)

1. Lade die Datei `Schach-Meister-iOS.zip` herunter.
2. Klicke mit der **rechten Maustaste** darauf.
3. Klicke auf **„Alle extrahieren …“** und dann auf **„Extrahieren“**.
4. Jetzt hast du einen Ordner mit den App-Dateien. Merke dir, wo er ist
   (meist im Ordner „Downloads“).

## Schritt 1: GitHub baut die App für dich (ca. 10 Minuten, nur Klicken)

GitHub ist eine kostenlose Internet-Seite. Dort steht ein Apple-Computer,
der deine App baut. Das ist kein Programmieren, nur Hochladen und Klicken.

1. Gehe auf **https://github.com** und klicke oben rechts auf **„Sign up“**.
2. Erstelle ein kostenloses Konto mit deiner E-Mail-Adresse.
   (Wenn du schon ein GitHub-Konto hast, klicke auf „Sign in“ und melde dich an.)
3. Klicke oben rechts auf das **Plus-Zeichen (+)** und dann auf **„New repository“**.
   Ein „Repository“ ist einfach ein Ordner im Internet.
4. Bei „Repository name“ schreibe: `schach-meister`
5. Wähle **„Public“**. Das heißt: Jeder kann die App-Dateien sehen, aber
   **keine** persönlichen Daten von dir – in den Dateien steht kein Passwort.
   Dafür ist das Bauen unbegrenzt kostenlos.
6. Klicke unten auf den grünen Knopf **„Create repository“**.
7. Klicke auf **„uploading an existing file“** (steht in der Mitte der Seite).
   Oder klicke auf **„Add file“** und dann auf **„Upload files“**.
8. Öffne jetzt auf deinem PC den entpackten Ordner aus Schritt 0.
9. Markiere **alles darin** (Taste **Strg + A**) und ziehe es mit der Maus
   in das GitHub-Fenster im Browser. Wichtig: Ziehe den **Inhalt** des Ordners
   hinein, nicht die ZIP-Datei selbst. Auch der Ordner `.github` muss mit –
   er enthält die Bau-Anleitung für den Apple-Computer.
10. Warte, bis alle Dateien hochgeladen sind.
11. Klicke unten auf den grünen Knopf **„Commit changes“**.
12. Klicke oben auf den Reiter **„Actions“**.
13. Wenn GitHub fragt, ob du Workflows erlauben willst, klicke auf den grünen
    Knopf **„I understand my workflows, go ahead and enable them“**.
    (Das heißt nur: „Ja, der Apple-Computer darf bauen.“)
14. Klicke links auf **„Schach-Meister IPA bauen“**.
15. Klicke rechts auf **„Run workflow“** und dann auf den grünen Knopf
    **„Run workflow“**. Das ist der Start-Knopf. 🎬
16. Warte ungefähr **5 bis 10 Minuten**. Lade die Seite ab und zu neu
    (Taste **F5**). Ein gelber Punkt heißt „läuft“, ein grüner Haken heißt „fertig“.
17. Wenn der grüne Haken da ist: Klicke auf den fertigen Lauf.
    Ganz unten bei **„Artifacts“** findest du **„Schach-Meister-IPA“**.
    Klicke darauf, um sie auf deinen PC herunterzuladen.
    Das ist eine ZIP-Datei, darin liegt die Datei `Schach-Meister.ipa`.
    Entpacke sie wie in Schritt 0.
    **Tipp:** Rechts auf der Startseite deines Repositorys steht auch
    **„Releases“**. Dort kannst du die `Schach-Meister.ipa` direkt
    herunterladen – auch mit dem iPhone in Safari. Das ist später praktisch.

Die Datei `Schach-Meister.ipa` ist deine fertige App.
Jetzt muss sie nur noch aufs iPhone.

## Schritt 2: AltStore auf Windows einrichten (einmalig, ca. 15 Minuten)

AltStore ist ein kostenloses Programm. Es installiert deine App auf dem iPhone
und erneuert sie alle 7 Tage über WLAN. Das ist unser Hauptweg.

### 2a. iTunes und iCloud von Apple installieren

AltStore braucht zwei kostenlose Apple-Programme auf deinem PC.
**Wichtig:** Sie müssen von der **Apple-Internetseite** kommen,
**nicht** aus dem Microsoft Store. Die Store-Versionen funktionieren nicht.

1. Lade **iTunes für Windows** von Apple herunter:
   https://www.apple.com/de/itunes/ – dort auf „Windows“ klicken.
   Falls du iTunes schon aus dem Microsoft Store hast: erst deinstallieren,
   dann die Version von Apple installieren.
2. Lade **iCloud für Windows** von Apple herunter:
   https://support.apple.com/de-de/HT204283
   Auch hier gilt: nicht die Microsoft-Store-Version.
3. Installiere beide Programme (immer „Weiter“ klicken).
   Du musst dich in iCloud nicht unbedingt anmelden.

### 2b. AltServer installieren

1. Gehe auf **https://altstore.io** und lade **AltServer für Windows** herunter.
2. Entpacke die ZIP-Datei und installiere AltServer (Doppelklick, „Weiter“).
3. Starte AltServer. Es erscheint ein kleines Symbol unten rechts
   neben der Uhr (Taskleiste). Wenn du es nicht siehst, klicke auf den
   kleinen Pfeil **^** unten rechts – dort verstecken sich Symbole.

### 2c. iPhone einmalig mit Kabel verbinden

1. Verbinde dein iPhone 15 mit dem **USB-C-Kabel** mit dem PC.
2. Auf dem iPhone erscheint „Diesem Computer vertrauen?“.
   Tippe auf **„Vertrauen“** und gib deinen iPhone-Code ein.
3. Öffne **iTunes** auf dem PC. Klicke oben links auf das kleine
   **iPhone-Symbol**.
4. Setze den Haken bei **„Mit diesem iPhone über WLAN synchronisieren“**.
   Das ist der wichtigste Haken: Danach geht alles ohne Kabel.
5. Klicke auf **„Anwenden“** oder **„Synchronisieren“** und warte kurz.

### 2d. AltStore auf das iPhone installieren

1. Klicke unten rechts auf das **AltServer-Symbol** (neben der Uhr).
2. Klicke auf **„Install AltStore“** und dann auf den Namen deines iPhones.
3. Jetzt fragt AltServer nach deiner **Apple-ID und deinem Passwort**.
   Das ist normal: Apple muss wissen, dass die App für dich ist.
   Tippe beides **selbst** ein. Niemand sonst darf dein Passwort bekommen.
   - Wenn du die Zwei-Faktor-Anmeldung hast und es nicht klappt, erstelle ein
     **App-spezifisches Passwort**: Gehe auf https://appleid.apple.com,
     melde dich an, gehe zu „Anmelden und Sicherheit“ →
     „App-spezifische Passwörter“ → „Passwort generieren“.
     Dieses Passwort nimmst du dann statt deines normalen Passworts.
4. Warte 1–2 Minuten. Auf deinem iPhone erscheint die App **AltStore**.

### 2e. Auf dem iPhone erlauben (zwei Einstellungen)

1. Öffne auf dem iPhone **Einstellungen → Allgemein → VPN & Geräteverwaltung**.
2. Tippe auf deine Apple-ID und dann auf **„Vertrauen“**.
3. Öffne **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus**.
4. Schalte den **Entwicklermodus ein**. Das iPhone startet neu.
   Danach noch einmal mit **„Einschalten“** bestätigen.
   (Wenn du „Entwicklermodus“ nicht findest: Er erscheint erst, nachdem
   AltStore installiert wurde. Starte das iPhone einmal neu und schaue dann
   noch einmal nach.)

### 2f. Schach-Meister installieren

1. Bringe die Datei `Schach-Meister.ipa` auf dein iPhone.
   Am einfachsten: Öffne auf dem iPhone in **Safari** deine GitHub-Seite,
   gehe zu **„Releases“** und lade die `Schach-Meister.ipa` herunter.
   Sie liegt dann in der App **„Dateien“** unter „Downloads“.
   Oder: Lade sie am PC in iCloud Drive hoch und öffne sie am iPhone in „Dateien“.
2. Öffne auf dem iPhone die App **AltStore**.
3. Tippe unten auf **„My Apps“** und oben auf das **Plus (+)**.
4. Wähle die Datei `Schach-Meister.ipa` aus.
5. Warte kurz. Danach ist **Schach-Meister** auf deinem Home-Bildschirm. ♞🎉
6. Du kannst das Kabel jetzt abziehen.

## Schritt 3: Alle 7 Tage erneuern – ohne Kabel, über WLAN

Die kostenlose Installation läuft nach 7 Tagen ab. Das ist von Apple so
gewollt. Erneuern ist einfach:

1. PC einschalten. **AltServer muss laufen** (Symbol unten rechts neben der Uhr).
   Falls nicht: AltServer aus dem Startmenü starten.
2. iPhone und PC müssen im **gleichen WLAN** sein.
3. Öffne auf dem iPhone **AltStore → My Apps**.
4. Tippe auf **„Refresh All“**. Fertig – wieder 7 Tage gültig.
   Dein Spielfortschritt bleibt erhalten.

**Noch einfacher:** In AltStore unter „Settings“ gibt es
„Background Refresh“. Wenn das an ist und AltServer auf dem PC läuft,
erneuert sich die App von allein, wenn iPhone und PC im gleichen WLAN sind.

**Wichtig zu wissen:**

- Mit einer kostenlosen Apple-ID gehen höchstens **3 selbst installierte Apps**
  gleichzeitig. AltStore zählt als eine davon. Schach-Meister ist die zweite.
  Eine dritte geht noch, mehr nicht.
- Wenn die App nach 7 Tagen nicht erneuert wurde, startet sie nicht mehr.
  Keine Panik: Einfach wie oben erneuern, dann geht sie wieder.
  Dein Fortschritt ist noch da.

---

## Alternative: Sideloadly (mit Kabel, auch kostenlos)

Wenn AltStore bei dir nicht klappt, geht auch **Sideloadly**:

1. Lade Sideloadly kostenlos von **https://sideloadly.io** herunter und
   installiere es. (iTunes und iCloud von Apple brauchst du auch hier,
   siehe Schritt 2a.)
2. iPhone per USB-C-Kabel an den PC, auf dem iPhone „Vertrauen“ tippen.
3. Sideloadly öffnen, die Datei `Schach-Meister.ipa` in das Fenster ziehen.
4. Deine Apple-ID eintippen (nur selbst, niemandem schicken) und auf
   **„Start“** klicken.
5. Auf dem iPhone wie in Schritt 2e vertrauen und Entwicklermodus einschalten.
6. Nach 7 Tagen: iPhone wieder per Kabel anschließen und in Sideloadly
   erneut auf „Start“ klicken. Darum ist AltStore bequemer: Dort geht das
   Erneuern ohne Kabel über WLAN.

## Wenn etwas hakt

| Problem | Lösung |
|---|---|
| AltServer-Symbol nicht sichtbar | Unten rechts auf den Pfeil **^** klicken. Oder AltServer im Startmenü neu starten. |
| iPhone wird nicht angezeigt | Kabel abziehen und wieder einstecken. Auf dem iPhone „Vertrauen“ tippen. iTunes öffnen und schauen, ob das iPhone dort erscheint. |
| „Entwicklermodus“ fehlt in den Einstellungen | Erst AltStore installieren (Schritt 2d), dann iPhone neu starten, dann unter Datenschutz & Sicherheit schauen. |
| App startet nicht / „nicht vertrauenswürdiger Entwickler“ | Einstellungen → Allgemein → VPN & Geräteverwaltung → deiner Apple-ID vertrauen. |
| App geht nach 7 Tagen nicht mehr | Normal. AltStore öffnen → My Apps → „Refresh All“ (PC an, gleiches WLAN). |
| Erneuern über WLAN geht nicht | Läuft AltServer auf dem PC? Gleiches WLAN? In iTunes den Haken „über WLAN synchronisieren“ gesetzt (Schritt 2c)? Windows-Firewall: AltServer erlauben, wenn gefragt wird. |
| GitHub-Actions-Lauf ist rot (Fehler) | Auf den Lauf klicken und die rote Stelle anschauen. Mach einen Screenshot und zeig ihn Muse – dann finden wir den Fehler zusammen. |
| Heruntergeladene IPA ist eine ZIP | Das ist das „Artifact“. Entpacken (rechte Maustaste → Alle extrahieren), darin liegt `Schach-Meister.ipa`. Oder direkt unter „Releases“ herunterladen. |
| Apple-ID-Anmeldung klappt nicht | App-spezifisches Passwort erstellen (siehe Schritt 2d) und damit versuchen. |

## Anhang: Weg mit Mac (nur kurz, du hast keinen Mac)

Falls du irgendwann einen Mac hast: Xcode kostenlos aus dem Mac App Store
laden, Projekt öffnen, in den Xcode-Einstellungen unter „Apple Accounts“
mit der eigenen Apple-ID anmelden, bei „Signing & Capabilities“ das
„Personal Team“ wählen, Bundle-ID eindeutig machen
(z. B. `de.benedict.schachmeister`), iPhone per Kabel anschließen,
Entwicklermodus einschalten und auf den ▶-Knopf drücken.
Auch dort gilt: kostenlos, aber alle 7 Tage erneut ▶ drücken.
Fortschritt bleibt erhalten. Kein bezahlter Developer-Account nötig.

---

Viel Spaß, Benedict! Starte in der App mit dem **Einstufungstest**
im Training und danach mit dem **Tag-1-Plan**. ♞
