// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Showdown';

  @override
  String get landingTagline => 'Texas Hold\'em for your private group.';

  @override
  String get landingCodeLabel => 'Table link or code';

  @override
  String get landingCodePlaceholder =>
      'https://example.com/t/k7m2p9xq4w or k7m2p9xq4w';

  @override
  String get landingJoin => 'Open table';

  @override
  String get landingInvalidCode =>
      'That doesn\'t look like a table link or code.';

  @override
  String landingServerVersion(String version) {
    return 'Server $version';
  }

  @override
  String get landingSource => 'Source on GitHub';

  @override
  String landingCreatedBy(String author) {
    return 'Created by $author';
  }

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundBody => 'There is nothing at this address.';

  @override
  String get notFoundHome => 'Back to start';

  @override
  String get themeToggle => 'Toggle light/dark theme';

  @override
  String get languageToggle => 'Switch language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGerman => 'German';

  @override
  String get joinTitle => 'Join table';

  @override
  String joinSeats(int seated, int max) {
    return '$seated of $max seats taken';
  }

  @override
  String get joinStateWaiting => 'Waiting for players';

  @override
  String get joinStateRunning => 'Running';

  @override
  String get joinStatePaused => 'Paused';

  @override
  String get joinStateEnded => 'Ended';

  @override
  String joinBlinds(String small, String big) {
    return 'Blinds $small/$big';
  }

  @override
  String get joinNameLabel => 'Your name';

  @override
  String get joinNamePlaceholder => '1-20 characters';

  @override
  String get joinPasswordLabel => 'Table password';

  @override
  String get joinButton => 'Join';

  @override
  String get spectateButton => 'Spectate';

  @override
  String get joinNameInvalid => 'Use 1-20 letters, digits, spaces, _ - .';

  @override
  String get joinPasswordRequired => 'Please enter the table password.';

  @override
  String get joinLoadFailed => 'Could not load this table.';

  @override
  String get joinTableEnded => 'This table has ended.';

  @override
  String get joinClosed => 'Joining is closed for this table.';

  @override
  String get joinSpectatorsOff => 'Spectators are not allowed at this table.';

  @override
  String get tableNotFound => 'Table not found';

  @override
  String get retry => 'Retry';

  @override
  String get errWrongPassword => 'Wrong password';

  @override
  String get errNameTaken => 'That name is already taken';

  @override
  String get errTableFull => 'The table is full';

  @override
  String get errJoinsClosed => 'Joining is closed';

  @override
  String get errTableEnded => 'The table has ended';

  @override
  String get errInvalidName => 'Invalid name';

  @override
  String get errSpectatorsDisabled => 'Spectators are not allowed';

  @override
  String get errRateLimited => 'Too many requests, please try again shortly';

  @override
  String errGeneric(String message) {
    return 'Something went wrong: $message';
  }

  @override
  String get errNotYourTurn => 'It is not your turn';

  @override
  String get errIllegalAction => 'That action is not allowed right now';

  @override
  String get errAmountOutOfRange => 'Amount out of range';

  @override
  String handNumber(int number) {
    return 'Hand #$number';
  }

  @override
  String blindsShort(String small, String big) {
    return 'Blinds $small/$big';
  }

  @override
  String get connConnected => 'Connected';

  @override
  String get connConnecting => 'Connecting...';

  @override
  String connReconnecting(int attempt) {
    return 'Reconnecting... (attempt $attempt)';
  }

  @override
  String get connDisconnected => 'Disconnected';

  @override
  String get replacedTitle => 'Connected elsewhere';

  @override
  String get replacedBody => 'This seat is now used by another connection.';

  @override
  String get reconnectHere => 'Reconnect here';

  @override
  String get kickedTitle => 'Removed from the table';

  @override
  String get kickedBody => 'The admin removed you from this table.';

  @override
  String get sessionExpiredTitle => 'Session expired';

  @override
  String get sessionExpiredBody =>
      'Your session is no longer valid. Please join again.';

  @override
  String get tableEndedTitle => 'Table ended';

  @override
  String get finalStandings => 'Final standings';

  @override
  String get backToJoin => 'Back to the table page';

  @override
  String get newRoundTitle => 'New round started';

  @override
  String get newRoundBody =>
      'The host opened a new round on this table. Your seat is still yours.';

  @override
  String get backToTable => 'Back to the table';

  @override
  String get lastRoundTitle => 'Last round';

  @override
  String lastRoundHands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hands',
      one: '1 hand',
    );
    return '$_temp0';
  }

  @override
  String get thisRound => 'This round';

  @override
  String get serverRestarting =>
      'The server is restarting, reconnecting shortly...';

  @override
  String get leave => 'Leave';

  @override
  String get leaveConfirmTitle => 'Leave the table?';

  @override
  String get leaveConfirmBody =>
      'Your seat will be freed. If a hand is running you fold.';

  @override
  String get cancel => 'Cancel';

  @override
  String get accountSignInTitle => 'Sign in';

  @override
  String get accountSignInBody =>
      'Your profile keeps your statistics across tables. You can always play as a guest instead.';

  @override
  String get accountCreateTitle => 'Create a profile';

  @override
  String get accountCreateBody =>
      'Pick a name and a password. No email, nothing to confirm — you get one recovery code instead.';

  @override
  String get accountHandle => 'Name (a–z, 0–9, _)';

  @override
  String get accountPassword => 'Password (at least 8 characters)';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountCreate => 'Create profile';

  @override
  String get accountNeedOne => 'No profile yet? Create one';

  @override
  String get accountHaveOne => 'Already have a profile? Sign in';

  @override
  String get accountMissingFields => 'Please fill in both fields.';

  @override
  String get accountHandleTaken => 'That name is taken.';

  @override
  String get accountBadCredentials => 'Wrong name or password.';

  @override
  String get accountsOff => 'This instance has no player profiles.';

  @override
  String get revokedNeedsApp =>
      'You need the Revoked app on your phone or on this device.';

  @override
  String get revokedScan =>
      'Scan this code with your phone, then approve in the Revoked app.';

  @override
  String get revokedScanElsewhere =>
      'Is Revoked on another device? Scan this code there.';

  @override
  String get revokedOpenHere => 'Open Revoked here';

  @override
  String get revokedServerChange => 'Change';

  @override
  String revokedServerUseDefault(String server) {
    return 'Use $server';
  }

  @override
  String get revokedWrongServer =>
      'Your Revoked app is signed in to a different server. Change the server here and try again.';

  @override
  String get revokedBack => 'Back';

  @override
  String get revokedOnlyBody =>
      'A profile keeps your statistics across tables. You sign in with Revoked, without a password. You can always play as a guest instead.';

  @override
  String get revokedInBrowser => 'Without the app: continue in the browser';

  @override
  String get accountByPassword => 'Sign in with a password from before';

  @override
  String get accountByRevoked => 'Sign in with Revoked';

  @override
  String get revokedOr => 'or';

  @override
  String get revokedServerLabel => 'Your revoked server';

  @override
  String get revokedServerHint => 'revoked.example';

  @override
  String get revokedServerBody =>
      'Any revoked server works — type the address of the one you use.';

  @override
  String get revokedServerUse => 'Use this server';

  @override
  String get revokedContinue => 'Continue';

  @override
  String revokedCheckCode(String code) {
    return 'Approve the request showing $code.';
  }

  @override
  String get revokedChooseTitle => 'Pick your name';

  @override
  String revokedChooseBody(String server) {
    return '$server vouched for you. Choose the name you play under here; there is no password to set.';
  }

  @override
  String get revokedFailed => 'That sign-in did not finish. Please try again.';

  @override
  String get revokedDeclined => 'The sign-in was declined.';

  @override
  String get revokedExpired =>
      'That sign-in took too long. Please start again.';

  @override
  String get nowPlayingOpen => 'Now playing link';

  @override
  String get nowPlayingTitle => 'Your table, in your vault';

  @override
  String get nowPlayingBody =>
      'Showdown can keep one entry in your Revoked vault saying which table you are at. You get a link to paste wherever you like — it always points at the table you are at now, and it goes quiet when you stand up.';

  @override
  String get nowPlayingConnect => 'Connect your vault';

  @override
  String get nowPlayingConnectTitle => 'Connect your vault';

  @override
  String get nowPlayingLinkLabel => 'Your link';

  @override
  String get nowPlayingCopy => 'Copy link';

  @override
  String get nowPlayingCopied => 'Link copied.';

  @override
  String nowPlayingAt(String what) {
    return 'Currently: $what';
  }

  @override
  String get nowPlayingIdle => 'Not at a table';

  @override
  String get nowPlayingOff => 'Turn off';

  @override
  String get nowPlayingOffBody =>
      'The link stops working and Showdown gives up the connection. The entry stays in your vault, because it is yours.';

  @override
  String get nowPlayingYours =>
      'The entry and the link are yours: you can pause Showdown, change what it may do, or revoke the link in your Revoked app at any time.';

  @override
  String get nowPlayingPaused =>
      'You paused Showdown in your Revoked app, so the entry is not being updated. Resume it there and it carries on.';

  @override
  String get nowPlayingLapsed =>
      'The connection has lapsed — they last 90 days. Connect again to carry on.';

  @override
  String get nowPlayingNeedsRevoked =>
      'Sign in with Revoked to use this: the vault written to is the server you sign in with.';

  @override
  String get nowPlayingNotPermitted =>
      'Showdown was not given a section of its own, so there is nothing for it to keep. Try again and leave that part on.';

  @override
  String get nowPlayingFailed => 'That did not finish. Please try again.';

  @override
  String get munkkiOpen => 'Poker nights in Munkki';

  @override
  String get munkkiTitle => 'Poker nights in Munkki';

  @override
  String get munkkiBody =>
      'After an evening of poker, Showdown sends your Munkki a recap: the leaderboard, the biggest pot, the best hands. You decide on your phone whether your huddle gets to see it.';

  @override
  String get munkkiPrivacy =>
      'The recap names everybody at the table and their chips. It is encrypted: only the phone that scans this code can read it, Munkki\'s server cannot.';

  @override
  String get munkkiConnect => 'Connect Munkki';

  @override
  String get munkkiScan =>
      'Scan this code with your phone, then approve in Munkki.';

  @override
  String get munkkiScanElsewhere =>
      'Is Munkki on another device? Scan this code there.';

  @override
  String get munkkiOpenHere => 'Open Munkki here';

  @override
  String get munkkiUnreachable =>
      'Munkki is not answering right now. Showdown keeps trying.';

  @override
  String get munkkiConnected => 'Connected. Your poker nights go to Munkki.';

  @override
  String munkkiWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recaps are still on their way.',
      one: '1 recap is still on its way.',
    );
    return '$_temp0';
  }

  @override
  String get munkkiGone =>
      'Munkki no longer knows this connection. Connect again to carry on.';

  @override
  String get munkkiExpired => 'This code has expired. Please connect again.';

  @override
  String get munkkiFailed => 'That did not work. Please try again.';

  @override
  String get munkkiOff => 'Disconnect';

  @override
  String get munkkiOffBody =>
      'Really disconnect? Showdown then sends Munkki no more recaps. What you already shared stays in Munkki.';

  @override
  String get muffinTitle => 'Muffin';

  @override
  String get muffinBody =>
      'In Muffin you see the apps of kiunke.dev in one place, report bugs and follow what becomes of your wishes.';

  @override
  String get muffinPrivacy =>
      'Muffin is sent your player name, the version of Showdown and your browser. Tables, chats and hands are not sent.';

  @override
  String get muffinConnect => 'Connect to Muffin';

  @override
  String get muffinCodeBody =>
      'Confirm the connection in Muffin. If Muffin is open on another device, enter this code there. It is valid for 10 minutes.';

  @override
  String get muffinOpenLink => 'Continue in Muffin';

  @override
  String get muffinCopy => 'Copy code';

  @override
  String get muffinConnected => 'Your profile is connected in Muffin.';

  @override
  String get muffinOff => 'Disconnect';

  @override
  String get muffinOffBody =>
      'Really disconnect? Muffin then deletes what it knows about this profile. Your reports stay.';

  @override
  String get muffinSignIn => 'Sign in to connect your profile to Muffin.';

  @override
  String get muffinOffHere => 'This instance does not work with Muffin.';

  @override
  String get muffinUnreachable =>
      'Muffin is not answering right now. Please try again later.';

  @override
  String get muffinRetry => 'Try again';

  @override
  String get muffinFailed => 'That did not work. Please try again.';

  @override
  String get accountRecoveryTitle => 'Write this down';

  @override
  String get accountRecoveryBody =>
      'This code is the only way back into your profile if you forget your password. It is shown once and never again — no email is sent.';

  @override
  String get accountRecoveryDone => 'I wrote it down';

  @override
  String get accountRecoveryCopy => 'Copy code';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountHandleLabel => 'Name';

  @override
  String get accountDisplayName => 'Shown as';

  @override
  String get accountStatsSoon =>
      'Your profile marks your seat. Statistics, best hands and achievements follow.';

  @override
  String get accountChangePassword => 'Change password';

  @override
  String get accountCurrentPassword => 'Current password';

  @override
  String get accountNewPassword => 'New password';

  @override
  String get accountSavePassword => 'Save';

  @override
  String get accountPasswordHint =>
      'A new password signs your other devices out and gives you a new recovery code.';

  @override
  String get accountMenu => 'Profile';

  @override
  String get accountMenuHint => 'Your profile, password and sign out';

  @override
  String get statsTitle => 'Your statistics';

  @override
  String get statsEmpty =>
      'Nothing yet — play a hand while signed in and it lands here.';

  @override
  String get statsOpen => 'Statistics';

  @override
  String statsSince(String date) {
    return 'Playing since $date';
  }

  @override
  String get statsVolume => 'Played';

  @override
  String get statsHands => 'Hands';

  @override
  String get statsMenuHint => 'Your hands, results and the way you play';

  @override
  String get statsTabOverview => 'Overview';

  @override
  String get statsTabHands => 'Hands';

  @override
  String statsOverHands(String hands, String tables) {
    return 'over $hands hands at $tables tables';
  }

  @override
  String get statsFirstHand => 'First hand';

  @override
  String get statsBest => 'Best';

  @override
  String get statsBiggestPotHint => 'the whole pot, your own chips included';

  @override
  String get statsBestRoundHint => 'what you were up when a table ended';

  @override
  String get statsRate => 'Win rate';

  @override
  String get statsPer100Chips => 'Per 100 hands';

  @override
  String get statsBbHint =>
      'A big blind is the table\'s big forced bet. Counting in big blinds is how tables that play for different amounts compare.';

  @override
  String get statsShowdownGroup => 'Showdowns';

  @override
  String get statsNoHandsYet => 'No hand of yours has reached the end yet.';

  @override
  String get statsTables => 'Tables';

  @override
  String get statsRounds => 'Rounds';

  @override
  String get statsMoney => 'Results';

  @override
  String get statsNet => 'Net';

  @override
  String get statsNetBB => 'In big blinds';

  @override
  String get statsPer100 => 'Per 100 hands in bb';

  @override
  String get statsBiggestPot => 'Biggest pot won';

  @override
  String get statsBiggestWin => 'Biggest hand';

  @override
  String get statsBestRound => 'Best round';

  @override
  String get statsHandsWon => 'Hands won';

  @override
  String get statsRoundsWon => 'Rounds won';

  @override
  String get statsPodiums => 'Top three';

  @override
  String get statsTournaments => 'Tournaments';

  @override
  String get statsStyle => 'Style';

  @override
  String get statsVpip => 'Played the hand';

  @override
  String get statsShowdowns => 'Showdowns won';

  @override
  String get statsNoShowdown => 'Won without showdown';

  @override
  String get statsFolded => 'Folded';

  @override
  String get statsAllIns => 'All-ins';

  @override
  String get statsHandClasses => 'Hands made';

  @override
  String statsShownOf(String shown) {
    return '$shown shown';
  }

  @override
  String get statsTabAwards => 'Awards';

  @override
  String get statsBestHands => 'Best hands';

  @override
  String get statsBiggestPots => 'Biggest pots';

  @override
  String statsHandAt(String table, String number) {
    return '$table · hand $number';
  }

  @override
  String get statsMucked => 'mucked';

  @override
  String get statsShownAtTable => 'shown';

  @override
  String get statsAwardsAhead => 'Still ahead';

  @override
  String statsProgressOf(String progress, String goal) {
    return '$progress of $goal';
  }

  @override
  String get statsNoAwardsYet =>
      'Nothing earned yet — every milestone below is still open.';

  @override
  String get achRoyalFlushTitle => 'Royal flush';

  @override
  String get achRoyalFlushBody => 'Made the best hand in poker.';

  @override
  String get achStraightFlushTitle => 'Straight flush';

  @override
  String get achStraightFlushBody => 'Five in a row, all of one suit.';

  @override
  String get achQuadsTitle => 'Four of a kind';

  @override
  String get achQuadsBody => 'All four cards of a rank.';

  @override
  String get achFullHouseTitle => 'Full house';

  @override
  String get achFullHouseBody => 'Three of a kind and a pair.';

  @override
  String get achBigPotTitle => 'Big pot';

  @override
  String get achBigPotBody => 'Won a pot of 100 big blinds or more.';

  @override
  String get achAllInWinTitle => 'Survived the shove';

  @override
  String get achAllInWinBody =>
      'Won a hand with your whole stack in the middle.';

  @override
  String get achHands100Title => 'Regular';

  @override
  String get achHands100Body => 'Played 100 hands.';

  @override
  String get achHands1000Title => 'Veteran';

  @override
  String get achHands1000Body => 'Played 1,000 hands.';

  @override
  String get achBluffs25Title => 'No cards needed';

  @override
  String get achBluffs25Body => 'Won 25 hands without a showdown.';

  @override
  String get achRoundWinTitle => 'Last one standing';

  @override
  String get achRoundWinBody => 'Won a round.';

  @override
  String get achPodium3Title => 'Podium';

  @override
  String get achPodium3Body => 'Finished in the top three of three rounds.';

  @override
  String get achTournamentWinTitle => 'Tournament winner';

  @override
  String get achTournamentWinBody => 'Won a tournament.';

  @override
  String get visTitle => 'Who can see';

  @override
  String get visBody =>
      'Your friends can see your record. Nothing is public until you make it so, and anything can go back to private.';

  @override
  String get visOpen => 'Who can see';

  @override
  String get visMenuHint => 'What a public profile would show';

  @override
  String get visSignUpBody =>
      'Your profile is made. Decide who sees what — friends only, everyone, or nobody but you.';

  @override
  String get visChangeLater =>
      'You can change any of this later under Who can see.';

  @override
  String get visFinish => 'Start playing';

  @override
  String get visPublic => 'Public';

  @override
  String get visPrivate => 'Private';

  @override
  String get visProfile => 'Profile';

  @override
  String get visProfileHint => 'your name and when you started playing';

  @override
  String get visWinnings => 'Winnings';

  @override
  String get visWinningsHint => 'hands, tables and what you are up';

  @override
  String get visBestHands => 'Best hands';

  @override
  String get visBestHandsHint => 'the hands you made, as the table saw them';

  @override
  String get visAchievements => 'Awards';

  @override
  String get visAchievementsHint => 'the milestones you reached';

  @override
  String get visActivity => 'Activity';

  @override
  String get visActivityHint => 'when you last played';

  @override
  String get visAllPrivate => 'Nothing is public yet.';

  @override
  String get visSaveFailed => 'Could not save that.';

  @override
  String get friendsTitle => 'Friends';

  @override
  String get friendsOpen => 'Friends';

  @override
  String get friendsMenuHint => 'Your friends, requests and invitations';

  @override
  String get friendsTabAll => 'Friends';

  @override
  String get friendsTabRequests => 'Requests';

  @override
  String get friendsTabFind => 'Find';

  @override
  String get friendsTabBlocked => 'Blocked';

  @override
  String get friendsNone => 'No friends yet — find someone by their name.';

  @override
  String get friendsFindPlaceholder => 'Name or handle';

  @override
  String get friendsFindNothing => 'Nobody by that name.';

  @override
  String get friendsAdd => 'Add friend';

  @override
  String get friendsAsked => 'Asked';

  @override
  String get friendsAccept => 'Accept';

  @override
  String get friendsDecline => 'Decline';

  @override
  String get friendsBlock => 'Block';

  @override
  String get friendsUnblock => 'Unblock';

  @override
  String get friendsRemove => 'Remove friend';

  @override
  String friendsRemoveConfirm(String name) {
    return 'Remove $name from your friends? They are not told.';
  }

  @override
  String friendsBlockConfirm(String name) {
    return 'Block $name? They lose your friendship, cannot ask again, and stop seeing what you share with friends.';
  }

  @override
  String get friendsIncoming => 'Wants to be friends';

  @override
  String get friendsOutgoing => 'Waiting for an answer';

  @override
  String get friendsNoRequests => 'Nothing waiting for an answer.';

  @override
  String get friendsBlockedNone => 'Nobody is blocked.';

  @override
  String get friendsBlockedHint =>
      'A blocked player cannot ask you again and sees nothing you share with friends.';

  @override
  String get friendsInvites => 'Invitations';

  @override
  String friendsInviteFrom(String name, String table) {
    return '$name asked you to $table';
  }

  @override
  String get friendsJoin => 'Join';

  @override
  String get friendsDismiss => 'Dismiss';

  @override
  String friendsSince(String date) {
    return 'Friends since $date';
  }

  @override
  String get friendsPlayingTitle => 'Friends playing now';

  @override
  String friendsPlayingSeats(String free, String max) {
    return '$free of $max seats free';
  }

  @override
  String get friendsPlayingFull => 'No free seat';

  @override
  String get friendsPlayingWatch => 'Watch';

  @override
  String get friendsPlayingLocked => 'Needs a password';

  @override
  String get friendsInvite => 'Invite a friend';

  @override
  String get friendsInviteHint =>
      'Your friends get a notification with a way in.';

  @override
  String friendsInviteSent(String name) {
    return 'Invitation sent to $name.';
  }

  @override
  String get friendsInviteNone => 'No friends to invite yet.';

  @override
  String get friendsInviteHere => 'Already here';

  @override
  String notifFriendRequest(String name) {
    return '$name wants to be friends';
  }

  @override
  String notifFriendAccepted(String name) {
    return '$name is now your friend';
  }

  @override
  String notifInvite(String name, String table) {
    return '$name invites you to $table';
  }

  @override
  String get notifOk => 'Got it';

  @override
  String get playerIsFriend => 'One of your friends';

  @override
  String get playerFriendRecord => 'Statistics and awards';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePrivate => 'This profile is private.';

  @override
  String profileSince(String date) {
    return 'Playing since $date';
  }

  @override
  String get profileNotShared => 'Not shared';

  @override
  String profileNotSharedHint(String name) {
    return 'Kept private — only $name sees this.';
  }

  @override
  String profileOverHands(String hands) {
    return 'over $hands hands';
  }

  @override
  String get profileWinnings => 'Winnings';

  @override
  String get profileBestHands => 'Best hands';

  @override
  String get profileAwards => 'Awards';

  @override
  String get profileActivity => 'Activity';

  @override
  String get profileLastHand => 'Last hand';

  @override
  String get profilePlayingNow => 'At a table right now';

  @override
  String get profileOpen => 'View profile';

  @override
  String get visFriendsOnly => 'Friends';

  @override
  String get handRoyalFlush => 'Royal flush';

  @override
  String get handStraightFlush => 'Straight flush';

  @override
  String get handFourOfAKind => 'Four of a kind';

  @override
  String get handFullHouse => 'Full house';

  @override
  String get handFlush => 'Flush';

  @override
  String get handStraight => 'Straight';

  @override
  String get handThreeOfAKind => 'Three of a kind';

  @override
  String get handTwoPair => 'Two pair';

  @override
  String get handPair => 'Pair';

  @override
  String get handHighCard => 'High card';

  @override
  String accountSignedInAs(String handle) {
    return 'Signed in as $handle';
  }

  @override
  String get accountGuestHint => 'Playing as a guest';

  @override
  String get accountPlayAsGuest => 'Play as guest';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get fold => 'Fold';

  @override
  String get check => 'Check';

  @override
  String call(String amount) {
    return 'Call $amount';
  }

  @override
  String get bet => 'Bet';

  @override
  String get raise => 'Raise';

  @override
  String get allIn => 'All-in';

  @override
  String allInAmount(String amount) {
    return 'All-in $amount';
  }

  @override
  String get raiseToLabel => 'Raise to';

  @override
  String raiseTo(String amount) {
    return 'Raise to $amount';
  }

  @override
  String betAmount(String amount) {
    return 'Bet $amount';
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
    return 'Between $min and $max';
  }

  @override
  String amountClamped(String amount) {
    return 'Amount adjusted to $amount';
  }

  @override
  String rebuy(String amount) {
    return 'Rebuy $amount';
  }

  @override
  String get sitOut => 'Sit out';

  @override
  String get sitIn => 'I\'m back';

  @override
  String get showCards => 'Show cards';

  @override
  String get waitingForPlayers => 'Waiting for players...';

  @override
  String get tablePaused => 'Table paused';

  @override
  String get tableWaiting => 'The table has not started yet';

  @override
  String get yourTurn => 'Your turn';

  @override
  String get badgeDealer => 'D';

  @override
  String get badgeSmallBlind => 'SB';

  @override
  String get badgeBigBlind => 'BB';

  @override
  String get badgeSittingOut => 'Sitting out';

  @override
  String get badgeDisconnected => 'Offline';

  @override
  String get badgeAllIn => 'All-in';

  @override
  String get badgeBusted => 'Busted';

  @override
  String get badgeWaiting => 'Next hand';

  @override
  String get badgeNoAudio => 'No audio';

  @override
  String get networkCheckTitle => 'Network';

  @override
  String get networkCheckAgain => 'Check';

  @override
  String get networkChecking => 'checking';

  @override
  String get networkStatusOk => 'direct connections possible';

  @override
  String get networkStatusRelay => 'relay server working';

  @override
  String get networkStatusNoStun => 'no STUN server';

  @override
  String get networkStatusStunBlocked => 'STUN blocked';

  @override
  String get networkStatusSymmetric => 'symmetric NAT';

  @override
  String get networkStatusRelayFailed => 'relay server not answering';

  @override
  String get networkStatusUnknown => 'could not check';

  @override
  String get networkNoStun =>
      'No STUN server is configured: voice and video only work between devices in the same network. A STUN server (free public ones exist) lets browsers find their public address, which is enough as long as one of two players has a normal home router; a relay server (TURN) additionally carries the audio and video for players on mobile data or in strict networks. Ask the host.';

  @override
  String get networkStunBlocked =>
      'Your network blocks the address lookup (STUN), probably a firewall. From here voice and video only work with players in the same network; everyone else needs a relay server (TURN). Ask the host for one or use another network.';

  @override
  String get networkSymmetric =>
      'Your network uses a symmetric NAT. You can reach players in the same network and players whose network is not symmetric (a normal home router); players on mobile data or behind another symmetric NAT cannot be reached without a relay server (TURN). Ask the host for one or use another network, for example Wi-Fi instead of mobile data.';

  @override
  String get networkRelayFailed =>
      'The relay server (TURN) does not answer or rejects the credentials. Players in other networks will not be able to connect.';

  @override
  String get networkHostHintStun =>
      'As the host: set WEBRTC_STUN_URLS on the server, for example stun:stun.l.google.com:19302 (free, no account), and for players on mobile data or in strict networks also WEBRTC_TURN_URLS with WEBRTC_TURN_USERNAME and WEBRTC_TURN_CREDENTIAL (your own coturn or a hosted TURN service). Restart the server afterwards.';

  @override
  String get networkHostHintTurn =>
      'As the host: set WEBRTC_TURN_URLS with WEBRTC_TURN_USERNAME and WEBRTC_TURN_CREDENTIAL on the server (your own coturn or a hosted TURN service; it relays the audio and video for players whose networks cannot connect directly) and restart it.';

  @override
  String get networkHostHintRelay =>
      'As the host: check the TURN server, its credentials and the firewall (UDP and TCP 3478, the relay port range, external-ip when the server sits behind NAT).';

  @override
  String get networkPeerNoRoute =>
      'Your networks cannot reach each other directly; a relay server (TURN) would fix this.';

  @override
  String voicePeerFailed(String name) {
    return 'No audio connection to $name.';
  }

  @override
  String get mainPot => 'Main pot';

  @override
  String sidePot(int n) {
    return 'Side pot $n';
  }

  @override
  String potTotal(String amount) {
    return 'Pot $amount';
  }

  @override
  String get tabChat => 'Chat';

  @override
  String get tabLog => 'Log';

  @override
  String get tabLeaderboard => 'Leaderboard';

  @override
  String get panelToggle => 'Menu: chat, log, leaderboard, settings';

  @override
  String get panelMenu => 'Menu';

  @override
  String get chatPlaceholder => 'Message...';

  @override
  String get chatDisabled => 'Chat is disabled';

  @override
  String get chatMuted => 'You are muted';

  @override
  String get chatSpectatorsOff => 'Spectator chat is off';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAdmin => 'Admin';

  @override
  String get logCopy => 'Copy log';

  @override
  String get logCopied => 'Log copied';

  @override
  String get logEmpty => 'No events yet';

  @override
  String get chatEmpty => 'No messages yet. Say hi!';

  @override
  String get lbName => 'Name';

  @override
  String get lbStack => 'Stack';

  @override
  String get lbNet => 'Net';

  @override
  String get lbHandsWon => 'Won';

  @override
  String get lbBiggestPot => 'Biggest pot';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsHint =>
      'Shortcuts are inactive while typing. Esc leaves the text field.';

  @override
  String get scFold => 'Fold';

  @override
  String get scCheckCall => 'Check / Call';

  @override
  String get scOpenRaise => 'Open the raise control';

  @override
  String get scAllIn => 'Select all-in (Enter confirms)';

  @override
  String get scShowFirst => 'Show the first card';

  @override
  String get scShowSecond => 'Show the second card';

  @override
  String get scShowBoth => 'Show both cards';

  @override
  String get scRabbitHunt => 'See the rest of the board';

  @override
  String get scPreCheckFold => 'Arm check / fold (hold)';

  @override
  String get scPreCallAny => 'Arm call any (hold)';

  @override
  String get scSitOut => 'Sit out, or come back (hold)';

  @override
  String get scRebuy => 'Buy back in (hold)';

  @override
  String get scHoldHint => 'Held keys fill up while you press them.';

  @override
  String get scPresets =>
      'Presets Min / 1/2 Pot / 3/4 Pot / Pot (controller: up to all-in)';

  @override
  String get scAmount => '+/- one big blind (Shift: +/- five)';

  @override
  String get scConfirm => 'Confirm bet / raise';

  @override
  String get scCancel => 'Cancel raise / close overlay / leave text field';

  @override
  String get scChat => 'Focus chat';

  @override
  String get scLog => 'Toggle log';

  @override
  String get scLeaderboard => 'Toggle leaderboard';

  @override
  String get scSound => 'Toggle sound';

  @override
  String get scHelp => 'This overlay';

  @override
  String get scSettingsPanel =>
      'Jump into the side panel and back out (opens it)';

  @override
  String get scSections => 'Jump between action bar, table and side panel';

  @override
  String get scPanelTabs =>
      'Chat, log, leaderboard, settings: the side panel\'s tabs, from anywhere';

  @override
  String get shortcutsPadHint =>
      'Controller: the D-pad or left stick moves between controls (and on into the next area), A activates, B goes back or closes. LT / RT open the side panel\'s tabs from anywhere; LB / RB jump between the action bar, the table and the side panel; Back opens the side panel and jumps into it. The strip under the action bar always shows where you are and what the buttons do there. At the table X folds, Y opens the raise, ↑ ↓ step the amount, ← → cycle the presets, LB / RB step by five, RT selects all-in.';

  @override
  String get padWhereActions => 'Action bar';

  @override
  String get padWhereTable => 'Table';

  @override
  String get padWherePanel => 'Side panel';

  @override
  String get padWhereDialog => 'Dialog';

  @override
  String get padMove => 'move';

  @override
  String get padSelect => 'select';

  @override
  String get padOpen => 'open';

  @override
  String get padBack => 'back';

  @override
  String get padClose => 'close';

  @override
  String get padTab => 'panel tab';

  @override
  String get padSection => 'section';

  @override
  String get padPanel => 'side panel';

  @override
  String get padAmount => 'amount';

  @override
  String get padPreset => 'preset';

  @override
  String get padFive => '±5 blinds';

  @override
  String get padConfirm => 'confirm';

  @override
  String get padCancel => 'cancel';

  @override
  String get padHelp => 'help';

  @override
  String padConnected(String id) {
    return 'Controller connected ($id): X folds, A checks or calls, Y opens the raise, LT / RT open the side panel, Start shows all buttons. On-screen hints: Preferences.';
  }

  @override
  String get padHints =>
      'Show controller hints on screen (legend and button caps)';

  @override
  String padDetected(String id, String mapping, String button) {
    return 'Detected: $id, $mapping layout, last button $button';
  }

  @override
  String get padMappingStandard => 'standard';

  @override
  String get padMappingOther => 'non-standard, remapped';

  @override
  String get soundOn => 'Sound on';

  @override
  String get soundOff => 'Sound off';

  @override
  String spectatorsCount(int count) {
    return '$count watching';
  }

  @override
  String get roleSpectator => 'Spectating';

  @override
  String get roleAdmin => 'Admin view';

  @override
  String get yourTurnTitle => '▶ Your turn — Showdown';

  @override
  String seatLabel(int seat) {
    return 'Seat $seat';
  }

  @override
  String get emptySeat => 'Empty';

  @override
  String get you => 'You';

  @override
  String logHandStarted(int number, String name) {
    return 'Hand #$number starts. Dealer: $name';
  }

  @override
  String logAnte(String name, String amount) {
    return '$name posts ante $amount';
  }

  @override
  String logSmallBlind(String name, String amount) {
    return '$name posts small blind $amount';
  }

  @override
  String logBigBlind(String name, String amount) {
    return '$name posts big blind $amount';
  }

  @override
  String logDealt(String cards) {
    return 'You are dealt $cards';
  }

  @override
  String logFold(String name) {
    return '$name folds';
  }

  @override
  String logCheck(String name) {
    return '$name checks';
  }

  @override
  String logCall(String name, String amount) {
    return '$name calls $amount';
  }

  @override
  String logBet(String name, String amount) {
    return '$name bets $amount';
  }

  @override
  String logRaise(String name, String amount) {
    return '$name raises to $amount';
  }

  @override
  String get logAllInSuffix => ' (all-in)';

  @override
  String logTimeoutCheck(String name) {
    return '$name times out and checks';
  }

  @override
  String logTimeoutFold(String name) {
    return '$name times out and folds';
  }

  @override
  String logUncalled(String amount, String name) {
    return 'Uncalled bet of $amount returned to $name';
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
    return '$name shows $cards - $description';
  }

  @override
  String logRevealNoDesc(String name, String cards) {
    return '$name shows $cards';
  }

  @override
  String logWin(String name, String amount, String pot, String description) {
    return '$name wins $amount ($pot) with $description';
  }

  @override
  String logWinUncontested(String name, String amount, String pot) {
    return '$name wins $amount ($pot)';
  }

  @override
  String logVoided(String reason) {
    return 'Hand voided ($reason)';
  }

  @override
  String logJoined(String name, int seat) {
    return '$name joined (seat $seat)';
  }

  @override
  String logLeft(String name) {
    return '$name left';
  }

  @override
  String logKicked(String name) {
    return '$name was removed';
  }

  @override
  String logSatOut(String name) {
    return '$name sits out';
  }

  @override
  String logSatIn(String name) {
    return '$name is back';
  }

  @override
  String logBusted(String name) {
    return '$name is out of chips';
  }

  @override
  String logRebought(String name, String amount) {
    return '$name rebought $amount';
  }

  @override
  String logChips(String name, String delta) {
    return 'Admin adjusted chips of $name by $delta';
  }

  @override
  String logSettings(String fields) {
    return 'Settings changed: $fields';
  }

  @override
  String get logStarted => 'Table started';

  @override
  String get logPaused => 'Table paused';

  @override
  String get logResumed => 'Table resumed';

  @override
  String get logEnded => 'Table ended';

  @override
  String get logRestarted => 'Server restarted';

  @override
  String get logNewRound => 'New round started';

  @override
  String get adminTitle => 'Admin';

  @override
  String get adminNewTable => 'New table';

  @override
  String get adminCreate => 'Create';

  @override
  String get adminSave => 'Save';

  @override
  String get adminSaved => 'Settings saved';

  @override
  String adminSavedNextHand(String fields) {
    return 'Saved. Applies from the next hand: $fields';
  }

  @override
  String get adminNoChanges => 'No changes';

  @override
  String get adminTableName => 'Table name';

  @override
  String get adminTableNameInvalid => '1-40 characters';

  @override
  String adminPlayersCount(int seated, int max) {
    return '$seated/$max players';
  }

  @override
  String get adminCopyLink => 'Copy link';

  @override
  String get adminLinkCopied => 'Link copied';

  @override
  String get adminQrCode => 'QR code';

  @override
  String get adminSettings => 'Settings';

  @override
  String get adminPlayers => 'Players';

  @override
  String get adminChat => 'Chat moderation';

  @override
  String get adminHands => 'Recent hands';

  @override
  String get adminNoHands => 'No hands yet';

  @override
  String adminHandRow(int number, String time) {
    return 'Hand #$number · $time';
  }

  @override
  String get adminHandVoided => 'voided';

  @override
  String get adminStart => 'Start';

  @override
  String get adminPause => 'Pause';

  @override
  String get adminResume => 'Resume';

  @override
  String get adminEnd => 'End';

  @override
  String get adminDelete => 'Delete table';

  @override
  String get adminEndTitle => 'End the table?';

  @override
  String get adminEndBody =>
      'Choose whether the running hand should finish first.';

  @override
  String get adminEndAfterHand => 'After this hand';

  @override
  String get adminEndNow => 'Now, void the hand';

  @override
  String get adminNewRound => 'New round';

  @override
  String get adminNewRoundTitle => 'Start a new round?';

  @override
  String get adminNewRoundBody =>
      'Everyone keeps their seat and the table keeps its link. Stacks go back to the start money, the statistics start over and the blinds return to the level you set. The standings of this round stay readable.';

  @override
  String get adminNewRoundStart => 'Start a new round';

  @override
  String get adminNewRoundDone => 'New round opened';

  @override
  String get adminDeleteTitle => 'Delete this table?';

  @override
  String get adminDeleteBody =>
      'All hands, chat and standings of this table are removed.';

  @override
  String get adminDeleteRunning =>
      'A running table cannot be deleted. Pause or end it first.';

  @override
  String get adminKick => 'Kick';

  @override
  String adminKickTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get adminKickBody =>
      'The player folds now and the seat is freed after the hand.';

  @override
  String get adminChips => 'Chips';

  @override
  String adminChipsTitle(String name) {
    return 'Adjust chips of $name';
  }

  @override
  String get adminChipsAmount => 'Amount (negative to remove)';

  @override
  String get adminChipsNote => 'Note';

  @override
  String get adminChipsInvalid => 'Enter a non-zero whole number';

  @override
  String get adminChipsApplied => 'Chips adjusted';

  @override
  String get adminChipsQueued => 'Queued until the hand ends';

  @override
  String get adminMute => 'Mute';

  @override
  String get adminUnmute => 'Unmute';

  @override
  String get adminRemoveMessage => 'Remove message';

  @override
  String get adminNoChat => 'No chat messages';

  @override
  String adminStateChanged(String state) {
    return 'Table is now $state';
  }

  @override
  String get adminAppliesNextHand => 'applies from the next hand';

  @override
  String get adminAppliesImmediately => 'applies immediately';

  @override
  String get adminAppliesNextJoin => 'applies to the next join';

  @override
  String get adminAppliesFuture => 'applies to future joins and rebuys';

  @override
  String adminSpectatorsWatching(int count, int connections) {
    return '$count watching · $connections connections';
  }

  @override
  String get setPassword => 'Table password (empty = none)';

  @override
  String get setPasswordKeep => 'Leave empty to keep the current password';

  @override
  String get setPasswordClear => 'Remove password';

  @override
  String get setMaxPlayers => 'Max players';

  @override
  String get setStartMoney => 'Start money';

  @override
  String get setSmallBlind => 'Small blind';

  @override
  String get setBigBlind => 'Big blind';

  @override
  String get setAnte => 'Ante';

  @override
  String get setTurnTime => 'Turn time (s)';

  @override
  String get setDisconnectedTurnTime => 'Turn time when disconnected (s)';

  @override
  String get setSitOutAfter => 'Sit out after missed turns';

  @override
  String get setJoinPolicy => 'Join policy';

  @override
  String get joinPolicyAlways => 'Always';

  @override
  String get joinPolicyBeforeStart => 'Only before the start';

  @override
  String get joinPolicyClosed => 'Closed';

  @override
  String get setAllowSpectators => 'Allow spectators';

  @override
  String get setSpectatorChat => 'Spectators may chat';

  @override
  String get setChatEnabled => 'Chat enabled';

  @override
  String get setAllowRebuy => 'Allow rebuys';

  @override
  String get setShowdownReveal => 'Showdown reveal';

  @override
  String get setVariant => 'Game';

  @override
  String get variantHoldem => 'Texas Hold\'em';

  @override
  String get variantRoyal => 'Royal Hold\'em (10 to Ace)';

  @override
  String get valRoyalMaxPlayers => 'Royal Hold\'em seats at most 6 players';

  @override
  String get revealAll => 'All hands';

  @override
  String get revealWinnersOnly => 'Winners only';

  @override
  String get setAutoStart => 'Start automatically';

  @override
  String get setHandDelay => 'Pause between hands (ms)';

  @override
  String valRange(String min, String max) {
    return 'Must be between $min and $max';
  }

  @override
  String valMin(String min) {
    return 'Must be at least $min';
  }

  @override
  String get valInteger => 'Must be a whole number';

  @override
  String get valBigBlind => 'Must be at least the small blind';

  @override
  String get valDisconnected => 'Must be between 3 and the turn time';

  @override
  String get valPassword => 'Must be empty or 4-64 characters';

  @override
  String get prefsTableSection => 'How the table looks';

  @override
  String get prefsMoreSection => 'Everything else';

  @override
  String get fourColorDeckAbout =>
      'A colour per suit — spades black, hearts red, diamonds blue, clubs green — so a flush is easier to spot at a glance.';

  @override
  String get handLineAbout =>
      'Names what you are holding — pair of tens, flush draw — on the felt, under the table, or nowhere at all.';

  @override
  String get fourColorDeck => 'Four-color deck';

  @override
  String get chipStacks => 'Chip stacks on the table';

  @override
  String get chipStacksAbout =>
      'Draws every bet and every stack as real chips on the felt instead of a number.';

  @override
  String get fixedSeatsAbout =>
      'Everyone sees the table the same way round, with your own seat wherever you sat down. Off, the table turns so that you are always at the bottom.';

  @override
  String get handHighlight => 'Highlight your hand';

  @override
  String get handHighlightAbout =>
      'Rings the cards that make your hand, yours and the board\'s, while you play it — so you can see at once which of your cards contributes nothing.';

  @override
  String get potOdds => 'Pot odds';

  @override
  String get potOddsAbout =>
      'Over the buttons when there is a bet to you: what the call costs, what it would win, and how often it has to be good to be worth paying.';

  @override
  String get showdownSpotlightAbout =>
      'At the showdown the winning hand stays lit while the rest of the table dims, so you can see what won.';

  @override
  String get fixedSeats => 'Fixed seats';

  @override
  String get landingCreateTitle => 'Host a game';

  @override
  String get landingCreateHint =>
      'Whoever creates a table hosts it: an Admin tab at the table lets you change settings, manage players and end the game. No account needed.';

  @override
  String get landingCreate => 'Create a table';

  @override
  String get tabAdmin => 'Host';

  @override
  String get adminKey => 'Admin key';

  @override
  String get adminKeyHint =>
      'Keep this key. It lets you manage the table from another device or browser; anyone who has it can do the same.';

  @override
  String get adminKeyCopy => 'Copy key';

  @override
  String get adminKeyCopied => 'Key copied';

  @override
  String get adminKeyRejected => 'This admin key is not valid for this table.';

  @override
  String get adminDeleted => 'Table deleted';

  @override
  String get joinHostBadge => 'You host this table';

  @override
  String get joinHostEnter => 'I host this table: enter the admin key';

  @override
  String get joinHostUse => 'Use key';

  @override
  String get adminTabHands => 'Hands';

  @override
  String get setBlindsUpMinutes => 'Blinds up every (minutes, 0 = off)';

  @override
  String get setBlindsUpPercent => 'Blinds up by (%)';

  @override
  String get setAllowDrawing => 'Allow drawing on the table';

  @override
  String get setTableType => 'Table type';

  @override
  String get tableTypeTournamentTitle => 'Make this a tournament?';

  @override
  String get tableTypeTournamentConfirm =>
      'Cash game settings — blinds, start money, rebuys, seat changes — are locked for everyone, you included, from the moment the first hand is dealt. Until then you can switch back.';

  @override
  String get tableTypeLocked =>
      'A hand has been dealt: the table type is fixed for this round.';

  @override
  String get tableTypeCash => 'Cash game';

  @override
  String get tableTypeTournament => 'Tournament';

  @override
  String get setTournament =>
      'Tournament mode: no chip adjustments at all, and once a hand is dealt money and information settings and seat changes are locked, for the host too';

  @override
  String get tournamentBadge => 'Tournament';

  @override
  String get tournamentLockedNote =>
      'Tournament running: the settings that could move chips or change what players know are locked.';

  @override
  String get rulesTitle => 'Rules at this table';

  @override
  String get rulesShow => 'Show';

  @override
  String rulesIntro(String table) {
    return 'How $table is set up. You can open this again under Settings.';
  }

  @override
  String get rulesGame => 'Game';

  @override
  String get rulesBlinds => 'Blinds';

  @override
  String get rulesBlindSchedule => 'Blind schedule';

  @override
  String rulesBlindsUp(int minutes, int percent) {
    return 'Up every $minutes min by $percent %';
  }

  @override
  String get rulesBlindsUpOff => 'Fixed';

  @override
  String get rulesTiming => 'Time';

  @override
  String rulesTurnTime(int seconds) {
    return '$seconds s per turn';
  }

  @override
  String rulesTimeBank(int seconds, int refill) {
    return '$seconds s time bank, +$refill s per hand';
  }

  @override
  String get rulesSeatChange => 'Seat changes';

  @override
  String get rulesSeatChangeFree => 'Between hands, cost a dead big blind';

  @override
  String get rulesSeatChangeUntilDeal => 'Only until the first hand is dealt';

  @override
  String get rulesSeatChangeLocked => 'Locked, a hand has been dealt';

  @override
  String get rulesOptions => 'Options';

  @override
  String get rulesPassword => 'Password protected';

  @override
  String get rulesTournament => 'Tournament mode';

  @override
  String get rulesLockedNow => 'locked';

  @override
  String get rulesTournamentBody =>
      'Everyone plays the start money: the host can never give or take chips. Once a hand is dealt, blinds, ante, start money, rebuys, the game, the showdown reveal, the blind schedule and the seats are locked, for the host too.';

  @override
  String get rulesCashGame => 'Cash game';

  @override
  String get rulesCashGameBody =>
      'The host may give or take chips and change blinds and other settings at any time; money changes apply from the next hand.';

  @override
  String get rulesHost => 'Host';

  @override
  String get rulesHostLifecycle =>
      'Start, pause and end the table, kick players';

  @override
  String get rulesHostModeration =>
      'Mute the chat, switch off a player\'s microphone or camera (never on)';

  @override
  String get rulesHostTiming =>
      'Change turn time, time bank and the pause between hands';

  @override
  String get rulesHostBlindsUp =>
      'Raise the blinds by hand, for everyone and logged';

  @override
  String get rulesHostChips => 'Give or take chips';

  @override
  String get rulesHostMoney =>
      'Change blinds, start money, rebuys, game and showdown reveal at any time';

  @override
  String get rulesHostMoneyBeforeDeal =>
      'Change blinds, start money, rebuys, game and showdown reveal, but only until the first deal';

  @override
  String get rulesHostMoneyLocked =>
      'Change blinds, start money, rebuys, game or showdown reveal (locked since the first deal)';

  @override
  String get showDrawings => 'Show drawings';

  @override
  String get peerHideDrawings => 'Hide drawings';

  @override
  String get drawPencil => 'Draw on the table';

  @override
  String get drawEraser => 'Eraser';

  @override
  String get drawClearMine => 'Clear my drawings';

  @override
  String get drawClearAll => 'Clear all drawings';

  @override
  String get setAllowRabbitHunt => 'Allow rabbit hunting';

  @override
  String logRabbitHunt(String name, String cards) {
    return '$name rabbit hunts: $cards';
  }

  @override
  String logBlindsChanged(String small, String big) {
    return 'Blinds are now $small/$big';
  }

  @override
  String get foldCheckTitle => 'Check for free?';

  @override
  String get foldCheckBody =>
      'Nobody has bet. You can check and see the next card without paying anything.';

  @override
  String get foldCheckInstead => 'Check instead';

  @override
  String get foldAnyway => 'Fold anyway';

  @override
  String get showFirstCard => 'Show 1st';

  @override
  String get showSecondCard => 'Show 2nd';

  @override
  String get rabbitHunt => 'Rabbit hunt';

  @override
  String get preCheckFold => 'Check / Fold';

  @override
  String get preCallAny => 'Call any';

  @override
  String yourHand(String description) {
    return 'Your hand: $description';
  }

  @override
  String get handRankingsTitle => 'Hand rankings';

  @override
  String get handRankingsIntro =>
      'Best to worst. Five cards make a hand — yours plus the board.';

  @override
  String get handRankingsYours => 'What you have';

  @override
  String handRankingsYoursNamed(String description) {
    return 'You have $description';
  }

  @override
  String get handRankingsOpen => 'Hand rankings';

  @override
  String get helpTitle => 'Help while you play';

  @override
  String get helpQuestion => 'How much help do you want?';

  @override
  String get helpChangeLater => 'You can change this any time under Settings.';

  @override
  String get helpLevelNone => 'No help';

  @override
  String get helpLevelHand => 'I play regularly';

  @override
  String get helpLevelCards => 'I know the basics';

  @override
  String get helpLevelFull => 'New to poker';

  @override
  String get helpLevelCustom => 'Your own mix';

  @override
  String get helpNoneAbout =>
      'The table tells you nothing you could not read yourself.';

  @override
  String get helpHandAbout =>
      'Names the hand you are holding, with the hand rankings one tap away.';

  @override
  String get helpCardsAbout =>
      'Also rings the cards that make your hand, and says what the board makes possible.';

  @override
  String get helpFullAbout =>
      'Also tells you what the house strategy would do in your seat — and why.';

  @override
  String get helpCustomAbout => 'Your own mix of the three switches below.';

  @override
  String get helpOffByServer =>
      'This server is set up without the help for beginners.';

  @override
  String get setAllowAdvice => 'Advice on your turn';

  @override
  String get adviceWorthCall => 'Worth a call';

  @override
  String get adviceWorthAllIn => 'Worth going all in';

  @override
  String get adviceCheck => 'Checking costs nothing here';

  @override
  String get adviceFold => 'Better to fold this one';

  @override
  String adviceChanceAndPrice(String equity, String need) {
    return 'You win about $equity% of the time; the call asks for $need%.';
  }

  @override
  String adviceChance(String equity) {
    return 'You win about $equity% of the time.';
  }

  @override
  String get adviceAbout =>
      'A suggestion, not a truth: guessed from your cards against random hands. It cannot see how the others are really playing — and it will never bluff for you.';

  @override
  String get adviceTitle => 'Advice on your turn';

  @override
  String get adviceSettingAbout =>
      'On your turn: what you are holding, what the board says about it, and how the house strategy would play your seat. The host allows it for their table.';

  @override
  String get adviceOffByHost =>
      'The host has switched the advice off at this table.';

  @override
  String get suitSpades => 'spades';

  @override
  String get suitHearts => 'hearts';

  @override
  String get suitDiamonds => 'diamonds';

  @override
  String get suitClubs => 'clubs';

  @override
  String get noteNuts => 'Nothing can beat this hand right now.';

  @override
  String noteFlushDraw(String suit) {
    return 'Four $suit — one more makes a flush.';
  }

  @override
  String get noteOpenEnded =>
      'Four in a row — a card at either end makes a straight.';

  @override
  String get noteGutshot => 'One card in the middle would fill a straight.';

  @override
  String noteFlushPossible(String suit) {
    return 'Three $suit out there: anyone holding two more has a flush.';
  }

  @override
  String noteFlushLanded(String suit) {
    return 'Five $suit on the board — everyone has a flush, and the highest card takes it.';
  }

  @override
  String get noteStraightPossible =>
      'The board sits close enough together for a straight.';

  @override
  String noteBoardPaired(String rank) {
    return 'A pair of $rank on the board — a full house is in reach.';
  }

  @override
  String noteOvercard(String rank) {
    return '$rank on the board: anyone holding one beats your pair.';
  }

  @override
  String get noteScaryForEveryone =>
      'A board like this is hard to call on — for them as much as for you.';

  @override
  String get rankTwos => 'Twos';

  @override
  String get rankThrees => 'Threes';

  @override
  String get rankFours => 'Fours';

  @override
  String get rankFives => 'Fives';

  @override
  String get rankSixes => 'Sixes';

  @override
  String get rankSevens => 'Sevens';

  @override
  String get rankEights => 'Eights';

  @override
  String get rankNines => 'Nines';

  @override
  String get rankTens => 'Tens';

  @override
  String get rankJacks => 'Jacks';

  @override
  String get rankQueens => 'Queens';

  @override
  String get rankKings => 'Kings';

  @override
  String get rankAces => 'Aces';

  @override
  String get boardNotes => 'Read the board';

  @override
  String get boardNotesAbout =>
      'Under your hand: what the board makes possible — a flush, a straight, a full house — and what you are still missing. The danger is theirs too: a board nobody likes calling on is one worth betting into.';

  @override
  String get adviceCloseButRandom =>
      'Close — but the sum assumes the others hold random cards, and someone who raises usually holds better.';

  @override
  String get rankOneTwo => 'Two';

  @override
  String get rankOneThree => 'Three';

  @override
  String get rankOneFour => 'Four';

  @override
  String get rankOneFive => 'Five';

  @override
  String get rankOneSix => 'Six';

  @override
  String get rankOneSeven => 'Seven';

  @override
  String get rankOneEight => 'Eight';

  @override
  String get rankOneNine => 'Nine';

  @override
  String get rankOneTen => 'Ten';

  @override
  String get rankOneJack => 'Jack';

  @override
  String get rankOneQueen => 'Queen';

  @override
  String get rankOneKing => 'King';

  @override
  String get rankOneAce => 'Ace';

  @override
  String adviceRaiseLittle(String amount) {
    return 'Raise a little, to $amount';
  }

  @override
  String adviceRaiseLot(String amount) {
    return 'Raise a lot, to $amount';
  }

  @override
  String get showOdds => 'Show the percentages';

  @override
  String get showOddsAbout =>
      'For anyone who wants the arithmetic behind the advice: how often your hand wins, and how often it has to. Off unless you ask — the advice says it in words.';

  @override
  String get whyStrongStart => 'these two cards are worth playing for a raise';

  @override
  String get whyWeakStart => 'these two are not worth paying to see a flop';

  @override
  String get whyCheapLook => 'it costs little to see what comes next';

  @override
  String get whyFreeLook => 'nothing to pay, so there is no reason not to look';

  @override
  String get whyWorthPrice => 'what you hold is worth what they are asking';

  @override
  String get whyTooExpensive => 'too expensive for what you are holding';

  @override
  String get whyNothingThere => 'there is nothing here and nothing coming';

  @override
  String get whyAhead => 'you are likely ahead of them right now';

  @override
  String get whyNothingToBet => 'nothing worth putting money in yet';

  @override
  String get haveRoyalFlush => 'You have a royal flush.';

  @override
  String get adviceHint => 'Suggestion';

  @override
  String get adviceWhatIsThis => 'What is this?';

  @override
  String get adviceExplainTitle => 'A suggestion, not a rule';

  @override
  String get adviceExplainBody =>
      'This is the line the table\'s own bot would take in your seat — the same one you can sit down at the table. It guesses from your cards against random hands, so it runs a little optimistic, and it cannot see how the players around you are actually playing.\n\nIt will never tell you to bluff, which is half of poker. Take it as a second opinion while you learn the shapes, and start overruling it as soon as you have a reason to.';

  @override
  String handHighCardOf(String rank) {
    return '$rank high';
  }

  @override
  String handPairOf(String rank) {
    return 'Pair of $rank';
  }

  @override
  String handTwoPairOf(String high, String low) {
    return 'Two pair, $high and $low';
  }

  @override
  String handTripsOf(String rank) {
    return 'Three of a kind, $rank';
  }

  @override
  String handStraightTo(String rank) {
    return 'Straight, $rank high';
  }

  @override
  String handFlushTo(String rank) {
    return 'Flush, $rank high';
  }

  @override
  String handFullHouseOf(String high, String low) {
    return 'Full house, $high over $low';
  }

  @override
  String handQuadsOf(String rank) {
    return 'Four of a kind, $rank';
  }

  @override
  String handStraightFlushTo(String rank) {
    return 'Straight flush, $rank high';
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
  String get sittingOutNotice => 'You are away and are not dealt in.';

  @override
  String get youFolded => 'You folded';

  @override
  String get showCoins => 'Show amounts in chips';

  @override
  String get showBigBlinds => 'Show amounts in big blinds';

  @override
  String get yourTurnBanner => 'Your turn';

  @override
  String yourTurnBannerTime(int seconds) {
    return 'Your turn · $seconds s';
  }

  @override
  String blindsUpIn(String time) {
    return 'blinds up in $time';
  }

  @override
  String get adminBlindsUp => 'Blinds up now';

  @override
  String adminBlindsRaised(String blinds) {
    return 'Blinds raised to $blinds';
  }

  @override
  String get joinSeatLabel => 'Seat';

  @override
  String get joinSeatAny => 'Any free seat';

  @override
  String get joinAvatarLabel => 'Avatar';

  @override
  String get errSeatTaken => 'That seat was just taken. Pick another one.';

  @override
  String get replayTitle => 'Replay a hand';

  @override
  String get replayOpen => 'Replay';

  @override
  String get replayNoHands => 'No hands played yet';

  @override
  String replayLoadFailed(String message) {
    return 'Could not load the hands: $message';
  }

  @override
  String get replayStart => 'Before the deal';

  @override
  String get replayPlay => 'Play';

  @override
  String get replayPause => 'Pause';

  @override
  String get replayPrev => 'Back';

  @override
  String get replayNext => 'Next';

  @override
  String replayStep(int step, int total) {
    return '$step / $total';
  }

  @override
  String get replayBackToList => 'All hands';

  @override
  String replayReveals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players show their cards',
      one: 'One player shows their cards',
    );
    return '$_temp0';
  }

  @override
  String get replayPrevHand => 'Previous hand';

  @override
  String get replayNextHand => 'Next hand';

  @override
  String logDeadBlind(String name, String amount) {
    return '$name posts a dead big blind $amount (seat change)';
  }

  @override
  String logPlayerMoved(String name, int seat) {
    return '$name moves to seat $seat';
  }

  @override
  String get takeSeatHint => 'Move here at the next deal';

  @override
  String get seatPendingYou => 'You, next hand';

  @override
  String changeSeatTitle(int seat) {
    return 'Move to seat $seat?';
  }

  @override
  String changeSeatBody(String amount) {
    return 'You move at the next deal. Changing seats costs a dead big blind of $amount in your next hand (this keeps seat changes from dodging the blinds), and you can move again after three hands.';
  }

  @override
  String get changeSeatConfirm => 'Move';

  @override
  String get menuMore => 'Menu';

  @override
  String get takeSeat => 'Take a seat';

  @override
  String get panelClose => 'Close panel';

  @override
  String get otherTable => 'Other table';

  @override
  String get voiceJoin => 'Join the voice chat';

  @override
  String get voiceJoinHint =>
      'Browser-to-browser audio; the server never hears it. Needs a microphone and HTTPS (or localhost).';

  @override
  String get voiceTitle => 'Voice chat';

  @override
  String get voiceOn => 'Voice chat on';

  @override
  String get voiceOff => 'Voice chat off';

  @override
  String get voiceMute => 'Mute microphone';

  @override
  String get voiceUnmute => 'Unmute microphone';

  @override
  String get voiceUnavailable =>
      'Voice chat is not available here: the browser only grants the microphone on HTTPS or localhost.';

  @override
  String get voiceSpeaking => 'speaking';

  @override
  String get menuPreferences => 'Preferences';

  @override
  String get menuTable => 'Table';

  @override
  String get settingsTableRules => 'Table rules';

  @override
  String get settingsTableRulesHint => 'Blinds, times, rebuys, game variant';

  @override
  String get settingsVoiceVideo => 'Voice & video';

  @override
  String get settingsVoiceVideoHint => 'Microphone, camera, network check';

  @override
  String get settingsPreferencesHint =>
      'Sound, deck, chips, seats, display size, language, theme';

  @override
  String get settingsTableHint =>
      'Your hat, the table rules, another table, leave';

  @override
  String get hostControls => 'Game controls';

  @override
  String get hostControlsHint => 'Start, pause, end, blinds up, admin key';

  @override
  String get hostPlayersHint => 'Chips, mute, kick';

  @override
  String get hostChat => 'Chat moderation';

  @override
  String get hostChatHint => 'Remove messages';

  @override
  String get hostHandsHint => 'Recent hands and replay';

  @override
  String turnOf(String name, int seconds) {
    return '$name to act · $seconds s';
  }

  @override
  String showdownStrip(int seconds) {
    return 'Showdown · $seconds s';
  }

  @override
  String nextHandIn(int seconds) {
    return 'Next hand in $seconds s';
  }

  @override
  String get adminUnsavedChanges => 'You have unsaved changes.';

  @override
  String get adminDiscard => 'Discard';

  @override
  String get voiceMicOn => 'Microphone on';

  @override
  String get voiceMicMuted => 'Microphone muted';

  @override
  String get joinAvatarChange => 'Change avatar';

  @override
  String get hatTitle => 'Hat';

  @override
  String get hatChange => 'Change hat';

  @override
  String get lookTitle => 'Avatar & hat';

  @override
  String get selfMenuTitle => 'You';

  @override
  String get hatNone => 'No hat';

  @override
  String get showHats => 'Show other players\' hats';

  @override
  String get showHeat => 'Show win streaks';

  @override
  String get playerMenuLocal => 'Only for you';

  @override
  String get playerMenuLocalHint =>
      'These settings apply on this device only and are forgotten when you leave the table. The player does not notice.';

  @override
  String get playerMenuEveryone => 'For everyone (host)';

  @override
  String get hostMuteAll => 'Mute chat, stickers and drawings';

  @override
  String get hostMic => 'Microphone';

  @override
  String get hostCamera => 'Camera';

  @override
  String get hostOnlyPlayerUnmutes =>
      'The host can only switch this off; the player turns it on again';

  @override
  String get peerVolume => 'Voice volume';

  @override
  String get peerMute => 'Mute voice';

  @override
  String get peerHideVideo => 'Hide video';

  @override
  String get peerHideHat => 'Hide hat';

  @override
  String get peerHideHeat => 'Hide win streak';

  @override
  String get peerHideStickers => 'Hide stickers';

  @override
  String get sayPhrases => 'Phrases';

  @override
  String get sayStickers => 'Stickers';

  @override
  String get landingStickers => 'Stickers: Noto Emoji (CC BY 4.0)';

  @override
  String get peerReset => 'Reset';

  @override
  String get botSection => 'Bots';

  @override
  String get botHint =>
      'Nobody to ask, or one short of a game? Add a bot: it plays its own hands and you can kick it like anyone else.';

  @override
  String get botTableFull => 'Every seat is taken. Free one to add a bot.';

  @override
  String get botAdd => 'Add a bot';

  @override
  String botAdded(String name) {
    return '$name sat down';
  }

  @override
  String get botSeatMark => 'Bot';

  @override
  String get botSeatHint => 'This seat is played by a program, not a person';

  @override
  String get botSeatFill => 'Add bot';

  @override
  String get botSeatFillHint => 'Fill this seat with a bot';

  @override
  String get peerMutedMark => 'Muted for you';

  @override
  String get peerQuietMark => 'Turned down for you';

  @override
  String get peerNoVideoMark => 'Video hidden for you';

  @override
  String heatBadge(String heat) {
    String _temp0 = intl.Intl.selectLogic(heat, {
      '1': 'Warming up: 2 hands in a row',
      '2': 'Running hot: 3 hands in a row',
      '3': 'On fire: 4 or more hands in a row',
      'other': 'Running hot',
    });
    return '$_temp0';
  }

  @override
  String hatName(String hat) {
    String _temp0 = intl.Intl.selectLogic(hat, {
      'top_hat': 'Top hat',
      'cowboy': 'Cowboy hat',
      'crown': 'Crown',
      'party': 'Party hat',
      'beanie': 'Beanie',
      'wizard': 'Wizard hat',
      'chef': 'Chef\'s hat',
      'pirate': 'Pirate hat',
      'cap': 'Baseball cap',
      'halo': 'Halo',
      'viking': 'Viking helmet',
      'sombrero': 'Sombrero',
      'fedora': 'Fedora',
      'bowler': 'Bowler hat',
      'santa': 'Santa hat',
      'tiara': 'Tiara',
      'propeller': 'Propeller beanie',
      'bunny_ears': 'Bunny ears',
      'flower_crown': 'Flower crown',
      'headband': 'Headband',
      'other': 'Hat',
    });
    return '$_temp0';
  }

  @override
  String get joinPickSeat => 'Pick a seat (optional)';

  @override
  String get joinPickSeatHide => 'Hide seats';

  @override
  String get displaySize => 'Display size';

  @override
  String get displaySizeHint => 'Larger cards, chips, buttons and text.';

  @override
  String get displayNormal => 'Normal';

  @override
  String get displayLarge => 'Large';

  @override
  String get displayExtraLarge => 'Extra large';

  @override
  String get handLine => 'Your hand line';

  @override
  String get handLineOff => 'Off';

  @override
  String get handLineBoard => 'On the table';

  @override
  String get handLineBottom => 'Below the table';

  @override
  String get invite => 'Invite';

  @override
  String get inviteTitle => 'Invite players';

  @override
  String get inviteHint =>
      'Share this link or let them scan the code. The link was copied to your clipboard.';

  @override
  String invitePlayers(int count) {
    return 'Players ($count)';
  }

  @override
  String inviteSpectators(int count) {
    return 'Spectators ($count)';
  }

  @override
  String get inviteNobody => 'Nobody yet';

  @override
  String get winnerBadge => 'Winner';

  @override
  String winsLine(String name, String amount) {
    return '$name wins $amount';
  }

  @override
  String winsLineWith(String name, String amount, String description) {
    return '$name wins $amount with $description';
  }

  @override
  String get revealInOrder => 'In order (beaten hands muck)';

  @override
  String get badgeMucked => 'Mucked';

  @override
  String logMucks(String name) {
    return '$name mucks';
  }

  @override
  String get micTitle => 'Microphone';

  @override
  String get micHint =>
      'Voice chat runs browser to browser. Your microphone is only sent to the other players at this table.';

  @override
  String get micStateOff => 'Voice chat off';

  @override
  String get micStateOn => 'Microphone on';

  @override
  String get micStateMuted => 'Microphone muted';

  @override
  String get voiceMutedByHost =>
      'The host muted your microphone. You can unmute yourself.';

  @override
  String get adminMuteVoice => 'Mute microphone';

  @override
  String get adminMutedVoice => 'Microphone muted';

  @override
  String adminPlayerActions(String name) {
    return '$name';
  }

  @override
  String get adminMuteChat => 'Mute chat';

  @override
  String get adminUnmuteChat => 'Unmute chat';

  @override
  String get sayTitle => 'Say something';

  @override
  String get sayButton => 'Quick phrase';

  @override
  String get phraseNiceHand => 'Nice hand';

  @override
  String get phraseNiceCall => 'Nice call';

  @override
  String get phraseNiceFold => 'Nice fold';

  @override
  String get phraseNiceBluff => 'Nice bluff';

  @override
  String get phraseWellPlayed => 'Well played';

  @override
  String get phraseGg => 'GG';

  @override
  String get phraseThanks => 'Thanks';

  @override
  String get phraseSorry => 'Sorry';

  @override
  String get phraseWow => 'Wow';

  @override
  String get phraseOops => 'Oops';

  @override
  String get phraseFurious => 'I\'m furious';

  @override
  String get phraseLol => 'LOL';

  @override
  String get phraseHurryUp => 'Hurry up';

  @override
  String get phraseBrb => 'Be right back';

  @override
  String get tabSettings => 'Settings';

  @override
  String get setTimeBank => 'Time bank (seconds, 0 = off)';

  @override
  String get errTimeBank => '0 to 120 seconds';

  @override
  String get setTimeBankRefill => 'Time bank refill per hand (seconds)';

  @override
  String get errTimeBankRefill => '0 to 30 seconds';

  @override
  String get setAllowStraddle => 'Allow straddle';

  @override
  String get setRunItTwice => 'Offer run it twice';

  @override
  String logStraddle(String name, String amount) {
    return '$name posts a straddle $amount';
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
    return 'Time bank · $seconds s';
  }

  @override
  String timeBankLeft(int seconds) {
    return 'Time bank $seconds s';
  }

  @override
  String get straddleToggle => 'Straddle';

  @override
  String get straddleHint =>
      'Post twice the big blind before the deal when you sit left of the big blind.';

  @override
  String get runTwiceQuestion => 'Run it twice?';

  @override
  String get runTwiceYes => 'Yes, twice';

  @override
  String get runTwiceNo => 'No, once';

  @override
  String get runTwiceWaiting => 'Waiting for the others…';

  @override
  String get runTwiceDeclined => 'Running it once';

  @override
  String get lbHandsPlayed => 'Hands played';

  @override
  String get lbVpip => 'Voluntarily in the pot';

  @override
  String get lbShowdowns => 'Showdowns won / seen';

  @override
  String placeLabel(int place) {
    return '$place.';
  }

  @override
  String get outBadge => 'Out';

  @override
  String get logExportText => 'Export text';

  @override
  String get logExportJson => 'Export JSON';

  @override
  String get logExported => 'History exported';

  @override
  String get notifyTurn => 'Notify me when it\'s my turn';

  @override
  String get notifyTurnHint =>
      'A system notification (and a vibration on phones) when the tab is in the background.';

  @override
  String get notifyDenied => 'Notifications are blocked in this browser.';

  @override
  String get notifyTitle => 'Your turn';

  @override
  String notifyBody(String table) {
    return 'It\'s your turn at $table';
  }

  @override
  String get cameraTitle => 'Camera';

  @override
  String get cameraOn => 'Camera on';

  @override
  String get cameraOff => 'Camera off';

  @override
  String get cameraHint =>
      'A small video next to your avatar, sent browser to browser like the voice. Works best with up to six players.';

  @override
  String get cameraUnavailable => 'The browser did not grant the camera.';

  @override
  String get cameraOffByHost =>
      'The host turned your camera off. You can turn it on again.';

  @override
  String get adminCameraOff => 'Turn camera off';

  @override
  String get adminCameraOffDone => 'Camera turned off';

  @override
  String get cameraJoinHint =>
      'Adds a small camera tile next to your avatar (turns the voice chat on as well). The browser asks for the camera once.';

  @override
  String get showCameras => 'Show other players\' cameras';

  @override
  String get showCamerasHint =>
      'Off saves bandwidth: the others stop sending you video. Your own camera is unaffected.';

  @override
  String get scFocusAmount => 'Type the raise amount (Esc leaves the field)';

  @override
  String get showdownSpotlight => 'Showdown spotlight';

  @override
  String spotlightSplit(String names, String description) {
    return 'Split pot – $names: $description';
  }

  @override
  String get lbAllTime => 'All time';

  @override
  String lbAllTimeNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Totals of $count finished rounds at this table',
      one: 'Totals of 1 finished round at this table',
      zero: 'No round has finished yet',
    );
    return '$_temp0';
  }

  @override
  String get lbAllTimeEmpty =>
      'Nothing here yet. When a round ends, its result is kept and totalled here — a new round on this table no longer wipes it.';

  @override
  String get lbAllTimeFailed => 'The all-time standings could not be loaded.';

  @override
  String get lbRetry => 'Try again';

  @override
  String lbRoundsPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String lbRoundsWon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wins',
      one: '1 win',
    );
    return '$_temp0';
  }

  @override
  String lbRoundTitle(int index) {
    return 'Round $index';
  }

  @override
  String get lbExportPdf => 'Export PDF';

  @override
  String get lbExported => 'Leaderboard exported';

  @override
  String get lbExportFailed => 'The export failed.';

  @override
  String get lbPdfTitle => 'Leaderboard';

  @override
  String lbPdfGenerated(String when) {
    return 'Exported $when';
  }

  @override
  String get lbPdfAllTimeNote =>
      'Every finished round at this table, added up.';

  @override
  String get lbPdfNoRounds => 'No round has finished yet.';

  @override
  String get lbColRank => '#';

  @override
  String get lbColPlayer => 'Player';

  @override
  String get lbColRounds => 'Rounds';

  @override
  String get lbColWins => 'Wins';

  @override
  String get lbColNet => 'Net';

  @override
  String get lbColStack => 'Stack';

  @override
  String get lbColHands => 'Hands';

  @override
  String get lbColHandsWon => 'Hands won';

  @override
  String get lbBot => 'bot';

  @override
  String get lbScopeSession => 'This session';

  @override
  String lbSessionNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Totals of $count finished rounds this session',
      one: 'Totals of 1 finished round this session',
      zero: 'No round of this session has finished yet',
    );
    return '$_temp0';
  }

  @override
  String get lbIncludesLive => 'Includes the round in progress';

  @override
  String get lbLiveRound => 'now';

  @override
  String get lbChartTitle => 'Net over the rounds';

  @override
  String lbChartTop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Top $count players shown',
      one: 'Top player shown',
    );
    return '$_temp0';
  }

  @override
  String lbChartAfterRound(int index) {
    return 'After round $index';
  }

  @override
  String get lbRounds => 'Rounds';

  @override
  String lbRoundWonBy(String name) {
    return 'won by $name';
  }

  @override
  String lbBiggestPotLine(String amount, String names, int hand) {
    return 'Biggest pot $amount: $names, hand #$hand';
  }

  @override
  String get lbPlayerDetailsHint => 'Tap a player for their rounds';

  @override
  String get lbBestPlace => 'Best place';

  @override
  String get lbHistory => 'Round by round';

  @override
  String get lbStatRounds => 'Rounds played / won';
}
