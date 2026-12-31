// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Showdown';

  @override
  String get landingTagline => 'Texas Hold\'em für deine private Runde.';

  @override
  String get landingCodeLabel => 'Tisch-Link oder Code';

  @override
  String get landingCodePlaceholder =>
      'https://example.com/t/k7m2p9xq4w oder k7m2p9xq4w';

  @override
  String get landingJoin => 'Tisch öffnen';

  @override
  String get landingInvalidCode =>
      'Das sieht nicht wie ein Tisch-Link oder Code aus.';

  @override
  String landingServerVersion(String version) {
    return 'Server $version';
  }

  @override
  String get landingSource => 'Quellcode auf GitHub';

  @override
  String landingCreatedBy(String author) {
    return 'Erstellt von $author';
  }

  @override
  String get notFoundTitle => 'Seite nicht gefunden';

  @override
  String get notFoundBody => 'Unter dieser Adresse gibt es nichts.';

  @override
  String get notFoundHome => 'Zurück zum Start';

  @override
  String get themeToggle => 'Helles/dunkles Design umschalten';

  @override
  String get languageToggle => 'Sprache wechseln';

  @override
  String get languageEnglish => 'Englisch';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get joinTitle => 'Tisch beitreten';

  @override
  String joinSeats(int seated, int max) {
    return '$seated von $max Plätzen belegt';
  }

  @override
  String get joinStateWaiting => 'Wartet auf Spieler';

  @override
  String get joinStateRunning => 'Läuft';

  @override
  String get joinStatePaused => 'Pausiert';

  @override
  String get joinStateEnded => 'Beendet';

  @override
  String joinBlinds(String small, String big) {
    return 'Blinds $small/$big';
  }

  @override
  String get joinNameLabel => 'Dein Name';

  @override
  String get joinNamePlaceholder => '1-20 Zeichen';

  @override
  String get joinPasswordLabel => 'Tisch-Passwort';

  @override
  String get joinButton => 'Mitspielen';

  @override
  String get spectateButton => 'Zuschauen';

  @override
  String get joinNameInvalid => '1-20 Buchstaben, Ziffern, Leerzeichen, _ - .';

  @override
  String get joinPasswordRequired => 'Bitte das Tisch-Passwort eingeben.';

  @override
  String get joinLoadFailed => 'Dieser Tisch konnte nicht geladen werden.';

  @override
  String get joinTableEnded => 'Dieser Tisch ist beendet.';

  @override
  String get joinClosed => 'Der Beitritt ist an diesem Tisch geschlossen.';

  @override
  String get joinSpectatorsOff =>
      'Zuschauer sind an diesem Tisch nicht erlaubt.';

  @override
  String get tableNotFound => 'Tisch nicht gefunden';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get errWrongPassword => 'Falsches Passwort';

  @override
  String get errNameTaken => 'Dieser Name ist schon vergeben';

  @override
  String get errTableFull => 'Der Tisch ist voll';

  @override
  String get errJoinsClosed => 'Der Beitritt ist geschlossen';

  @override
  String get errTableEnded => 'Der Tisch ist beendet';

  @override
  String get errInvalidName => 'Ungültiger Name';

  @override
  String get errSpectatorsDisabled => 'Zuschauer sind nicht erlaubt';

  @override
  String get errRateLimited =>
      'Zu viele Anfragen, bitte gleich noch einmal versuchen';

  @override
  String errGeneric(String message) {
    return 'Etwas ist schiefgelaufen: $message';
  }

  @override
  String get errNotYourTurn => 'Du bist nicht am Zug';

  @override
  String get errIllegalAction => 'Diese Aktion ist gerade nicht erlaubt';

  @override
  String get errAmountOutOfRange => 'Betrag außerhalb des erlaubten Bereichs';

  @override
  String handNumber(int number) {
    return 'Hand #$number';
  }

  @override
  String blindsShort(String small, String big) {
    return 'Blinds $small/$big';
  }

  @override
  String get connConnected => 'Verbunden';

  @override
  String get connConnecting => 'Verbinde...';

  @override
  String connReconnecting(int attempt) {
    return 'Verbinde neu... (Versuch $attempt)';
  }

  @override
  String get connDisconnected => 'Getrennt';

  @override
  String get replacedTitle => 'Anderswo verbunden';

  @override
  String get replacedBody =>
      'Dieser Platz wird jetzt von einer anderen Verbindung genutzt.';

  @override
  String get reconnectHere => 'Hier neu verbinden';

  @override
  String get kickedTitle => 'Vom Tisch entfernt';

  @override
  String get kickedBody => 'Der Admin hat dich von diesem Tisch entfernt.';

  @override
  String get sessionExpiredTitle => 'Sitzung abgelaufen';

  @override
  String get sessionExpiredBody =>
      'Deine Sitzung ist nicht mehr gültig. Bitte tritt erneut bei.';

  @override
  String get tableEndedTitle => 'Tisch beendet';

  @override
  String get finalStandings => 'Endstand';

  @override
  String get backToJoin => 'Zurück zur Tischseite';

  @override
  String get newRoundTitle => 'Neue Runde gestartet';

  @override
  String get newRoundBody =>
      'Der Host hat an diesem Tisch eine neue Runde eröffnet. Dein Platz bleibt deiner.';

  @override
  String get backToTable => 'Zurück zum Tisch';

  @override
  String get lastRoundTitle => 'Letzte Runde';

  @override
  String lastRoundHands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hände',
      one: '1 Hand',
    );
    return '$_temp0';
  }

  @override
  String get thisRound => 'Diese Runde';

  @override
  String get serverRestarting =>
      'Der Server startet neu, gleich geht es weiter...';

  @override
  String get leave => 'Verlassen';

  @override
  String get leaveConfirmTitle => 'Tisch verlassen?';

  @override
  String get leaveConfirmBody =>
      'Dein Platz wird frei. Läuft gerade eine Hand, passt du.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get accountSignInTitle => 'Anmelden';

  @override
  String get accountSignInBody =>
      'Dein Profil behält deine Statistik über Tische hinweg. Du kannst jederzeit als Gast spielen.';

  @override
  String get accountCreateTitle => 'Profil anlegen';

  @override
  String get accountCreateBody =>
      'Name und Passwort genügen. Keine E-Mail, nichts zu bestätigen — stattdessen bekommst du einen Wiederherstellungscode.';

  @override
  String get accountHandle => 'Name (a–z, 0–9, _)';

  @override
  String get accountPassword => 'Passwort (mindestens 8 Zeichen)';

  @override
  String get accountSignIn => 'Anmelden';

  @override
  String get accountCreate => 'Profil anlegen';

  @override
  String get accountNeedOne => 'Noch kein Profil? Jetzt anlegen';

  @override
  String get accountHaveOne => 'Schon ein Profil? Anmelden';

  @override
  String get accountMissingFields => 'Bitte beide Felder ausfüllen.';

  @override
  String get accountHandleTaken => 'Dieser Name ist vergeben.';

  @override
  String get accountBadCredentials => 'Name oder Passwort stimmt nicht.';

  @override
  String get accountsOff => 'Diese Instanz hat keine Spielerprofile.';

  @override
  String get revokedNeedsApp =>
      'Du brauchst die Revoked-App auf deinem Handy oder auf diesem Gerät.';

  @override
  String get revokedScan =>
      'Scanne diesen Code mit deinem Handy und bestätige in der Revoked-App.';

  @override
  String get revokedScanElsewhere =>
      'Ist Revoked auf einem anderen Gerät? Scanne den Code dort.';

  @override
  String get revokedOpenHere => 'Revoked hier öffnen';

  @override
  String get revokedServerChange => 'Ändern';

  @override
  String revokedServerUseDefault(String server) {
    return '$server verwenden';
  }

  @override
  String get revokedWrongServer =>
      'Deine Revoked-App ist bei einem anderen Server angemeldet. Ändere den Server hier und versuche es erneut.';

  @override
  String get revokedBack => 'Zurück';

  @override
  String get revokedOnlyBody =>
      'Ein Profil behält deine Statistik über alle Tische. Du meldest dich mit Revoked an, ohne Passwort. Als Gast kannst du immer mitspielen.';

  @override
  String get revokedInBrowser => 'Ohne App: im Browser weiter';

  @override
  String get accountByPassword => 'Mit bisherigem Passwort anmelden';

  @override
  String get accountByRevoked => 'Mit Revoked anmelden';

  @override
  String get revokedOr => 'oder';

  @override
  String get revokedServerLabel => 'Dein revoked-Server';

  @override
  String get revokedServerHint => 'revoked.example';

  @override
  String get revokedServerBody =>
      'Jeder revoked-Server funktioniert — gib die Adresse deines Servers ein.';

  @override
  String get revokedServerUse => 'Diesen Server verwenden';

  @override
  String get revokedContinue => 'Weiter';

  @override
  String revokedCheckCode(String code) {
    return 'Bestätige die Anfrage mit $code.';
  }

  @override
  String get revokedChooseTitle => 'Namen wählen';

  @override
  String revokedChooseBody(String server) {
    return '$server hat für dich gebürgt. Wähle den Namen, unter dem du hier spielst — ein Passwort brauchst du nicht.';
  }

  @override
  String get revokedFailed =>
      'Die Anmeldung wurde nicht abgeschlossen. Bitte versuche es erneut.';

  @override
  String get revokedDeclined => 'Die Anmeldung wurde abgelehnt.';

  @override
  String get revokedExpired =>
      'Die Anmeldung hat zu lange gedauert. Bitte starte sie neu.';

  @override
  String get nowPlayingOpen => 'Link zum Tisch';

  @override
  String get nowPlayingTitle => 'Dein Tisch, in deinem Vault';

  @override
  String get nowPlayingBody =>
      'Showdown kann einen Eintrag in deinem Revoked-Vault pflegen, der sagt, an welchem Tisch du sitzt. Du bekommst einen Link, den du überall einfügen kannst — er zeigt immer auf den Tisch, an dem du gerade sitzt, und wird still, wenn du aufstehst.';

  @override
  String get nowPlayingConnect => 'Vault verbinden';

  @override
  String get nowPlayingConnectTitle => 'Vault verbinden';

  @override
  String get nowPlayingLinkLabel => 'Dein Link';

  @override
  String get nowPlayingCopy => 'Link kopieren';

  @override
  String get nowPlayingCopied => 'Link kopiert.';

  @override
  String nowPlayingAt(String what) {
    return 'Gerade: $what';
  }

  @override
  String get nowPlayingIdle => 'An keinem Tisch';

  @override
  String get nowPlayingOff => 'Abschalten';

  @override
  String get nowPlayingOffBody =>
      'Der Link funktioniert nicht mehr und Showdown gibt die Verbindung auf. Der Eintrag bleibt in deinem Vault, denn er ist deiner.';

  @override
  String get nowPlayingYours =>
      'Eintrag und Link gehören dir: Du kannst Showdown pausieren, seine Rechte ändern oder den Link in deiner Revoked-App jederzeit zurücknehmen.';

  @override
  String get nowPlayingPaused =>
      'Du hast Showdown in deiner Revoked-App pausiert, der Eintrag wird darum nicht aktualisiert. Setze es dort fort, dann geht es weiter.';

  @override
  String get nowPlayingLapsed =>
      'Die Verbindung ist abgelaufen — sie hält 90 Tage. Verbinde erneut, um weiterzumachen.';

  @override
  String get nowPlayingNeedsRevoked =>
      'Melde dich mit Revoked an, um das zu nutzen: geschrieben wird in den Vault des Servers, mit dem du dich anmeldest.';

  @override
  String get nowPlayingNotPermitted =>
      'Showdown hat keinen eigenen Abschnitt bekommen, es gibt also nichts zu pflegen. Versuche es noch einmal und lass diesen Teil an.';

  @override
  String get nowPlayingFailed =>
      'Das ist nicht fertig geworden. Bitte versuche es noch einmal.';

  @override
  String get munkkiOpen => 'Pokerabende in Munkki';

  @override
  String get munkkiTitle => 'Pokerabende in Munkki';

  @override
  String get munkkiBody =>
      'Nach einem Pokerabend schickt Showdown deinem Munkki einen Rückblick: die Rangliste, den größten Pot, die besten Hände. Ob dein Huddle ihn sieht, entscheidest du auf deinem Handy.';

  @override
  String get munkkiPrivacy =>
      'Der Rückblick nennt alle am Tisch und ihre Chips. Er ist verschlüsselt: Nur das Handy, das diesen Code scannt, kann ihn lesen, der Server von Munkki nicht.';

  @override
  String get munkkiConnect => 'Munkki verbinden';

  @override
  String get munkkiScan =>
      'Scanne diesen Code mit deinem Handy und bestätige in Munkki.';

  @override
  String get munkkiScanElsewhere =>
      'Ist Munkki auf einem anderen Gerät? Scanne den Code dort.';

  @override
  String get munkkiOpenHere => 'Munkki hier öffnen';

  @override
  String get munkkiUnreachable =>
      'Munkki antwortet gerade nicht. Showdown versucht es weiter.';

  @override
  String get munkkiConnected => 'Verbunden. Deine Pokerabende gehen an Munkki.';

  @override
  String munkkiWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rückblicke sind noch unterwegs.',
      one: '1 Rückblick ist noch unterwegs.',
    );
    return '$_temp0';
  }

  @override
  String get munkkiGone =>
      'Munkki kennt diese Verbindung nicht mehr. Verbinde erneut, um weiterzumachen.';

  @override
  String get munkkiExpired =>
      'Dieser Code ist abgelaufen. Bitte verbinde erneut.';

  @override
  String get munkkiFailed =>
      'Das hat nicht geklappt. Bitte versuche es noch einmal.';

  @override
  String get munkkiOff => 'Trennen';

  @override
  String get munkkiOffBody =>
      'Wirklich trennen? Showdown schickt Munkki dann keine Rückblicke mehr. Was du schon geteilt hast, bleibt in Munkki.';

  @override
  String get muffinTitle => 'Muffin';

  @override
  String get muffinBody =>
      'In Muffin siehst du die Apps von kiunke.dev an einem Ort, meldest Fehler und verfolgst, was aus deinen Wünschen wird.';

  @override
  String get muffinPrivacy =>
      'An Muffin gehen dein Spielername, die Version von Showdown und dein Browser. Tische, Chats und Spielverläufe werden nicht übertragen.';

  @override
  String get muffinConnect => 'Mit Muffin verbinden';

  @override
  String get muffinCodeBody =>
      'Bestätige die Verbindung in Muffin. Ist Muffin auf einem anderen Gerät geöffnet, gib dort diesen Code ein. Er gilt 10 Minuten.';

  @override
  String get muffinOpenLink => 'Weiter in Muffin';

  @override
  String get muffinCopy => 'Code kopieren';

  @override
  String get muffinConnected => 'Dein Profil ist in Muffin verbunden.';

  @override
  String get muffinOff => 'Trennen';

  @override
  String get muffinOffBody =>
      'Wirklich trennen? Muffin löscht dann, was es über dieses Profil weiß. Deine Meldungen bleiben.';

  @override
  String get muffinSignIn =>
      'Melde dich an, um dein Profil mit Muffin zu verbinden.';

  @override
  String get muffinOffHere => 'Diese Instanz arbeitet nicht mit Muffin.';

  @override
  String get muffinUnreachable =>
      'Muffin antwortet gerade nicht. Bitte versuche es später noch einmal.';

  @override
  String get muffinRetry => 'Erneut versuchen';

  @override
  String get muffinFailed =>
      'Das hat nicht geklappt. Bitte versuche es noch einmal.';

  @override
  String get accountRecoveryTitle => 'Schreib das auf';

  @override
  String get accountRecoveryBody =>
      'Dieser Code ist der einzige Weg zurück in dein Profil, wenn du das Passwort vergisst. Er wird einmal gezeigt und nie wieder — es wird keine E-Mail verschickt.';

  @override
  String get accountRecoveryDone => 'Habe ich aufgeschrieben';

  @override
  String get accountRecoveryCopy => 'Code kopieren';

  @override
  String get accountSignOut => 'Abmelden';

  @override
  String get accountHandleLabel => 'Name';

  @override
  String get accountDisplayName => 'Angezeigt als';

  @override
  String get accountStatsSoon =>
      'Dein Profil markiert deinen Platz. Statistik, beste Hände und Erfolge folgen.';

  @override
  String get accountChangePassword => 'Passwort ändern';

  @override
  String get accountCurrentPassword => 'Aktuelles Passwort';

  @override
  String get accountNewPassword => 'Neues Passwort';

  @override
  String get accountSavePassword => 'Speichern';

  @override
  String get accountPasswordHint =>
      'Ein neues Passwort meldet deine anderen Geräte ab und gibt dir einen neuen Wiederherstellungscode.';

  @override
  String get accountMenu => 'Profil';

  @override
  String get accountMenuHint => 'Profil, Passwort und Abmelden';

  @override
  String get statsTitle => 'Deine Statistik';

  @override
  String get statsEmpty =>
      'Noch nichts — spiel angemeldet eine Hand, dann steht sie hier.';

  @override
  String get statsOpen => 'Statistik';

  @override
  String statsSince(String date) {
    return 'Dabei seit $date';
  }

  @override
  String get statsVolume => 'Gespielt';

  @override
  String get statsHands => 'Hände';

  @override
  String get statsMenuHint => 'Deine Hände, Ergebnisse und Spielweise';

  @override
  String get statsTabOverview => 'Überblick';

  @override
  String get statsTabHands => 'Hände';

  @override
  String statsOverHands(String hands, String tables) {
    return 'aus $hands Händen an $tables Tischen';
  }

  @override
  String get statsFirstHand => 'Erste Hand';

  @override
  String get statsBest => 'Bestwerte';

  @override
  String get statsBiggestPotHint =>
      'der ganze Pot, deine eigenen Chips mitgezählt';

  @override
  String get statsBestRoundHint =>
      'was am Ende eines Tisches für dich übrig war';

  @override
  String get statsRate => 'Gewinnrate';

  @override
  String get statsPer100Chips => 'Pro 100 Hände';

  @override
  String get statsBbHint =>
      'Ein Big Blind ist der große Pflichteinsatz am Tisch. In Big Blinds gerechnet lassen sich Tische mit unterschiedlichen Einsätzen vergleichen.';

  @override
  String get statsShowdownGroup => 'Showdowns';

  @override
  String get statsNoHandsYet => 'Noch keine Hand von dir ging bis zum Ende.';

  @override
  String get statsTables => 'Tische';

  @override
  String get statsRounds => 'Runden';

  @override
  String get statsMoney => 'Ergebnis';

  @override
  String get statsNet => 'Netto';

  @override
  String get statsNetBB => 'In Big Blinds';

  @override
  String get statsPer100 => 'Pro 100 Hände in BB';

  @override
  String get statsBiggestPot => 'Größter Pot';

  @override
  String get statsBiggestWin => 'Größte Hand';

  @override
  String get statsBestRound => 'Beste Runde';

  @override
  String get statsHandsWon => 'Hände gewonnen';

  @override
  String get statsRoundsWon => 'Runden gewonnen';

  @override
  String get statsPodiums => 'Top drei';

  @override
  String get statsTournaments => 'Turniere';

  @override
  String get statsStyle => 'Spielweise';

  @override
  String get statsVpip => 'Hand gespielt';

  @override
  String get statsShowdowns => 'Showdowns gewonnen';

  @override
  String get statsNoShowdown => 'Ohne Showdown gewonnen';

  @override
  String get statsFolded => 'Gepasst';

  @override
  String get statsAllIns => 'All-ins';

  @override
  String get statsHandClasses => 'Getroffene Hände';

  @override
  String statsShownOf(String shown) {
    return '$shown gezeigt';
  }

  @override
  String get statsTabAwards => 'Auszeichnungen';

  @override
  String get statsBestHands => 'Beste Hände';

  @override
  String get statsBiggestPots => 'Größte Pots';

  @override
  String statsHandAt(String table, String number) {
    return '$table · Hand $number';
  }

  @override
  String get statsMucked => 'nicht gezeigt';

  @override
  String get statsShownAtTable => 'gezeigt';

  @override
  String get statsAwardsAhead => 'Noch offen';

  @override
  String statsProgressOf(String progress, String goal) {
    return '$progress von $goal';
  }

  @override
  String get statsNoAwardsYet =>
      'Noch nichts erreicht — alle Meilensteine unten sind offen.';

  @override
  String get achRoyalFlushTitle => 'Royal Flush';

  @override
  String get achRoyalFlushBody => 'Die beste Hand im Poker getroffen.';

  @override
  String get achStraightFlushTitle => 'Straight Flush';

  @override
  String get achStraightFlushBody => 'Fünf in Folge, alle in einer Farbe.';

  @override
  String get achQuadsTitle => 'Vierling';

  @override
  String get achQuadsBody => 'Alle vier Karten eines Wertes.';

  @override
  String get achFullHouseTitle => 'Full House';

  @override
  String get achFullHouseBody => 'Drilling und Paar.';

  @override
  String get achBigPotTitle => 'Großer Pot';

  @override
  String get achBigPotBody =>
      'Einen Pot von 100 Big Blinds oder mehr gewonnen.';

  @override
  String get achAllInWinTitle => 'All-in überstanden';

  @override
  String get achAllInWinBody =>
      'Eine Hand mit dem ganzen Stack in der Mitte gewonnen.';

  @override
  String get achHands100Title => 'Stammgast';

  @override
  String get achHands100Body => '100 Hände gespielt.';

  @override
  String get achHands1000Title => 'Veteran';

  @override
  String get achHands1000Body => '1.000 Hände gespielt.';

  @override
  String get achBluffs25Title => 'Ohne Karten';

  @override
  String get achBluffs25Body => '25 Hände ohne Showdown gewonnen.';

  @override
  String get achRoundWinTitle => 'Zuletzt übrig';

  @override
  String get achRoundWinBody => 'Eine Runde gewonnen.';

  @override
  String get achPodium3Title => 'Podium';

  @override
  String get achPodium3Body => 'In drei Runden unter den ersten drei gelandet.';

  @override
  String get achTournamentWinTitle => 'Turniersieger';

  @override
  String get achTournamentWinBody => 'Ein Turnier gewonnen.';

  @override
  String get visTitle => 'Wer was sieht';

  @override
  String get visBody =>
      'Deine Freunde sehen deinen Verlauf. Öffentlich wird nichts, bis du es so setzt — und alles lässt sich wieder auf privat stellen.';

  @override
  String get visOpen => 'Wer was sieht';

  @override
  String get visMenuHint => 'Was ein öffentliches Profil zeigen würde';

  @override
  String get visSignUpBody =>
      'Dein Profil steht. Entscheide, wer was sieht — nur Freunde, alle oder niemand außer dir.';

  @override
  String get visChangeLater =>
      'Alles davon lässt sich später unter „Wer was sieht\" ändern.';

  @override
  String get visFinish => 'Losspielen';

  @override
  String get visPublic => 'Öffentlich';

  @override
  String get visPrivate => 'Privat';

  @override
  String get visProfile => 'Profil';

  @override
  String get visProfileHint => 'dein Name und seit wann du spielst';

  @override
  String get visWinnings => 'Gewinne';

  @override
  String get visWinningsHint => 'Hände, Tische und dein Ergebnis';

  @override
  String get visBestHands => 'Beste Hände';

  @override
  String get visBestHandsHint =>
      'deine getroffenen Hände, wie der Tisch sie sah';

  @override
  String get visAchievements => 'Auszeichnungen';

  @override
  String get visAchievementsHint => 'deine erreichten Meilensteine';

  @override
  String get visActivity => 'Aktivität';

  @override
  String get visActivityHint => 'wann du zuletzt gespielt hast';

  @override
  String get visAllPrivate => 'Noch ist nichts öffentlich.';

  @override
  String get visSaveFailed => 'Konnte nicht gespeichert werden.';

  @override
  String get friendsTitle => 'Freunde';

  @override
  String get friendsOpen => 'Freunde';

  @override
  String get friendsMenuHint => 'Deine Freunde, Anfragen und Einladungen';

  @override
  String get friendsTabAll => 'Freunde';

  @override
  String get friendsTabRequests => 'Anfragen';

  @override
  String get friendsTabFind => 'Suchen';

  @override
  String get friendsTabBlocked => 'Blockiert';

  @override
  String get friendsNone =>
      'Noch keine Freunde — such jemanden über den Namen.';

  @override
  String get friendsFindPlaceholder => 'Name oder Kürzel';

  @override
  String get friendsFindNothing => 'Niemand mit diesem Namen.';

  @override
  String get friendsAdd => 'Freund hinzufügen';

  @override
  String get friendsAsked => 'Angefragt';

  @override
  String get friendsAccept => 'Annehmen';

  @override
  String get friendsDecline => 'Ablehnen';

  @override
  String get friendsBlock => 'Blockieren';

  @override
  String get friendsUnblock => 'Entsperren';

  @override
  String get friendsRemove => 'Freund entfernen';

  @override
  String friendsRemoveConfirm(String name) {
    return '$name aus deinen Freunden entfernen? Die Person erfährt es nicht.';
  }

  @override
  String friendsBlockConfirm(String name) {
    return '$name blockieren? Die Freundschaft endet, neue Anfragen sind nicht möglich und was du mit Freunden teilst, ist nicht mehr sichtbar.';
  }

  @override
  String get friendsIncoming => 'Möchte befreundet sein';

  @override
  String get friendsOutgoing => 'Wartet auf Antwort';

  @override
  String get friendsNoRequests => 'Nichts wartet auf eine Antwort.';

  @override
  String get friendsBlockedNone => 'Niemand ist blockiert.';

  @override
  String get friendsBlockedHint =>
      'Blockierte Spieler können dich nicht erneut anfragen und sehen nichts, was du mit Freunden teilst.';

  @override
  String get friendsInvites => 'Einladungen';

  @override
  String friendsInviteFrom(String name, String table) {
    return '$name lädt dich an $table ein';
  }

  @override
  String get friendsJoin => 'Beitreten';

  @override
  String get friendsDismiss => 'Verwerfen';

  @override
  String friendsSince(String date) {
    return 'Befreundet seit $date';
  }

  @override
  String get friendsPlayingTitle => 'Freunde spielen gerade';

  @override
  String friendsPlayingSeats(String free, String max) {
    return '$free von $max Plätzen frei';
  }

  @override
  String get friendsPlayingFull => 'Kein freier Platz';

  @override
  String get friendsPlayingWatch => 'Zuschauen';

  @override
  String get friendsPlayingLocked => 'Passwort nötig';

  @override
  String get friendsInvite => 'Freund einladen';

  @override
  String get friendsInviteHint =>
      'Deine Freunde bekommen eine Benachrichtigung mit dem Weg hierher.';

  @override
  String friendsInviteSent(String name) {
    return 'Einladung an $name verschickt.';
  }

  @override
  String get friendsInviteNone => 'Noch keine Freunde zum Einladen.';

  @override
  String get friendsInviteHere => 'Schon hier';

  @override
  String notifFriendRequest(String name) {
    return '$name möchte befreundet sein';
  }

  @override
  String notifFriendAccepted(String name) {
    return '$name ist jetzt dein Freund';
  }

  @override
  String notifInvite(String name, String table) {
    return '$name lädt dich an $table ein';
  }

  @override
  String get notifOk => 'Alles klar';

  @override
  String get playerIsFriend => 'Einer deiner Freunde';

  @override
  String get playerFriendRecord => 'Statistik und Auszeichnungen';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profilePrivate => 'Dieses Profil ist privat.';

  @override
  String profileSince(String date) {
    return 'Spielt seit $date';
  }

  @override
  String get profileNotShared => 'Nicht geteilt';

  @override
  String profileNotSharedHint(String name) {
    return 'Privat — das sieht nur $name selbst.';
  }

  @override
  String profileOverHands(String hands) {
    return 'aus $hands Händen';
  }

  @override
  String get profileWinnings => 'Gewinne';

  @override
  String get profileBestHands => 'Beste Hände';

  @override
  String get profileAwards => 'Auszeichnungen';

  @override
  String get profileActivity => 'Aktivität';

  @override
  String get profileLastHand => 'Letzte Hand';

  @override
  String get profilePlayingNow => 'Sitzt gerade an einem Tisch';

  @override
  String get profileOpen => 'Profil ansehen';

  @override
  String get visFriendsOnly => 'Freunde';

  @override
  String get handRoyalFlush => 'Royal Flush';

  @override
  String get handStraightFlush => 'Straight Flush';

  @override
  String get handFourOfAKind => 'Vierling';

  @override
  String get handFullHouse => 'Full House';

  @override
  String get handFlush => 'Flush';

  @override
  String get handStraight => 'Straße';

  @override
  String get handThreeOfAKind => 'Drilling';

  @override
  String get handTwoPair => 'Zwei Paare';

  @override
  String get handPair => 'Paar';

  @override
  String get handHighCard => 'Höchste Karte';

  @override
  String accountSignedInAs(String handle) {
    return 'Angemeldet als $handle';
  }

  @override
  String get accountGuestHint => 'Du spielst als Gast';

  @override
  String get accountPlayAsGuest => 'Als Gast spielen';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get close => 'Schließen';

  @override
  String get fold => 'Passen';

  @override
  String get check => 'Schieben';

  @override
  String call(String amount) {
    return 'Mitgehen $amount';
  }

  @override
  String get bet => 'Setzen';

  @override
  String get raise => 'Erhöhen';

  @override
  String get allIn => 'All-in';

  @override
  String allInAmount(String amount) {
    return 'All-in $amount';
  }

  @override
  String get raiseToLabel => 'Erhöhen auf';

  @override
  String raiseTo(String amount) {
    return 'Erhöhen auf $amount';
  }

  @override
  String betAmount(String amount) {
    return 'Setzen $amount';
  }

  @override
  String get presetMin => 'Min';

  @override
  String get presetHalfPot => '1/2 Pot';

  @override
  String get presetThreeQuarterPot => '3/4 Pot';

  @override
  String get presetPot => 'Pot';

  @override
  String get presetAllIn => 'All-in';

  @override
  String amountRange(String min, String max) {
    return 'Zwischen $min und $max';
  }

  @override
  String amountClamped(String amount) {
    return 'Betrag auf $amount angepasst';
  }

  @override
  String rebuy(String amount) {
    return 'Nachkaufen $amount';
  }

  @override
  String get sitOut => 'Aussetzen';

  @override
  String get sitIn => 'Ich bin zurück';

  @override
  String get showCards => 'Karten zeigen';

  @override
  String get waitingForPlayers => 'Warten auf Spieler...';

  @override
  String get tablePaused => 'Tisch pausiert';

  @override
  String get tableWaiting => 'Der Tisch hat noch nicht begonnen';

  @override
  String get yourTurn => 'Du bist dran';

  @override
  String get badgeDealer => 'D';

  @override
  String get badgeSmallBlind => 'SB';

  @override
  String get badgeBigBlind => 'BB';

  @override
  String get badgeSittingOut => 'Setzt aus';

  @override
  String get badgeDisconnected => 'Offline';

  @override
  String get badgeAllIn => 'All-in';

  @override
  String get badgeBusted => 'Pleite';

  @override
  String get badgeWaiting => 'Nächste Hand';

  @override
  String get badgeNoAudio => 'Kein Audio';

  @override
  String get networkCheckTitle => 'Netzwerk';

  @override
  String get networkCheckAgain => 'Prüfen';

  @override
  String get networkChecking => 'wird geprüft';

  @override
  String get networkStatusOk => 'direkte Verbindungen möglich';

  @override
  String get networkStatusRelay => 'Relay-Server funktioniert';

  @override
  String get networkStatusNoStun => 'kein STUN-Server';

  @override
  String get networkStatusStunBlocked => 'STUN blockiert';

  @override
  String get networkStatusSymmetric => 'symmetrisches NAT';

  @override
  String get networkStatusRelayFailed => 'Relay-Server antwortet nicht';

  @override
  String get networkStatusUnknown => 'Prüfung nicht möglich';

  @override
  String get networkNoStun =>
      'Es ist kein STUN-Server konfiguriert: Sprache und Video funktionieren nur zwischen Geräten im selben Netz. Ein STUN-Server (es gibt kostenlose öffentliche) lässt Browser ihre öffentliche Adresse finden; das reicht, solange einer von zwei Spielern einen normalen Heimrouter hat. Ein Relay-Server (TURN) leitet zusätzlich Ton und Bild weiter, für Spieler im Mobilfunk oder in strengen Netzen. Frag den Host.';

  @override
  String get networkStunBlocked =>
      'Dein Netz blockiert die Adressabfrage (STUN), vermutlich eine Firewall. Von hier funktionieren Sprache und Video nur mit Spielern im selben Netz; alle anderen brauchen einen Relay-Server (TURN). Bitte den Host um einen oder nutze ein anderes Netz.';

  @override
  String get networkSymmetric =>
      'Dein Netz verwendet ein symmetrisches NAT. Du erreichst Spieler im selben Netz und Spieler, deren Netz nicht symmetrisch ist (ein normaler Heimrouter); Spieler im Mobilfunk oder hinter einem weiteren symmetrischen NAT sind ohne Relay-Server (TURN) nicht erreichbar. Bitte den Host um einen oder nutze ein anderes Netz, zum Beispiel WLAN statt Mobilfunk.';

  @override
  String get networkRelayFailed =>
      'Der Relay-Server (TURN) antwortet nicht oder lehnt die Zugangsdaten ab. Spieler in anderen Netzen werden sich nicht verbinden können.';

  @override
  String get networkHostHintStun =>
      'Als Host: WEBRTC_STUN_URLS auf dem Server setzen, zum Beispiel stun:stun.l.google.com:19302 (kostenlos, kein Konto), und für Spieler im Mobilfunk oder in strengen Netzen zusätzlich WEBRTC_TURN_URLS mit WEBRTC_TURN_USERNAME und WEBRTC_TURN_CREDENTIAL (eigener coturn oder ein gehosteter TURN-Dienst). Danach den Server neu starten.';

  @override
  String get networkHostHintTurn =>
      'Als Host: WEBRTC_TURN_URLS mit WEBRTC_TURN_USERNAME und WEBRTC_TURN_CREDENTIAL auf dem Server setzen (eigener coturn oder ein gehosteter TURN-Dienst; er leitet Ton und Bild für Spieler weiter, deren Netze sich nicht direkt verbinden können) und ihn neu starten.';

  @override
  String get networkHostHintRelay =>
      'Als Host: TURN-Server, Zugangsdaten und Firewall prüfen (UDP und TCP 3478, der Relay-Portbereich, external-ip hinter NAT).';

  @override
  String get networkPeerNoRoute =>
      'Eure Netze erreichen sich nicht direkt; ein Relay-Server (TURN) würde das lösen.';

  @override
  String voicePeerFailed(String name) {
    return 'Keine Audioverbindung zu $name.';
  }

  @override
  String get mainPot => 'Hauptpot';

  @override
  String sidePot(int n) {
    return 'Nebenpot $n';
  }

  @override
  String potTotal(String amount) {
    return 'Pot $amount';
  }

  @override
  String get tabChat => 'Chat';

  @override
  String get tabLog => 'Verlauf';

  @override
  String get tabLeaderboard => 'Rangliste';

  @override
  String get panelToggle => 'Menü: Chat, Log, Rangliste, Einstellungen';

  @override
  String get panelMenu => 'Menü';

  @override
  String get chatPlaceholder => 'Nachricht...';

  @override
  String get chatDisabled => 'Der Chat ist deaktiviert';

  @override
  String get chatMuted => 'Du bist stummgeschaltet';

  @override
  String get chatSpectatorsOff => 'Zuschauer-Chat ist aus';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatAdmin => 'Admin';

  @override
  String get logCopy => 'Verlauf kopieren';

  @override
  String get logCopied => 'Verlauf kopiert';

  @override
  String get logEmpty => 'Noch keine Ereignisse';

  @override
  String get chatEmpty => 'Noch keine Nachrichten. Sag hallo!';

  @override
  String get lbName => 'Name';

  @override
  String get lbStack => 'Stack';

  @override
  String get lbNet => 'Netto';

  @override
  String get lbHandsWon => 'Gewonnen';

  @override
  String get lbBiggestPot => 'Größter Pot';

  @override
  String get shortcutsTitle => 'Tastaturkürzel';

  @override
  String get shortcutsHint =>
      'Kürzel sind beim Tippen inaktiv. Esc verlässt das Textfeld.';

  @override
  String get scFold => 'Passen';

  @override
  String get scCheckCall => 'Schieben / Mitgehen';

  @override
  String get scOpenRaise => 'Erhöhen-Regler öffnen';

  @override
  String get scAllIn => 'All-in wählen (Enter bestätigt)';

  @override
  String get scShowFirst => 'Erste Karte zeigen';

  @override
  String get scShowSecond => 'Zweite Karte zeigen';

  @override
  String get scShowBoth => 'Beide Karten zeigen';

  @override
  String get scRabbitHunt => 'Den Rest des Boards ansehen';

  @override
  String get scPreCheckFold => 'Schieben / Passen vormerken (halten)';

  @override
  String get scPreCallAny => 'Alles mitgehen vormerken (halten)';

  @override
  String get scSitOut => 'Aussetzen oder zurückkommen (halten)';

  @override
  String get scRebuy => 'Nachkaufen (halten)';

  @override
  String get scHoldHint => 'Tasten zum Halten füllen sich beim Drücken.';

  @override
  String get scPresets => 'Vorgaben Min / 1/2 Pot / 3/4 Pot / Pot';

  @override
  String get scAmount => '+/- ein Big Blind (Shift: +/- fünf)';

  @override
  String get scConfirm => 'Setzen / Erhöhen bestätigen';

  @override
  String get scCancel =>
      'Erhöhen abbrechen / Overlay schließen / Textfeld verlassen';

  @override
  String get scChat => 'Chat fokussieren';

  @override
  String get scLog => 'Verlauf umschalten';

  @override
  String get scLeaderboard => 'Rangliste umschalten';

  @override
  String get scSound => 'Ton umschalten';

  @override
  String get scHelp => 'Dieses Overlay';

  @override
  String get scSettingsPanel =>
      'In die Seitenleiste springen und zurück (öffnet sie)';

  @override
  String get scSections =>
      'Zwischen Aktionsleiste, Tisch und Seitenleiste springen';

  @override
  String get scPanelTabs =>
      'Chat, Verlauf, Rangliste, Einstellungen: die Tabs der Seitenleiste, von überall';

  @override
  String get shortcutsPadHint =>
      'Controller: Steuerkreuz oder linker Stick wechselt zwischen Bedienelementen (und weiter in den nächsten Bereich), A aktiviert, B geht zurück oder schließt. LT / RT öffnen die Tabs der Seitenleiste von überall; LB / RB springen zwischen Aktionsleiste, Tisch und Seitenleiste; Back öffnet die Seitenleiste und springt hinein. Die Leiste unter der Aktionsleiste zeigt immer, wo du bist und was die Tasten dort tun. Am Tisch foldet X, Y öffnet den Raise, ↑ ↓ ändern den Betrag, ← → wechseln die Vorgaben, LB / RB in Fünferschritten, RT wählt All-in.';

  @override
  String get padWhereActions => 'Aktionsleiste';

  @override
  String get padWhereTable => 'Tisch';

  @override
  String get padWherePanel => 'Seitenleiste';

  @override
  String get padWhereDialog => 'Dialog';

  @override
  String get padMove => 'bewegen';

  @override
  String get padSelect => 'wählen';

  @override
  String get padOpen => 'öffnen';

  @override
  String get padBack => 'zurück';

  @override
  String get padClose => 'schließen';

  @override
  String get padTab => 'Panel-Tab';

  @override
  String get padSection => 'Bereich';

  @override
  String get padPanel => 'Seitenleiste';

  @override
  String get padAmount => 'Betrag';

  @override
  String get padPreset => 'Vorgabe';

  @override
  String get padFive => '±5 Blinds';

  @override
  String get padConfirm => 'bestätigen';

  @override
  String get padCancel => 'abbrechen';

  @override
  String get padHelp => 'Hilfe';

  @override
  String padConnected(String id) {
    return 'Controller verbunden ($id): X foldet, A checkt oder callt, Y öffnet den Raise, LT / RT öffnen die Seitenleiste, Start zeigt alle Tasten. Hinweise am Bildschirm: Einstellungen.';
  }

  @override
  String get padHints =>
      'Controller-Hinweise am Bildschirm zeigen (Leiste und Tastenkappen)';

  @override
  String padDetected(String id, String mapping, String button) {
    return 'Erkannt: $id, $mapping Belegung, letzte Taste $button';
  }

  @override
  String get padMappingStandard => 'Standard-';

  @override
  String get padMappingOther => 'Nicht-Standard-, umgelegte';

  @override
  String get soundOn => 'Ton an';

  @override
  String get soundOff => 'Ton aus';

  @override
  String spectatorsCount(int count) {
    return '$count schauen zu';
  }

  @override
  String get roleSpectator => 'Zuschauer';

  @override
  String get roleAdmin => 'Admin-Ansicht';

  @override
  String get yourTurnTitle => '▶ Du bist dran — Showdown';

  @override
  String seatLabel(int seat) {
    return 'Platz $seat';
  }

  @override
  String get emptySeat => 'Frei';

  @override
  String get you => 'Du';

  @override
  String logHandStarted(int number, String name) {
    return 'Hand #$number beginnt. Dealer: $name';
  }

  @override
  String logAnte(String name, String amount) {
    return '$name zahlt Ante $amount';
  }

  @override
  String logSmallBlind(String name, String amount) {
    return '$name setzt Small Blind $amount';
  }

  @override
  String logBigBlind(String name, String amount) {
    return '$name setzt Big Blind $amount';
  }

  @override
  String logDealt(String cards) {
    return 'Du bekommst $cards';
  }

  @override
  String logFold(String name) {
    return '$name passt';
  }

  @override
  String logCheck(String name) {
    return '$name schiebt';
  }

  @override
  String logCall(String name, String amount) {
    return '$name geht mit $amount';
  }

  @override
  String logBet(String name, String amount) {
    return '$name setzt $amount';
  }

  @override
  String logRaise(String name, String amount) {
    return '$name erhöht auf $amount';
  }

  @override
  String get logAllInSuffix => ' (All-in)';

  @override
  String logTimeoutCheck(String name) {
    return '$name lässt die Zeit ablaufen und schiebt';
  }

  @override
  String logTimeoutFold(String name) {
    return '$name lässt die Zeit ablaufen und passt';
  }

  @override
  String logUncalled(String amount, String name) {
    return 'Nicht mitgegangene $amount gehen an $name zurück';
  }

  @override
  String logFlop(String cards) {
    return 'Flop: $cards';
  }

  @override
  String logTurn(String cards) {
    return 'Turn: $cards';
  }

  @override
  String logRiver(String cards) {
    return 'River: $cards';
  }

  @override
  String logReveal(String name, String cards, String description) {
    return '$name zeigt $cards - $description';
  }

  @override
  String logRevealNoDesc(String name, String cards) {
    return '$name zeigt $cards';
  }

  @override
  String logWin(String name, String amount, String pot, String description) {
    return '$name gewinnt $amount ($pot) mit $description';
  }

  @override
  String logWinUncontested(String name, String amount, String pot) {
    return '$name gewinnt $amount ($pot)';
  }

  @override
  String logVoided(String reason) {
    return 'Hand annulliert ($reason)';
  }

  @override
  String logJoined(String name, int seat) {
    return '$name ist beigetreten (Platz $seat)';
  }

  @override
  String logLeft(String name) {
    return '$name hat den Tisch verlassen';
  }

  @override
  String logKicked(String name) {
    return '$name wurde entfernt';
  }

  @override
  String logSatOut(String name) {
    return '$name setzt aus';
  }

  @override
  String logSatIn(String name) {
    return '$name ist zurück';
  }

  @override
  String logBusted(String name) {
    return '$name hat keine Chips mehr';
  }

  @override
  String logRebought(String name, String amount) {
    return '$name hat $amount nachgekauft';
  }

  @override
  String logChips(String name, String delta) {
    return 'Admin hat die Chips von $name um $delta angepasst';
  }

  @override
  String logSettings(String fields) {
    return 'Einstellungen geändert: $fields';
  }

  @override
  String get logStarted => 'Tisch gestartet';

  @override
  String get logPaused => 'Tisch pausiert';

  @override
  String get logResumed => 'Tisch fortgesetzt';

  @override
  String get logEnded => 'Tisch beendet';

  @override
  String get logRestarted => 'Server neu gestartet';

  @override
  String get logNewRound => 'Neue Runde gestartet';

  @override
  String get adminTitle => 'Admin';

  @override
  String get adminNewTable => 'Neuer Tisch';

  @override
  String get adminCreate => 'Anlegen';

  @override
  String get adminSave => 'Speichern';

  @override
  String get adminSaved => 'Einstellungen gespeichert';

  @override
  String adminSavedNextHand(String fields) {
    return 'Gespeichert. Gilt ab der nächsten Hand: $fields';
  }

  @override
  String get adminNoChanges => 'Keine Änderungen';

  @override
  String get adminTableName => 'Tischname';

  @override
  String get adminTableNameInvalid => '1-40 Zeichen';

  @override
  String adminPlayersCount(int seated, int max) {
    return '$seated/$max Spieler';
  }

  @override
  String get adminCopyLink => 'Link kopieren';

  @override
  String get adminLinkCopied => 'Link kopiert';

  @override
  String get adminQrCode => 'QR-Code';

  @override
  String get adminSettings => 'Einstellungen';

  @override
  String get adminPlayers => 'Spieler';

  @override
  String get adminChat => 'Chat-Moderation';

  @override
  String get adminHands => 'Letzte Hände';

  @override
  String get adminNoHands => 'Noch keine Hände';

  @override
  String adminHandRow(int number, String time) {
    return 'Hand #$number · $time';
  }

  @override
  String get adminHandVoided => 'annulliert';

  @override
  String get adminStart => 'Starten';

  @override
  String get adminPause => 'Pausieren';

  @override
  String get adminResume => 'Fortsetzen';

  @override
  String get adminEnd => 'Beenden';

  @override
  String get adminDelete => 'Tisch löschen';

  @override
  String get adminEndTitle => 'Tisch beenden?';

  @override
  String get adminEndBody =>
      'Wähle, ob die laufende Hand erst zu Ende gespielt wird.';

  @override
  String get adminEndAfterHand => 'Nach dieser Hand';

  @override
  String get adminEndNow => 'Sofort, Hand annullieren';

  @override
  String get adminNewRound => 'Neue Runde';

  @override
  String get adminNewRoundTitle => 'Neue Runde starten?';

  @override
  String get adminNewRoundBody =>
      'Alle behalten ihren Platz, der Tisch behält seinen Link. Die Stacks stehen wieder auf dem Startgeld, die Statistik beginnt von vorn und die Blinds gehen auf die eingestellte Höhe zurück. Der Endstand dieser Runde bleibt lesbar.';

  @override
  String get adminNewRoundStart => 'Neue Runde starten';

  @override
  String get adminNewRoundDone => 'Neue Runde eröffnet';

  @override
  String get adminDeleteTitle => 'Diesen Tisch löschen?';

  @override
  String get adminDeleteBody =>
      'Alle Hände, der Chat und die Ergebnisse dieses Tisches werden gelöscht.';

  @override
  String get adminDeleteRunning =>
      'Ein laufender Tisch kann nicht gelöscht werden. Erst pausieren oder beenden.';

  @override
  String get adminKick => 'Entfernen';

  @override
  String adminKickTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get adminKickBody =>
      'Der Spieler passt sofort, der Platz wird nach der Hand frei.';

  @override
  String get adminChips => 'Chips';

  @override
  String adminChipsTitle(String name) {
    return 'Chips von $name anpassen';
  }

  @override
  String get adminChipsAmount => 'Betrag (negativ zum Abziehen)';

  @override
  String get adminChipsNote => 'Notiz';

  @override
  String get adminChipsInvalid => 'Bitte eine ganze Zahl ungleich 0 eingeben';

  @override
  String get adminChipsApplied => 'Chips angepasst';

  @override
  String get adminChipsQueued => 'Wird nach der Hand angewendet';

  @override
  String get adminMute => 'Stummschalten';

  @override
  String get adminUnmute => 'Stummschaltung aufheben';

  @override
  String get adminRemoveMessage => 'Nachricht entfernen';

  @override
  String get adminNoChat => 'Keine Chat-Nachrichten';

  @override
  String adminStateChanged(String state) {
    return 'Tisch ist jetzt $state';
  }

  @override
  String get adminAppliesNextHand => 'gilt ab der nächsten Hand';

  @override
  String get adminAppliesImmediately => 'gilt sofort';

  @override
  String get adminAppliesNextJoin => 'gilt beim nächsten Beitritt';

  @override
  String get adminAppliesFuture => 'gilt für künftige Beitritte und Nachkäufe';

  @override
  String adminSpectatorsWatching(int count, int connections) {
    return '$count Zuschauer · $connections Verbindungen';
  }

  @override
  String get setPassword => 'Tisch-Passwort (leer = keins)';

  @override
  String get setPasswordKeep =>
      'Leer lassen, um das aktuelle Passwort zu behalten';

  @override
  String get setPasswordClear => 'Passwort entfernen';

  @override
  String get setMaxPlayers => 'Max. Spieler';

  @override
  String get setStartMoney => 'Startgeld';

  @override
  String get setSmallBlind => 'Small Blind';

  @override
  String get setBigBlind => 'Big Blind';

  @override
  String get setAnte => 'Ante';

  @override
  String get setTurnTime => 'Zugzeit (s)';

  @override
  String get setDisconnectedTurnTime => 'Zugzeit bei Verbindungsabbruch (s)';

  @override
  String get setSitOutAfter => 'Aussetzen nach verpassten Zügen';

  @override
  String get setJoinPolicy => 'Beitrittsregel';

  @override
  String get joinPolicyAlways => 'Immer';

  @override
  String get joinPolicyBeforeStart => 'Nur vor dem Start';

  @override
  String get joinPolicyClosed => 'Geschlossen';

  @override
  String get setAllowSpectators => 'Zuschauer erlauben';

  @override
  String get setSpectatorChat => 'Zuschauer dürfen chatten';

  @override
  String get setChatEnabled => 'Chat aktiv';

  @override
  String get setAllowRebuy => 'Nachkauf erlauben';

  @override
  String get setShowdownReveal => 'Aufdecken beim Showdown';

  @override
  String get setVariant => 'Spielvariante';

  @override
  String get variantHoldem => 'Texas Hold\'em';

  @override
  String get variantRoyal => 'Royal Hold\'em (10 bis Ass)';

  @override
  String get valRoyalMaxPlayers => 'Royal Hold\'em: höchstens 6 Spieler';

  @override
  String get revealAll => 'Alle Hände';

  @override
  String get revealWinnersOnly => 'Nur Gewinner';

  @override
  String get setAutoStart => 'Automatisch starten';

  @override
  String get setHandDelay => 'Pause zwischen Händen (ms)';

  @override
  String valRange(String min, String max) {
    return 'Muss zwischen $min und $max liegen';
  }

  @override
  String valMin(String min) {
    return 'Muss mindestens $min sein';
  }

  @override
  String get valInteger => 'Muss eine ganze Zahl sein';

  @override
  String get valBigBlind => 'Muss mindestens der Small Blind sein';

  @override
  String get valDisconnected => 'Muss zwischen 3 und der Zugzeit liegen';

  @override
  String get valPassword => 'Muss leer oder 4-64 Zeichen lang sein';

  @override
  String get prefsTableSection => 'Wie der Tisch aussieht';

  @override
  String get prefsMoreSection => 'Alles Weitere';

  @override
  String get fourColorDeckAbout =>
      'Eine Farbe je Symbol — Pik schwarz, Herz rot, Karo blau, Kreuz grün — damit ein Flush auf einen Blick auffällt.';

  @override
  String get handLineAbout =>
      'Benennt, was du hältst — Zehnerpaar, Flush-Draw — auf dem Filz, unter dem Tisch oder gar nicht.';

  @override
  String get fourColorDeck => 'Vierfarbiges Deck';

  @override
  String get chipStacks => 'Chipstapel auf dem Tisch';

  @override
  String get chipStacksAbout =>
      'Zeichnet jeden Einsatz und jeden Stack als echte Chips auf dem Filz statt als Zahl.';

  @override
  String get fixedSeatsAbout =>
      'Alle sehen den Tisch gleich herum, dein Platz ist dort, wo du dich hingesetzt hast. Aus dreht sich der Tisch so, dass du immer unten sitzt.';

  @override
  String get handHighlight => 'Deine Hand hervorheben';

  @override
  String get handHighlightAbout =>
      'Umrandet die Karten, die deine Hand ausmachen — deine und die auf dem Board —, solange du sie spielst. So siehst du sofort, welche deiner Karten nichts beiträgt.';

  @override
  String get potOdds => 'Pot Odds';

  @override
  String get potOddsAbout =>
      'Über den Knöpfen, sobald ein Einsatz zu dir kommt: was der Call kostet, was er gewinnt und wie oft er gut sein muss, damit er sich lohnt.';

  @override
  String get showdownSpotlightAbout =>
      'Beim Showdown bleibt die Gewinnerhand hell, während der Rest des Tisches abdunkelt — so sieht man, was gewonnen hat.';

  @override
  String get fixedSeats => 'Feste Plätze';

  @override
  String get landingCreateTitle => 'Eine Runde hosten';

  @override
  String get landingCreateHint =>
      'Wer einen Tisch erstellt, leitet ihn: über den Admin-Tab am Tisch änderst du Einstellungen, verwaltest Spieler und beendest das Spiel. Kein Konto nötig.';

  @override
  String get landingCreate => 'Tisch erstellen';

  @override
  String get tabAdmin => 'Host';

  @override
  String get adminKey => 'Admin-Schlüssel';

  @override
  String get adminKeyHint =>
      'Bewahre diesen Schlüssel auf. Damit kannst du den Tisch auch von einem anderen Gerät oder Browser aus verwalten; wer ihn hat, kann das ebenfalls.';

  @override
  String get adminKeyCopy => 'Schlüssel kopieren';

  @override
  String get adminKeyCopied => 'Schlüssel kopiert';

  @override
  String get adminKeyRejected =>
      'Dieser Admin-Schlüssel gilt nicht für diesen Tisch.';

  @override
  String get adminDeleted => 'Tisch gelöscht';

  @override
  String get joinHostBadge => 'Du leitest diesen Tisch';

  @override
  String get joinHostEnter =>
      'Ich leite diesen Tisch: Admin-Schlüssel eingeben';

  @override
  String get joinHostUse => 'Schlüssel verwenden';

  @override
  String get adminTabHands => 'Hände';

  @override
  String get setBlindsUpMinutes => 'Blinds erhöhen alle (Minuten, 0 = aus)';

  @override
  String get setBlindsUpPercent => 'Blinds erhöhen um (%)';

  @override
  String get setAllowDrawing => 'Zeichnen auf dem Tisch erlauben';

  @override
  String get setTableType => 'Tischart';

  @override
  String get tableTypeTournamentTitle => 'Daraus ein Turnier machen?';

  @override
  String get tableTypeTournamentConfirm =>
      'Die Cash-Game-Einstellungen — Blinds, Startgeld, Rebuys, Platzwechsel — sind ab der ersten ausgeteilten Hand für alle gesperrt, auch für dich. Bis dahin kannst du zurückwechseln.';

  @override
  String get tableTypeLocked =>
      'Es wurde bereits eine Hand gespielt: die Tischart steht für diese Runde fest.';

  @override
  String get tableTypeCash => 'Cash Game';

  @override
  String get tableTypeTournament => 'Turnier';

  @override
  String get setTournament =>
      'Turniermodus: keine Chip-Korrekturen, und sobald eine Hand gegeben ist, sind Geld- und Informationseinstellungen und Platzwechsel gesperrt, auch für den Host';

  @override
  String get tournamentBadge => 'Turnier';

  @override
  String get tournamentLockedNote =>
      'Turnier läuft: die Einstellungen, die Chips bewegen oder das Wissen der Spieler ändern könnten, sind gesperrt.';

  @override
  String get rulesTitle => 'Regeln an diesem Tisch';

  @override
  String get rulesShow => 'Anzeigen';

  @override
  String rulesIntro(String table) {
    return 'So ist $table eingestellt. Du findest das jederzeit wieder unter Einstellungen.';
  }

  @override
  String get rulesGame => 'Spiel';

  @override
  String get rulesBlinds => 'Blinds';

  @override
  String get rulesBlindSchedule => 'Blindstruktur';

  @override
  String rulesBlindsUp(int minutes, int percent) {
    return 'Alle $minutes min um $percent % höher';
  }

  @override
  String get rulesBlindsUpOff => 'Fest';

  @override
  String get rulesTiming => 'Zeit';

  @override
  String rulesTurnTime(int seconds) {
    return '$seconds s pro Zug';
  }

  @override
  String rulesTimeBank(int seconds, int refill) {
    return '$seconds s Zeitbank, +$refill s pro Hand';
  }

  @override
  String get rulesSeatChange => 'Platzwechsel';

  @override
  String get rulesSeatChangeFree =>
      'Zwischen den Händen, kostet einen toten Big Blind';

  @override
  String get rulesSeatChangeUntilDeal => 'Nur bis die erste Hand gegeben ist';

  @override
  String get rulesSeatChangeLocked => 'Gesperrt, es wurde schon gegeben';

  @override
  String get rulesOptions => 'Optionen';

  @override
  String get rulesPassword => 'Passwortgeschützt';

  @override
  String get rulesTournament => 'Turniermodus';

  @override
  String get rulesLockedNow => 'gesperrt';

  @override
  String get rulesTournamentBody =>
      'Alle spielen mit dem Startgeld: der Host kann nie Chips geben oder nehmen. Sobald eine Hand gegeben ist, sind Blinds, Ante, Startgeld, Rebuys, Spiel, Showdown-Aufdecken, Blindstruktur und Plätze gesperrt, auch für den Host.';

  @override
  String get rulesCashGame => 'Cashgame';

  @override
  String get rulesCashGameBody =>
      'Der Host darf jederzeit Chips geben oder nehmen und Blinds und andere Einstellungen ändern; Geldänderungen gelten ab der nächsten Hand.';

  @override
  String get rulesHost => 'Host';

  @override
  String get rulesHostLifecycle =>
      'Tisch starten, pausieren und beenden, Spieler rauswerfen';

  @override
  String get rulesHostModeration =>
      'Chat stummschalten, Mikrofon oder Kamera eines Spielers ausschalten (nie einschalten)';

  @override
  String get rulesHostTiming =>
      'Zugzeit, Zeitbank und Pause zwischen den Händen ändern';

  @override
  String get rulesHostBlindsUp =>
      'Blinds von Hand erhöhen, für alle und protokolliert';

  @override
  String get rulesHostChips => 'Chips geben oder nehmen';

  @override
  String get rulesHostMoney =>
      'Blinds, Startgeld, Rebuys, Spiel und Showdown-Aufdecken jederzeit ändern';

  @override
  String get rulesHostMoneyBeforeDeal =>
      'Blinds, Startgeld, Rebuys, Spiel und Showdown-Aufdecken ändern, nur bis zur ersten Hand';

  @override
  String get rulesHostMoneyLocked =>
      'Blinds, Startgeld, Rebuys, Spiel oder Showdown-Aufdecken ändern (seit der ersten Hand gesperrt)';

  @override
  String get showDrawings => 'Zeichnungen anzeigen';

  @override
  String get peerHideDrawings => 'Zeichnungen ausblenden';

  @override
  String get drawPencil => 'Auf den Tisch zeichnen';

  @override
  String get drawEraser => 'Radierer';

  @override
  String get drawClearMine => 'Meine Zeichnungen löschen';

  @override
  String get drawClearAll => 'Alle Zeichnungen löschen';

  @override
  String get setAllowRabbitHunt => 'Rabbit Hunting erlauben';

  @override
  String logRabbitHunt(String name, String cards) {
    return '$name schaut nach (Rabbit Hunt): $cards';
  }

  @override
  String logBlindsChanged(String small, String big) {
    return 'Blinds sind jetzt $small/$big';
  }

  @override
  String get foldCheckTitle => 'Kostenlos schieben?';

  @override
  String get foldCheckBody =>
      'Niemand hat gesetzt. Du kannst schieben und die nächste Karte sehen, ohne etwas zu zahlen.';

  @override
  String get foldCheckInstead => 'Lieber schieben';

  @override
  String get foldAnyway => 'Trotzdem passen';

  @override
  String get showFirstCard => '1. zeigen';

  @override
  String get showSecondCard => '2. zeigen';

  @override
  String get rabbitHunt => 'Rabbit Hunt';

  @override
  String get preCheckFold => 'Schieben / Passen';

  @override
  String get preCallAny => 'Alles mitgehen';

  @override
  String yourHand(String description) {
    return 'Deine Hand: $description';
  }

  @override
  String get handRankingsTitle => 'Handrangfolge';

  @override
  String get handRankingsIntro =>
      'Von der besten zur schwächsten. Eine Hand sind fünf Karten — deine und die vom Board.';

  @override
  String get handRankingsYours => 'Das hast du';

  @override
  String handRankingsYoursNamed(String description) {
    return 'Du hast $description';
  }

  @override
  String get handRankingsOpen => 'Handrangfolge';

  @override
  String get helpTitle => 'Hilfe beim Spielen';

  @override
  String get helpQuestion => 'Wie viel Hilfe möchtest du?';

  @override
  String get helpChangeLater =>
      'Du kannst das jederzeit in den Einstellungen ändern.';

  @override
  String get helpLevelNone => 'Keine Hilfe';

  @override
  String get helpLevelHand => 'Ich spiele regelmäßig';

  @override
  String get helpLevelCards => 'Die Grundlagen sitzen';

  @override
  String get helpLevelFull => 'Neu beim Poker';

  @override
  String get helpLevelCustom => 'Eigene Mischung';

  @override
  String get helpNoneAbout =>
      'Der Tisch sagt dir nichts, was du nicht selbst sehen kannst.';

  @override
  String get helpHandAbout =>
      'Benennt die Hand, die du gerade hältst; die Handrangfolge ist einen Tipp entfernt.';

  @override
  String get helpCardsAbout =>
      'Umrandet zusätzlich die Karten, die deine Hand ausmachen, und sagt dir, was das Board möglich macht.';

  @override
  String get helpFullAbout =>
      'Sagt dir zusätzlich, was die Haus-Strategie an deiner Stelle täte — und warum.';

  @override
  String get helpCustomAbout =>
      'Deine eigene Mischung aus den Schaltern unten.';

  @override
  String get helpOffByServer =>
      'Dieser Server ist ohne die Hilfe für Anfänger eingerichtet.';

  @override
  String get setAllowAdvice => 'Rat, wenn du dran bist';

  @override
  String get adviceWorthCall => 'Mitgehen lohnt sich';

  @override
  String get adviceWorthAllIn => 'Ein All-in lohnt sich';

  @override
  String get adviceCheck => 'Schieben kostet dich hier nichts';

  @override
  String get adviceFold => 'Diese Hand lieber passen';

  @override
  String adviceChanceAndPrice(String equity, String need) {
    return 'Du gewinnst ungefähr $equity % der Fälle, der Call verlangt $need %.';
  }

  @override
  String adviceChance(String equity) {
    return 'Du gewinnst ungefähr $equity % der Fälle.';
  }

  @override
  String get adviceAbout =>
      'Ein Vorschlag, keine Wahrheit: geschätzt aus deinen Karten gegen zufällige Hände. Wie die anderen wirklich spielen, sieht er nicht — und bluffen kann er dir niemand abnehmen.';

  @override
  String get adviceTitle => 'Rat, wenn du dran bist';

  @override
  String get adviceSettingAbout =>
      'Wenn du dran bist: was du hältst, was das Board dazu sagt und wie die Haus-Strategie an deiner Stelle spielen würde. Der Host erlaubt es für seinen Tisch.';

  @override
  String get adviceOffByHost =>
      'Der Host hat den Rat an diesem Tisch ausgeschaltet.';

  @override
  String get suitSpades => 'Pik';

  @override
  String get suitHearts => 'Herz';

  @override
  String get suitDiamonds => 'Karo';

  @override
  String get suitClubs => 'Kreuz';

  @override
  String get noteNuts =>
      'Besser geht es gerade nicht: diese Hand schlägt niemand.';

  @override
  String noteFlushDraw(String suit) {
    return 'Vier $suit — eine mehr und du hast einen Flush.';
  }

  @override
  String get noteOpenEnded =>
      'Vier in Folge — an beiden Enden passt eine Karte für die Straße.';

  @override
  String get noteGutshot =>
      'Dir fehlt genau eine Karte in der Mitte für die Straße.';

  @override
  String noteFlushPossible(String suit) {
    return 'Drei $suit liegen aus — wer zwei davon hält, hat einen Flush.';
  }

  @override
  String noteFlushLanded(String suit) {
    return 'Fünf $suit auf dem Board — alle haben einen Flush, die höchste Karte gewinnt.';
  }

  @override
  String get noteStraightPossible =>
      'Die Karten auf dem Board liegen eng genug für eine Straße.';

  @override
  String noteBoardPaired(String rank) {
    return 'Ein Paar $rank auf dem Board — damit ist ein Full House möglich.';
  }

  @override
  String noteOvercard(String rank) {
    return '$rank auf dem Board — wer diese Karte hält, schlägt dein Paar.';
  }

  @override
  String get noteScaryForEveryone =>
      'So ein Board ist schwer mitzugehen — für die anderen genauso wie für dich.';

  @override
  String get rankTwos => 'Zweien';

  @override
  String get rankThrees => 'Dreien';

  @override
  String get rankFours => 'Vieren';

  @override
  String get rankFives => 'Fünfen';

  @override
  String get rankSixes => 'Sechsen';

  @override
  String get rankSevens => 'Siebenen';

  @override
  String get rankEights => 'Achten';

  @override
  String get rankNines => 'Neunen';

  @override
  String get rankTens => 'Zehnen';

  @override
  String get rankJacks => 'Buben';

  @override
  String get rankQueens => 'Damen';

  @override
  String get rankKings => 'Königen';

  @override
  String get rankAces => 'Assen';

  @override
  String get boardNotes => 'Das Board lesen';

  @override
  String get boardNotesAbout =>
      'Unter deiner Hand: was das Board möglich macht — Flush, Straße, Full House — und was dir noch fehlt. Die Gefahr gilt auch für die anderen: ein Board, auf dem niemand gern mitgeht, ist eines, auf dem sich ein Einsatz lohnt.';

  @override
  String get adviceCloseButRandom =>
      'Knapp — aber die Rechnung nimmt an, dass die anderen zufällige Karten halten. Wer erhöht, hat meistens bessere.';

  @override
  String get rankOneTwo => 'Zwei';

  @override
  String get rankOneThree => 'Drei';

  @override
  String get rankOneFour => 'Vier';

  @override
  String get rankOneFive => 'Fünf';

  @override
  String get rankOneSix => 'Sechs';

  @override
  String get rankOneSeven => 'Sieben';

  @override
  String get rankOneEight => 'Acht';

  @override
  String get rankOneNine => 'Neun';

  @override
  String get rankOneTen => 'Zehn';

  @override
  String get rankOneJack => 'Bube';

  @override
  String get rankOneQueen => 'Dame';

  @override
  String get rankOneKing => 'König';

  @override
  String get rankOneAce => 'Ass';

  @override
  String adviceRaiseLittle(String amount) {
    return 'Etwas erhöhen, auf $amount';
  }

  @override
  String adviceRaiseLot(String amount) {
    return 'Kräftig erhöhen, auf $amount';
  }

  @override
  String get showOdds => 'Prozente einblenden';

  @override
  String get showOddsAbout =>
      'Für alle, die die Rechnung hinter dem Rat sehen wollen: wie oft deine Hand gewinnt und wie oft sie gewinnen müsste. Standardmäßig aus — der Rat sagt es in Worten.';

  @override
  String get whyStrongStart => 'diese zwei Karten sind eine Erhöhung wert';

  @override
  String get whyWeakStart =>
      'dafür lohnt es sich nicht, einen Flop zu bezahlen';

  @override
  String get whyCheapLook => 'die nächste Karte kostet fast nichts';

  @override
  String get whyFreeLook => 'es kostet nichts, dabeizubleiben';

  @override
  String get whyWorthPrice => 'was du hältst, ist den Preis wert';

  @override
  String get whyTooExpensive => 'zu teuer für das, was du hältst';

  @override
  String get whyNothingThere => 'da ist nichts, und es kommt auch nichts';

  @override
  String get whyAhead => 'du liegst gerade wahrscheinlich vorn';

  @override
  String get whyNothingToBet => 'dafür lohnt sich noch kein Einsatz';

  @override
  String get haveRoyalFlush => 'Du hast einen Royal Flush.';

  @override
  String get adviceHint => 'Vorschlag';

  @override
  String get adviceWhatIsThis => 'Was ist das?';

  @override
  String get adviceExplainTitle => 'Ein Vorschlag, keine Regel';

  @override
  String get adviceExplainBody =>
      'Das ist die Linie, die der Bot des Tisches an deiner Stelle spielen würde — derselbe, den du dir an den Tisch setzen kannst. Er schätzt aus deinen Karten gegen zufällige Hände, ist deshalb etwas zu optimistisch und sieht nicht, wie die anderen wirklich spielen.\n\nZum Bluffen wird er dir nie raten, und das ist die halbe Miete beim Poker. Nimm ihn als zweite Meinung, solange du die Muster lernst — und übergeh ihn, sobald du einen Grund dafür hast.';

  @override
  String handHighCardOf(String rank) {
    return '$rank hoch';
  }

  @override
  String handPairOf(String rank) {
    return 'Paar $rank';
  }

  @override
  String handTwoPairOf(String high, String low) {
    return 'Zwei Paare, $high und $low';
  }

  @override
  String handTripsOf(String rank) {
    return 'Drilling $rank';
  }

  @override
  String handStraightTo(String rank) {
    return 'Straße bis $rank';
  }

  @override
  String handFlushTo(String rank) {
    return 'Flush, $rank hoch';
  }

  @override
  String handFullHouseOf(String high, String low) {
    return 'Full House, $high über $low';
  }

  @override
  String handQuadsOf(String rank) {
    return 'Vierling $rank';
  }

  @override
  String handStraightFlushTo(String rank) {
    return 'Straight Flush bis $rank';
  }

  @override
  String handStartSuited(String high, String low) {
    return '$high-$low suited';
  }

  @override
  String handStartOffsuit(String high, String low) {
    return '$high-$low offsuit';
  }

  @override
  String get sittingOutNotice => 'Du bist abwesend und bekommst keine Karten.';

  @override
  String get youFolded => 'Du hast gepasst';

  @override
  String get showCoins => 'Beträge in Chips anzeigen';

  @override
  String get showBigBlinds => 'Beträge in Big Blinds anzeigen';

  @override
  String get yourTurnBanner => 'Du bist dran';

  @override
  String yourTurnBannerTime(int seconds) {
    return 'Du bist dran · $seconds s';
  }

  @override
  String blindsUpIn(String time) {
    return 'Blinds steigen in $time';
  }

  @override
  String get adminBlindsUp => 'Blinds jetzt erhöhen';

  @override
  String adminBlindsRaised(String blinds) {
    return 'Blinds erhöht auf $blinds';
  }

  @override
  String get joinSeatLabel => 'Platz';

  @override
  String get joinSeatAny => 'Beliebiger freier Platz';

  @override
  String get joinAvatarLabel => 'Avatar';

  @override
  String get errSeatTaken =>
      'Dieser Platz wurde gerade belegt. Wähle einen anderen.';

  @override
  String get replayTitle => 'Hand nachspielen';

  @override
  String get replayOpen => 'Nachspielen';

  @override
  String get replayNoHands => 'Noch keine Hände gespielt';

  @override
  String replayLoadFailed(String message) {
    return 'Hände konnten nicht geladen werden: $message';
  }

  @override
  String get replayStart => 'Vor dem Geben';

  @override
  String get replayPlay => 'Abspielen';

  @override
  String get replayPause => 'Pause';

  @override
  String get replayPrev => 'Zurück';

  @override
  String get replayNext => 'Weiter';

  @override
  String replayStep(int step, int total) {
    return '$step / $total';
  }

  @override
  String get replayBackToList => 'Alle Hände';

  @override
  String replayReveals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spieler zeigen ihre Karten',
      one: 'Ein Spieler zeigt seine Karten',
    );
    return '$_temp0';
  }

  @override
  String get replayPrevHand => 'Vorherige Hand';

  @override
  String get replayNextHand => 'Nächste Hand';

  @override
  String logDeadBlind(String name, String amount) {
    return '$name setzt einen toten Big Blind $amount (Platzwechsel)';
  }

  @override
  String logPlayerMoved(String name, int seat) {
    return '$name wechselt auf Platz $seat';
  }

  @override
  String get takeSeatHint => 'Beim nächsten Geben hierher wechseln';

  @override
  String get seatPendingYou => 'Du, nächste Hand';

  @override
  String changeSeatTitle(int seat) {
    return 'Auf Platz $seat wechseln?';
  }

  @override
  String changeSeatBody(String amount) {
    return 'Der Wechsel passiert beim nächsten Geben. Ein Platzwechsel kostet in deiner nächsten Hand einen toten Big Blind von $amount (so kann niemand die Blinds umgehen), und du kannst erst nach drei Händen wieder wechseln.';
  }

  @override
  String get changeSeatConfirm => 'Wechseln';

  @override
  String get menuMore => 'Menü';

  @override
  String get takeSeat => 'Platz nehmen';

  @override
  String get panelClose => 'Leiste schließen';

  @override
  String get otherTable => 'Anderer Tisch';

  @override
  String get voiceJoin => 'Am Voice-Chat teilnehmen';

  @override
  String get voiceJoinHint =>
      'Audio direkt zwischen den Browsern; der Server hört nichts. Braucht ein Mikrofon und HTTPS (oder localhost).';

  @override
  String get voiceTitle => 'Voice-Chat';

  @override
  String get voiceOn => 'Voice-Chat an';

  @override
  String get voiceOff => 'Voice-Chat aus';

  @override
  String get voiceMute => 'Mikrofon stummschalten';

  @override
  String get voiceUnmute => 'Mikrofon einschalten';

  @override
  String get voiceUnavailable =>
      'Voice-Chat ist hier nicht möglich: der Browser gibt das Mikrofon nur über HTTPS oder localhost frei.';

  @override
  String get voiceSpeaking => 'spricht';

  @override
  String get menuPreferences => 'Einstellungen';

  @override
  String get menuTable => 'Tisch';

  @override
  String get settingsTableRules => 'Tischregeln';

  @override
  String get settingsTableRulesHint => 'Blinds, Zeiten, Rebuys, Spielvariante';

  @override
  String get settingsVoiceVideo => 'Sprache & Video';

  @override
  String get settingsVoiceVideoHint => 'Mikrofon, Kamera, Netzwerkcheck';

  @override
  String get settingsPreferencesHint =>
      'Ton, Deck, Chips, Plätze, Darstellungsgröße, Sprache, Design';

  @override
  String get settingsTableHint =>
      'Dein Hut, die Tischregeln, anderer Tisch, verlassen';

  @override
  String get hostControls => 'Spielsteuerung';

  @override
  String get hostControlsHint =>
      'Starten, pausieren, beenden, Blinds erhöhen, Admin-Key';

  @override
  String get hostPlayersHint => 'Chips, stummschalten, rauswerfen';

  @override
  String get hostChat => 'Chat-Moderation';

  @override
  String get hostChatHint => 'Nachrichten entfernen';

  @override
  String get hostHandsHint => 'Letzte Hände und Replay';

  @override
  String turnOf(String name, int seconds) {
    return '$name ist dran · $seconds s';
  }

  @override
  String showdownStrip(int seconds) {
    return 'Showdown · $seconds s';
  }

  @override
  String nextHandIn(int seconds) {
    return 'Nächste Hand in $seconds s';
  }

  @override
  String get adminUnsavedChanges => 'Du hast ungespeicherte Änderungen.';

  @override
  String get adminDiscard => 'Verwerfen';

  @override
  String get voiceMicOn => 'Mikrofon an';

  @override
  String get voiceMicMuted => 'Mikrofon stumm';

  @override
  String get joinAvatarChange => 'Avatar ändern';

  @override
  String get hatTitle => 'Hut';

  @override
  String get hatChange => 'Hut ändern';

  @override
  String get lookTitle => 'Avatar & Hut';

  @override
  String get selfMenuTitle => 'Du';

  @override
  String get hatNone => 'Kein Hut';

  @override
  String get showHats => 'Hüte der anderen anzeigen';

  @override
  String get showHeat => 'Siegesserien anzeigen';

  @override
  String get playerMenuLocal => 'Nur für dich';

  @override
  String get playerMenuLocalHint =>
      'Diese Einstellungen gelten nur auf diesem Gerät und werden beim Verlassen des Tischs vergessen. Der Spieler merkt nichts davon.';

  @override
  String get playerMenuEveryone => 'Für alle (Host)';

  @override
  String get hostMuteAll => 'Chat, Sticker und Zeichnungen stummschalten';

  @override
  String get hostMic => 'Mikrofon';

  @override
  String get hostCamera => 'Kamera';

  @override
  String get hostOnlyPlayerUnmutes =>
      'Der Host kann das nur ausschalten; einschalten kann es nur der Spieler';

  @override
  String get peerVolume => 'Lautstärke';

  @override
  String get peerMute => 'Stimme stummschalten';

  @override
  String get peerHideVideo => 'Video ausblenden';

  @override
  String get peerHideHat => 'Hut ausblenden';

  @override
  String get peerHideHeat => 'Siegesserie ausblenden';

  @override
  String get peerHideStickers => 'Sticker ausblenden';

  @override
  String get sayPhrases => 'Sprüche';

  @override
  String get sayStickers => 'Sticker';

  @override
  String get landingStickers => 'Sticker: Noto Emoji (CC BY 4.0)';

  @override
  String get peerReset => 'Zurücksetzen';

  @override
  String get botSection => 'Bots';

  @override
  String get botHint =>
      'Niemanden zum Fragen oder fehlt einer? Setz einen Bot dazu: er spielt selbst, und du wirfst ihn raus wie jeden anderen.';

  @override
  String get botTableFull =>
      'Alle Plätze sind besetzt. Mach einen frei für einen Bot.';

  @override
  String get botAdd => 'Bot dazusetzen';

  @override
  String botAdded(String name) {
    return '$name hat sich gesetzt';
  }

  @override
  String get botSeatMark => 'Bot';

  @override
  String get botSeatHint => 'Auf diesem Platz spielt ein Programm, kein Mensch';

  @override
  String get botSeatFill => 'Bot setzen';

  @override
  String get botSeatFillHint => 'Diesen Platz mit einem Bot besetzen';

  @override
  String get peerMutedMark => 'Für dich stummgeschaltet';

  @override
  String get peerQuietMark => 'Für dich leiser gestellt';

  @override
  String get peerNoVideoMark => 'Video für dich ausgeblendet';

  @override
  String heatBadge(String heat) {
    String _temp0 = intl.Intl.selectLogic(heat, {
      '1': 'Läuft warm: 2 Hände in Folge',
      '2': 'Läuft heiß: 3 Hände in Folge',
      '3': 'Brennt: 4 oder mehr Hände in Folge',
      'other': 'Läuft heiß',
    });
    return '$_temp0';
  }

  @override
  String hatName(String hat) {
    String _temp0 = intl.Intl.selectLogic(hat, {
      'top_hat': 'Zylinder',
      'cowboy': 'Cowboyhut',
      'crown': 'Krone',
      'party': 'Partyhut',
      'beanie': 'Mütze',
      'wizard': 'Zauberhut',
      'chef': 'Kochmütze',
      'pirate': 'Piratenhut',
      'cap': 'Baseballkappe',
      'halo': 'Heiligenschein',
      'viking': 'Wikingerhelm',
      'sombrero': 'Sombrero',
      'fedora': 'Fedora',
      'bowler': 'Melone',
      'santa': 'Weihnachtsmütze',
      'tiara': 'Diadem',
      'propeller': 'Propellermütze',
      'bunny_ears': 'Hasenohren',
      'flower_crown': 'Blumenkranz',
      'headband': 'Stirnband',
      'other': 'Hut',
    });
    return '$_temp0';
  }

  @override
  String get joinPickSeat => 'Platz wählen (optional)';

  @override
  String get joinPickSeatHide => 'Plätze ausblenden';

  @override
  String get displaySize => 'Darstellungsgröße';

  @override
  String get displaySizeHint => 'Größere Karten, Chips, Buttons und Schrift.';

  @override
  String get displayNormal => 'Normal';

  @override
  String get displayLarge => 'Groß';

  @override
  String get displayExtraLarge => 'Sehr groß';

  @override
  String get handLine => 'Zeile „Deine Hand“';

  @override
  String get handLineOff => 'Aus';

  @override
  String get handLineBoard => 'Auf dem Tisch';

  @override
  String get handLineBottom => 'Unter dem Tisch';

  @override
  String get invite => 'Einladen';

  @override
  String get inviteTitle => 'Spieler einladen';

  @override
  String get inviteHint =>
      'Teile diesen Link oder lass den Code scannen. Der Link wurde in die Zwischenablage kopiert.';

  @override
  String invitePlayers(int count) {
    return 'Spieler ($count)';
  }

  @override
  String inviteSpectators(int count) {
    return 'Zuschauer ($count)';
  }

  @override
  String get inviteNobody => 'Noch niemand';

  @override
  String get winnerBadge => 'Gewinner';

  @override
  String winsLine(String name, String amount) {
    return '$name gewinnt $amount';
  }

  @override
  String winsLineWith(String name, String amount, String description) {
    return '$name gewinnt $amount mit $description';
  }

  @override
  String get revealInOrder => 'Der Reihe nach (geschlagene Hände mucken)';

  @override
  String get badgeMucked => 'Gemuckt';

  @override
  String logMucks(String name) {
    return '$name muckt';
  }

  @override
  String get micTitle => 'Mikrofon';

  @override
  String get micHint =>
      'Der Voice-Chat läuft direkt zwischen den Browsern. Dein Mikrofon geht nur an die Spieler an diesem Tisch.';

  @override
  String get micStateOff => 'Voice-Chat aus';

  @override
  String get micStateOn => 'Mikrofon an';

  @override
  String get micStateMuted => 'Mikrofon stumm';

  @override
  String get voiceMutedByHost =>
      'Der Gastgeber hat dein Mikrofon stummgeschaltet. Du kannst es selbst wieder einschalten.';

  @override
  String get adminMuteVoice => 'Mikrofon stummschalten';

  @override
  String get adminMutedVoice => 'Mikrofon stumm';

  @override
  String adminPlayerActions(String name) {
    return '$name';
  }

  @override
  String get adminMuteChat => 'Chat stummschalten';

  @override
  String get adminUnmuteChat => 'Chat freigeben';

  @override
  String get sayTitle => 'Sag etwas';

  @override
  String get sayButton => 'Kurzer Spruch';

  @override
  String get phraseNiceHand => 'Schöne Hand';

  @override
  String get phraseNiceCall => 'Guter Call';

  @override
  String get phraseNiceFold => 'Guter Fold';

  @override
  String get phraseNiceBluff => 'Schöner Bluff';

  @override
  String get phraseWellPlayed => 'Gut gespielt';

  @override
  String get phraseGg => 'GG';

  @override
  String get phraseThanks => 'Danke';

  @override
  String get phraseSorry => 'Sorry';

  @override
  String get phraseWow => 'Wow';

  @override
  String get phraseOops => 'Ups';

  @override
  String get phraseFurious => 'Ich koche vor Wut';

  @override
  String get phraseLol => 'LOL';

  @override
  String get phraseHurryUp => 'Mach hinne';

  @override
  String get phraseBrb => 'Bin gleich zurück';

  @override
  String get tabSettings => 'Einstellungen';

  @override
  String get setTimeBank => 'Zeitbank (Sekunden, 0 = aus)';

  @override
  String get errTimeBank => '0 bis 120 Sekunden';

  @override
  String get setTimeBankRefill => 'Zeitbank-Auffüllung pro Hand (Sekunden)';

  @override
  String get errTimeBankRefill => '0 bis 30 Sekunden';

  @override
  String get setAllowStraddle => 'Straddle erlauben';

  @override
  String get setRunItTwice => 'Run it twice anbieten';

  @override
  String logStraddle(String name, String amount) {
    return '$name setzt Straddle $amount';
  }

  @override
  String logBoard2(String street, String cards) {
    return 'Board 2 · $street: $cards';
  }

  @override
  String boardLabel(int n) {
    return 'Board $n';
  }

  @override
  String get badgeStraddle => 'STR';

  @override
  String timeBankStrip(int seconds) {
    return 'Zeitbank · $seconds s';
  }

  @override
  String timeBankLeft(int seconds) {
    return 'Zeitbank $seconds s';
  }

  @override
  String get straddleToggle => 'Straddle';

  @override
  String get straddleHint =>
      'Vor dem Geben den doppelten Big Blind setzen, wenn du links vom Big Blind sitzt.';

  @override
  String get runTwiceQuestion => 'Run it twice?';

  @override
  String get runTwiceYes => 'Ja, zweimal';

  @override
  String get runTwiceNo => 'Nein, einmal';

  @override
  String get runTwiceWaiting => 'Warte auf die anderen…';

  @override
  String get runTwiceDeclined => 'Es wird einmal gespielt';

  @override
  String get lbHandsPlayed => 'Hände gespielt';

  @override
  String get lbVpip => 'Freiwillig im Pot';

  @override
  String get lbShowdowns => 'Showdowns gewonnen / gesehen';

  @override
  String placeLabel(int place) {
    return '$place.';
  }

  @override
  String get outBadge => 'Raus';

  @override
  String get logExportText => 'Als Text exportieren';

  @override
  String get logExportJson => 'Als JSON exportieren';

  @override
  String get logExported => 'Verlauf exportiert';

  @override
  String get notifyTurn => 'Benachrichtigen, wenn ich dran bin';

  @override
  String get notifyTurnHint =>
      'Eine Systembenachrichtigung (und Vibration am Handy), wenn der Tab im Hintergrund ist.';

  @override
  String get notifyDenied =>
      'Benachrichtigungen sind in diesem Browser blockiert.';

  @override
  String get notifyTitle => 'Du bist dran';

  @override
  String notifyBody(String table) {
    return 'Du bist dran bei $table';
  }

  @override
  String get cameraTitle => 'Kamera';

  @override
  String get cameraOn => 'Kamera an';

  @override
  String get cameraOff => 'Kamera aus';

  @override
  String get cameraHint =>
      'Ein kleines Video neben deinem Avatar, direkt zwischen den Browsern wie die Sprache. Am besten bis sechs Spieler.';

  @override
  String get cameraUnavailable =>
      'Der Browser hat die Kamera nicht freigegeben.';

  @override
  String get cameraOffByHost =>
      'Der Gastgeber hat deine Kamera ausgeschaltet. Du kannst sie wieder einschalten.';

  @override
  String get adminCameraOff => 'Kamera ausschalten';

  @override
  String get adminCameraOffDone => 'Kamera ausgeschaltet';

  @override
  String get cameraJoinHint =>
      'Zeigt ein kleines Kamerabild neben deinem Avatar (schaltet auch den Voice-Chat ein). Der Browser fragt einmal nach der Kamera.';

  @override
  String get showCameras => 'Kameras der anderen anzeigen';

  @override
  String get showCamerasHint =>
      'Aus spart Bandbreite: die anderen senden dir kein Video mehr. Deine eigene Kamera bleibt unberührt.';

  @override
  String get scFocusAmount =>
      'Erhöhungsbetrag eintippen (Esc verlässt das Feld)';

  @override
  String get showdownSpotlight => 'Showdown-Spotlight';

  @override
  String spotlightSplit(String names, String description) {
    return 'Geteilter Pot – $names: $description';
  }

  @override
  String get lbAllTime => 'Gesamt';

  @override
  String lbAllTimeNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Summe aus $count beendeten Runden an diesem Tisch',
      one: 'Summe aus 1 beendeten Runde an diesem Tisch',
      zero: 'Noch keine Runde beendet',
    );
    return '$_temp0';
  }

  @override
  String get lbAllTimeEmpty =>
      'Noch nichts hier. Sobald eine Runde endet, bleibt ihr Ergebnis erhalten und wird hier aufsummiert – eine neue Runde an diesem Tisch löscht das nicht mehr.';

  @override
  String get lbAllTimeFailed =>
      'Die Gesamtwertung konnte nicht geladen werden.';

  @override
  String get lbRetry => 'Erneut versuchen';

  @override
  String lbRoundsPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Runden',
      one: '1 Runde',
    );
    return '$_temp0';
  }

  @override
  String lbRoundsWon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Siege',
      one: '1 Sieg',
    );
    return '$_temp0';
  }

  @override
  String lbRoundTitle(int index) {
    return 'Runde $index';
  }

  @override
  String get lbExportPdf => 'PDF exportieren';

  @override
  String get lbExported => 'Wertung exportiert';

  @override
  String get lbExportFailed => 'Der Export ist fehlgeschlagen.';

  @override
  String get lbPdfTitle => 'Wertung';

  @override
  String lbPdfGenerated(String when) {
    return 'Exportiert $when';
  }

  @override
  String get lbPdfAllTimeNote =>
      'Alle beendeten Runden an diesem Tisch, zusammengerechnet.';

  @override
  String get lbPdfNoRounds => 'Noch keine Runde beendet.';

  @override
  String get lbColRank => '#';

  @override
  String get lbColPlayer => 'Spieler';

  @override
  String get lbColRounds => 'Runden';

  @override
  String get lbColWins => 'Siege';

  @override
  String get lbColNet => 'Saldo';

  @override
  String get lbColStack => 'Stack';

  @override
  String get lbColHands => 'Hände';

  @override
  String get lbColHandsWon => 'Hände gewonnen';

  @override
  String get lbBot => 'Bot';

  @override
  String get lbScopeSession => 'Diese Session';

  @override
  String lbSessionNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Summe aus $count beendeten Runden dieser Session',
      one: 'Summe aus 1 beendeten Runde dieser Session',
      zero: 'In dieser Session ist noch keine Runde beendet',
    );
    return '$_temp0';
  }

  @override
  String get lbIncludesLive => 'Mit der laufenden Runde';

  @override
  String get lbLiveRound => 'jetzt';

  @override
  String get lbChartTitle => 'Saldo über die Runden';

  @override
  String lbChartTop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die besten $count gezeigt',
      one: 'Nur der Beste gezeigt',
    );
    return '$_temp0';
  }

  @override
  String lbChartAfterRound(int index) {
    return 'Nach Runde $index';
  }

  @override
  String get lbRounds => 'Runden';

  @override
  String lbRoundWonBy(String name) {
    return 'gewonnen von $name';
  }

  @override
  String lbBiggestPotLine(String amount, String names, int hand) {
    return 'Größter Pot $amount: $names, Hand #$hand';
  }

  @override
  String get lbPlayerDetailsHint => 'Tippe auf einen Spieler für seine Runden';

  @override
  String get lbBestPlace => 'Beste Platzierung';

  @override
  String get lbHistory => 'Runde für Runde';

  @override
  String get lbStatRounds => 'Runden gespielt / gewonnen';
}
