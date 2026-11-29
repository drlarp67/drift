# Drift installieren

[English guide](INSTALL.md)

Den Windows-PC brauchst du nur **einmal** (und mit kostenloser Apple-ID alle 7 Tage wieder).
Alles andere passiert am iPhone.

## 1. Am PC

### Weg A: Installer (empfohlen)

1. **`Drift-Installer.zip`** aus dem [neuesten Release](https://github.com/Leo3ing/drift/releases/latest) laden.
2. Entpacken und **`Install Drift.bat`** doppelklicken.
3. Der Installer:
   - prüft den Apple-Treiber (fehlt er, öffnet sich der iTunes-Download, nimm **iTunes von apple.com**, nicht aus dem Microsoft Store)
   - installiert [iloader](https://iloader.app), falls nötig (kostenlos, Open Source)
   - lädt die neueste `Drift.ipa` in deinen *Downloads*-Ordner und kopiert den Pfad in die Zwischenablage
   - öffnet iloader

### Weg B: von Hand

1. [iTunes für Windows](https://www.apple.com/itunes/download/win64) und [iloader](https://iloader.app) installieren.
2. `Drift.ipa` aus dem [neuesten Release](https://github.com/Leo3ing/drift/releases/latest) laden.

### Dann in iloader

1. iPhone per USB anschließen, entsperren, **Vertrauen** tippen.
2. Mit deiner Apple-ID anmelden (nur beim ersten Mal).
3. **Import IPA** klicken und `Drift.ipa` auswählen.
4. Warten, bis die Installation fertig ist.

## 2. Am iPhone

1. Falls Drift nicht startet: **Einstellungen → Allgemein → VPN & Geräteverwaltung** → deine Apple-ID → **Vertrauen**.
2. **Drift öffnen.** Der Einrichtungs-Assistent führt dich durch:
   - **Entwicklermodus**: *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* → an, neu starten, **Aktivieren** tippen
   - **LocalDevVPN**: aus dem App Store laden, über den Knopf in Drift einmal öffnen und das VPN erlauben. Danach schaltet Drift es selbst an.
   - **Pairing-Datei**: **Von SideStore holen** (falls SideStore installiert ist) oder Datei importieren (siehe FAQ)
3. Fertig! Ort wählen → **Teleportieren**. Der rote Knopf **Spoofing stoppen** holt dein echtes GPS zurück.

## FAQ

**Brauche ich WLAN?**
Am einfachsten startest du im WLAN. Ohne WLAN zeigt Drift *Mit mobilen Daten starten* und führt dich durch einen
kurzen Flugmodus-Trick.

**Warum ist LocalDevVPN eine eigene App?**
Apps mit eigenem VPN brauchen eine Sonderberechtigung, die Apple nur mit bezahltem Entwickler-Account vergibt.
LocalDevVPN ist gratis, und Drift schaltet es automatisch an.

**Nach 7 Tagen startet die App nicht mehr.**
Mit kostenloser Apple-ID laufen selbst installierte Apps 7 Tage. Installer nochmal starten (oder *Import IPA* in iloader).
Einstellungen und Pairing-Datei bleiben erhalten.

**iloader meldet „Developer error 1102: This Apple Account cannot be used for development“.**
Apple erlaubt Entwicklung nicht mit allen Accounts (z. B. Accounts unter 18 oder eingeschränkte Kinder-Accounts).
Nimm eine andere Apple-ID, die das darf, mit Erlaubnis des Besitzers.

**Woher bekomme ich eine Pairing-Datei ohne SideStore?**
Per USB mit [idevice_pair](https://github.com/jkcoxson/idevice_pair) erstellen (*RPPairing* für iOS 17.4+),
in die Dateien-App legen und im Assistenten importieren. Behandle die Datei wie ein Passwort und teile sie nie.

**Der Standort springt zurück.**
Drift im Hintergrund laufen lassen (nicht wegwischen) und LocalDevVPN verbunden lassen.
