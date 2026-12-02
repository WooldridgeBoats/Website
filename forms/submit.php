<?php
/* ═══════════════════════════════════════════════════════════════════
   FORM-01 — Wooldridge Boats form handler
   ═══════════════════════════════════════════════════════════════════
   One endpoint for every site form. The sending form identifies itself
   with a `form` field; recipients are HARD-CODED here per form and are
   never taken from the request. Sends the shop the submission and the
   customer an auto-response (WEB-F-01 / WEB-F-06).

   Forms served (Stephen 26 Aug 2026, revising the 2 Aug scheme):
     contact  -> info@   cc data@   (auto-response Reply-To: info@)
     quote    -> sales@  cc data@   (a quote IS a sales lead; same
                 lane. Auto-response Reply-To: sales@)
     careers  -> data@   cc parts@, luke@, grant@
                 (auto-response Reply-To: data@. stephen@ is off this
                 Cc deliberately - data@ is an alias on his mailbox
                 and sits on the To, so he still gets it)
     quiz     -> data@   cc danny@  (Stephen 9 Nov 2026: the Which
                 Wooldridge quiz's "send us your answers" box, same two
                 people its mailto reached. It replaced a mailto that hung
                 Danny's new Outlook on "Loading" - a visitor whose mail app
                 stalls just leaves, so the send moved server-side. Mail from
                 website@ to data@ passes the INQUIRIES flow's trigger, so
                 quiz leads still reach the Build Hub. Auto-response
                 Reply-To: danny@, the person the quiz hands them to.)
     build    -> data@   (no cc)    (Stephen 12 Nov 2026: the Build & Price
                 "submit my build" button, which is only in use while the
                 configurator's price lock is on. data@ is the one address
                 the configurator's mail-app path has always copied, so the
                 INQUIRIES flow files these for the Build Hub the same way.
                 Auto-response Reply-To: sales@, same as the quote route.
                 This is the ONLY route with a per-IP rate limit - see the
                 block just after the credential file is found.)
   info@ was VACATED in July - that reasoning stands as history and is
   in the governance doc's mail-routing section - but it is a real
   shared mailbox, read again as of 26 Aug 2026 (Stephen's ruling), so
   general contact goes back to it.
   The 'reply' key on each route is the Reply-To on the CUSTOMER's
   auto-response, so a reply lands in the lane that owns the form.
   Both transports read that one key, so they cannot drift.

   The customer auto-response includes a full copy of what they sent
   (Stephen 2 Aug 2026) — text only; uploaded files don't ride back.

   Change recipients in $ROUTES below — nothing else needs editing.

   ───────────────────────────────────────────────────────────────────
   DO NOT PUT mail() BACK IN THIS FILE. Here is what happened.
   ───────────────────────────────────────────────────────────────────
   Until 3 Aug 2026 this handler used PHP mail(), i.e. the GoDaddy cPanel
   web server's local MTA. Every single form email was silently thrown
   away, while the page cheerfully showed a thank-you. Proven by effect:
   test submissions never arrived, not even in Junk.

   Why: wooldridgeboats.com publishes
       SPF    v=spf1 include:spf.protection.outlook.com -all
       DMARC  p=reject
   SPF authorises Microsoft 365 and nothing else, and DMARC says reject
   anything that fails. The cPanel server is not M365, so mail it sends
   as @wooldridgeboats.com fails SPF, fails DKIM, and gets refused at
   SMTP by M365 and Gmail alike. mail() returning true only ever meant
   "the local MTA queued it" — it knows nothing about the rejection that
   happens later, which is exactly why the failure was invisible.

   Two fixes were considered and one was rejected:
     • Add the web server to SPF — REJECTED 3 Aug 2026. The server is on
       a SHARED IP (107.180.116.132). Authorising it in our SPF would
       authorise every other tenant on that IP to send as us.
     • cPanel DKIM — NOT AVAILABLE. This GoDaddy cPanel build has no
       Email Deliverability / DKIM tool at all.

   So the site now sends the way a mail client does: authenticated SMTP
   straight to Microsoft 365, as a DEDICATED send-only mailbox,
   website@wooldridgeboats.com (Stephen's final call, 3 Aug 2026 — the
   data@ alias route below was considered and abandoned as too
   convoluted: an alias can't authenticate, so it would have meant
   putting Stephen's own mailbox password on a web server). Because
   M365 is the sender, SPF and DKIM and DMARC all pass, zero DNS changes.
   It also means we get a SYNCHRONOUS answer — the handler knows whether
   the message was accepted and tells the browser the truth instead of a
   thank-you (see the ok:false paths below and the failure copy on the
   three form pages).

   Credentials live OUTSIDE the web root and OUTSIDE the repo, in
   `.mailsecret.php` in the hosting account's home directory
   (`/home/hx01pil7u5iy/.mailsecret.php` on the current host). It is
   found by walking up from the document root, so dev and production
   both work with one file. Expected shape — a PHP file that RETURNS an
   array, so that even if it were ever moved inside the web root the
   server would execute it rather than serve the secrets as text:

       <?php
       return array(
         // which way out of the building. 'smtp' when the key is absent
         // (the legacy default); 'graph' = Microsoft Graph over HTTPS,
         // the only transport THIS host can deliver (GoDaddy blocks
         // outbound 25/465/587 - confirmed in writing 18 Aug 2026, see
         // TRANSPORT VERDICT below). Any other value is a loud config
         // error, never a silent fallback onto a transport nobody chose.
         'transport' => 'graph',

         // graph transport (forms/lib/wb-graph.php) - all three required
         // when transport is 'graph':
         'tenant_id'     => '<Entra tenant GUID>',
         'client_id'     => '<app registration Application (client) ID>',
         'client_secret' => '<client secret VALUE>',

         // smtp transport (forms/lib/wb-smtp.php) - kept for a future
         // host with open ports; ignored while transport is 'graph':
         'host' => 'smtp.office365.com',
         'port' => 587,
         'user' => 'website@wooldridgeboats.com',
         'pass' => '<its password / app password>',

         // both transports send as this mailbox:
         'from' => 'website@wooldridgeboats.com',
       );

   If that file is missing or unreadable, or the selected transport's
   credentials are blank, this handler LOGS the reason and returns
   ok:false. It never claims success. The response `error` strings are
   a fixed contract (the go-live briefing's decoder table reads them):
   503 'mail config missing' / 'mail config unreadable' /
   'mail credentials not set' (smtp keys blank) / 'mail config
   incomplete' (graph keys blank, or an unknown transport value); a
   genuine refusal by the mail service itself is 502 with THE one
   transport-neutral send-failure string, 'mail send failed'
   (which replaced 'smtp send failed' when the graph transport landed,
   18 Aug 2026 - one string whichever transport is configured).

   'user' and 'from' are kept as SEPARATE config keys but are expected to be
   the SAME address now that the sender is a dedicated mailbox — it
   authenticates as itself, so there is no alias rewriting to work around
   and no From: surprise. (Earlier drafts of this file used data@, an
   alias on Stephen's own stephen@ mailbox; that route was abandoned 3 Aug
   2026 because an alias can't authenticate and putting Stephen's own
   password on a web server was too much exposure. The two keys stayed
   separate in case a future mailbox change repeats that situation.)

   TRANSPORT VERDICT, 18 Aug 2026 - why 'graph' exists and smtp stays:
   the SMTP AUTH question above went MOOT on this host before it was
   ever answered. Stephen port-tested from the cPanel Terminal: outbound
   25, 465 AND 587 are all blocked, and GoDaddy support confirmed in
   writing the same day that opening them is not possible on shared
   hosting. Every wb-smtp send died as a connect-timeout before one
   SMTP byte moved. Outbound 443 works (the cPanel git deploy pulls
   GitHub over it), so transport 'graph' sends the same mail as the
   same website@ mailbox through Microsoft Graph sendMail instead
   (forms/lib/wb-graph.php: client-credentials token, then
   POST /users/website@.../sendMail, saveToSentItems on).
   Dependencies for graph: an Entra app registration holding the
   Mail.Send APPLICATION permission with admin consent granted
   (Richard), and its Application (client) ID + client secret VALUE
   pasted into .mailsecret.php (Stephen). The tenant GUID is public and
   already baked into the go-live briefing. The smtp branch is kept
   intact and byte-equivalent for a future host with open ports.
   ═══════════════════════════════════════════════════════════════════ */

require_once dirname(__FILE__) . '/lib/wb-smtp.php';
require_once dirname(__FILE__) . '/lib/wb-graph.php';

header('Content-Type: application/json; charset=utf-8');

/* An 8 MB resume plus an SMTP round trip to Microsoft can outrun the default
   30-second execution limit, and a timeout mid-DATA is the one failure mode
   that could still be ambiguous. Buy headroom. */
@set_time_limit(90);

$ROUTES = array(
  'contact' => array('to' => 'info@wooldridgeboats.com', 'cc' => 'data@wooldridgeboats.com', 'reply' => 'info@wooldridgeboats.com'),
  'quote'   => array('to' => 'sales@wooldridgeboats.com', 'cc' => 'data@wooldridgeboats.com', 'reply' => 'sales@wooldridgeboats.com'),
  'careers' => array('to' => 'data@wooldridgeboats.com', 'cc' => 'parts@wooldridgeboats.com, luke@wooldridgeboats.com, grant@wooldridgeboats.com', 'reply' => 'data@wooldridgeboats.com'),
  'quiz'    => array('to' => 'data@wooldridgeboats.com', 'cc' => 'danny@wooldridgeboats.com', 'reply' => 'danny@wooldridgeboats.com'),
  'build'   => array('to' => 'data@wooldridgeboats.com', 'cc' => '', 'reply' => 'sales@wooldridgeboats.com'),
);
$FROM_NAME   = 'Wooldridge Website';
$AUTO_REPLY  = true;

/* ─── the lead routes' auto-response (2 Dec 2026, Grant's ask via Stephen) ─
   Build sheets, quote requests and the quiz send box are leads, and their
   automatic reply is Danny's: it introduces him, promises a phone call within
   a day (24 hours, weekends included - Stephen's ruling), and copies Danny and
   Tyler so the customer has real people from the first email. Replies go to
   Danny. Contact and careers keep the plain confirmation below, unchanged.
   The 24-hour promise is backed by the Build Hub's lead alert on STEPHEN-11
   (_LAUNCHER\lead-alert.ps1): a lead still unanswered in the Hub after 24
   hours emails Stephen and Richard. Change the promise here and that script's
   clock together. */
$LEAD_ROUTES   = array('build', 'quote', 'quiz');
$LEAD_REPLY_TO = 'danny@wooldridgeboats.com';
$LEAD_CC       = 'danny@wooldridgeboats.com, tyler@wooldridgeboats.com';
$MAX_UPLOAD  = 8 * 1024 * 1024;                  /* total attachment budget, bytes */
$ALLOWED_EXT = array('pdf','doc','docx','jpg','jpeg','png','heic','webp');

/* the one sentence a visitor sees when the send genuinely fails. Plain,
   non-technical, and it hands them a working way through. */
$USER_FAIL_MSG = 'We couldn\'t send that. Please email info@wooldridgeboats.com or call (206) 722-8998.';

/* ─── logging ─────────────────────────────────────────────────────────
   Two destinations on purpose: the PHP error log (always exists, hard to
   find on this host) and a plain file in the home directory beside the
   credential file (easy to find, and the way to verify by effect that a
   submission actually left the building). Never log the password. */
$WB_LOGFILE = null;
function wb_log($msg){
  global $WB_LOGFILE;
  $line = '[WB-FORM ' . date('Y-m-d H:i:s T') . '] ' . $msg;
  @error_log($line);
  if ($WB_LOGFILE !== null) @error_log($line . "\n", 3, $WB_LOGFILE);
}

/* $detail is for the log, $userMsg is for the visitor's screen */
function fail($code, $detail, $userMsg = null){
  global $USER_FAIL_MSG;
  http_response_code($code);
  echo json_encode(array(
    'ok'      => false,
    'error'   => $detail,
    'message' => ($userMsg !== null ? $userMsg : $USER_FAIL_MSG),
  ));
  exit;
}
function clean_header($s){ return trim(preg_replace('/[\r\n]+/', ' ', (string)$s)); }  /* header-injection guard */

/* one "Key: value" line from the WB-INQUIRY block at the end of a lead's
   summary (lead auto-response, 2 Dec 2026); '' when the block or key is absent */
function wb_inq_field($body, $key){
  $p = strpos((string)$body, 'WB-INQUIRY v1');
  if ($p === false) return '';
  if (preg_match('/^' . preg_quote($key, '/') . ':[ \t]*(.+?)[ \t]*$/m', substr((string)$body, $p), $m)) return $m[1];
  return '';
}
/* "ANDREW S FAZEKAS" -> "Andrew", "Tim Bunao" -> "Tim"; '' for an empty name */
function wb_first_name($name){
  $n = trim(preg_replace('/\s+/', ' ', (string)$name));
  if ($n === '') return '';
  $f = explode(' ', $n);
  $f = $f[0];
  if (preg_match('/^[A-Z]{2,}$/', $f)) $f = ucfirst(strtolower($f));
  return $f;
}

/* ─── the 'build' route's out-tray (12 Nov 2026) ───────────────────────
   Build & Price submissions are saved on this host BEFORE they are mailed,
   so a build is never lost when Microsoft's mail service is not answering
   (seen 12 Nov 2026: Graph timed out for half an hour and every submission
   came back 502). The save is one JSON file per build in `wb-build-queue`
   beside the credential file, in the account home, outside every web root.
   - mail goes       -> the file is deleted.
   - mail fails      -> the file stays, the visitor is told yes (we have the
                        build), and the next 'build' submission that DOES
                        send delivers the waiting ones. No timer, no cron.
   - cannot save     -> nothing changes: the route behaves as it did before.
   A file being delivered is renamed `.sending` first so two requests never
   send the same one; a file that will not parse, or has failed 40 times, is
   renamed `.bad` and left for a person. No other route uses any of this. */
function wb_queue_dir($home){
  $d = rtrim((string)$home, '/') . '/wb-build-queue';
  /* never keep customer data anywhere the web can reach: if the credential
     file were ever found under the document root, there is no out-tray */
  $root = isset($_SERVER['DOCUMENT_ROOT']) ? rtrim((string)$_SERVER['DOCUMENT_ROOT'], '/') : '';
  if ($root !== '' && strpos($d . '/', $root . '/') === 0) return null;
  if (!is_dir($d)) @mkdir($d, 0700);
  return is_dir($d) ? $d : null;
}
function wb_queue_save($home, $item){
  $d = wb_queue_dir($home);
  if ($d === null) return null;
  $json = json_encode($item);
  if ($json === false || strlen($json) > 1000000) return null;   /* a real build is a few KB; anything huge is not saved */
  $f = $d . '/' . date('Ymd-His') . '-' . substr(md5(uniqid('wbq', true)), 0, 8) . '.json';
  if (@file_put_contents($f, $json, LOCK_EX) === false) return null;
  return $f;
}
function wb_queue_flush($home, $graph, $from, $canFinish){
  global $AUTO_REPLY;
  if (!function_exists('glob')) return;
  $d = wb_queue_dir($home);
  if ($d === null) return;
  $now = time();
  /* When the server could not finish the visitor's answer first, they are
     still waiting on this request: deliver one file at most, and give each
     Graph call a shorter leash. */
  $max = $canFinish ? 3 : 1;
  if (!$canFinish) $graph->timeout = 8;
  /* a claim left behind by a request that died is released after 10 minutes */
  $stale = glob($d . '/*.json.sending');
  if (is_array($stale)){
    foreach ($stale as $s){
      if (@filemtime($s) < $now - 600) @rename($s, substr($s, 0, -8));
    }
  }
  $files = glob($d . '/*.json');
  if (!is_array($files) || count($files) === 0) return;
  sort($files);                                   /* names start with the save time: oldest first */
  $done = 0;
  foreach ($files as $f){
    if ($done >= $max || time() - $now > 12) break;   /* a few per submission, and never for long */
    if (@filemtime($f) > $now - 120) continue;    /* saved in the last two minutes: its own request may still be mailing it */
    $claim = $f . '.sending';
    if (!@rename($f, $claim)) continue;           /* another request took it */
    @touch($claim);                               /* the 10-minute stale-claim clock starts now, not at the save time */
    $item = json_decode((string)@file_get_contents($claim), true);
    if (!is_array($item) || !isset($item['gm']) || !is_array($item['gm'])){
      @rename($claim, $f . '.bad');
      wb_log('QUEUE: set aside a saved build that will not read: ' . basename($f));
      continue;
    }
    try {
      $graph->send($from, $item['gm']);
    } catch (WBGraphError $e){
      /* Put it back with its try count raised, at the BACK of the line (a
         new name), so one build that can never send does not hold up the
         ones behind it. After 40 tries it is set aside as .bad for a person.
         The new copy is written beside the claim and swapped in, so a failed
         write never empties the only copy. */
      $item['tries'] = (isset($item['tries']) ? (int)$item['tries'] : 0) + 1;
      $dead = ($item['tries'] >= 40);
      $back = $dead ? $f . '.bad' : $d . '/' . date('Ymd-His') . '-' . substr(md5(uniqid('wbq', true)), 0, 8) . '.json';
      $json = json_encode($item);
      if ($json !== false && @file_put_contents($back . '.tmp', $json, LOCK_EX) !== false && @rename($back . '.tmp', $back)){
        @unlink($claim);
      } else {
        @unlink($back . '.tmp');
        @rename($claim, $back);
      }
      wb_log('QUEUE: saved build not delivered (try ' . $item['tries'] . ($dead ? ', SET ASIDE as .bad for a person' : '') . '): ' . basename($f) . ' : ' . $e->getMessage());
      return;                                     /* stop here: if Microsoft is not answering, the rest would fail too */
    }
    $done++;
    wb_log('QUEUE: delivered a saved build from ' . date('Y-m-d H:i', isset($item['saved']) ? (int)$item['saved'] : $now) . ': ' . basename($f));
    if (!empty($AUTO_REPLY) && isset($item['email']) && $item['email'] !== '' && isset($item['ar_body'])){
      try {
        $arm = array(
          'subject'      => isset($item['ar_subject']) ? $item['ar_subject'] : 'We received your inquiry - Wooldridge Boats',
          'body'         => array('contentType' => 'Text', 'content' => $item['ar_body']),
          'from'         => array('emailAddress' => array('address' => $from, 'name' => 'Wooldridge Boats')),
          'toRecipients' => array(array('emailAddress' => array('address' => $item['email'], 'name' => isset($item['name']) ? $item['name'] : ''))),
          'replyTo'      => array(array('emailAddress' => array('address' => isset($item['reply']) ? $item['reply'] : 'sales@wooldridgeboats.com'))),
          'internetMessageHeaders' => array(array('name' => 'X-Auto-Response-Suppress', 'value' => 'All')),
        );
        /* builds saved from 2 Dec 2026 on carry Danny's copy list; older saved files have none */
        if (!empty($item['ar_cc']) && is_array($item['ar_cc'])) $arm['ccRecipients'] = wb_graph_rcpt($item['ar_cc']);
        $graph->send($from, $arm);
      } catch (WBGraphError $e){
        wb_log('QUEUE: the copy to the submitter failed (the saved build itself DID deliver): ' . $e->getMessage());
      }
    }
    @unlink($claim);
  }
}

/* ─── locate the credential file ──────────────────────────────────────
   Walk up from the document root (and from this file) until `.mailsecret.php`
   turns up. Derived, not hardcoded: /public_html/dev and /public_html are
   different depths, and the governance rule here is that absolute paths
   break silently. WB_MAIL_CONFIG in the environment wins if set. */
function wb_find_config(){
  $env = getenv('WB_MAIL_CONFIG');
  if ($env !== false && $env !== '' && @is_readable($env)) return $env;

  $bases = array();
  if (!empty($_SERVER['DOCUMENT_ROOT'])) $bases[] = $_SERVER['DOCUMENT_ROOT'];
  $bases[] = dirname(dirname(__FILE__));            /* the site root as deployed */

  $tried = array();
  foreach ($bases as $base){
    $dir = rtrim(str_replace('\\', '/', $base), '/');
    for ($i = 0; $i < 5 && $dir !== '' && $dir !== '/'; $i++){
      $cand = $dir . '/.mailsecret.php';
      if (!isset($tried[$cand])){
        $tried[$cand] = true;
        if (@is_readable($cand)) return $cand;
      }
      $up = dirname($dir);
      if ($up === $dir) break;
      $dir = $up;
    }
  }
  return null;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') fail(405, 'POST only', 'That page expects a form submission.');

/* 2026-10-29: a body bigger than the host's post_max_size reaches this script with
   $_POST and $_FILES both EMPTY, so it used to fail as 'name required' and tell a
   visitor who had typed their name to check the form. Say what really happened. */
if (empty($_POST) && empty($_FILES) && isset($_SERVER['CONTENT_LENGTH']) && (int)$_SERVER['CONTENT_LENGTH'] > 0)
  fail(413, 'request body over post_max_size (' . (int)$_SERVER['CONTENT_LENGTH'] . ' bytes)', 'Those files were too large for us to receive - please try fewer or smaller ones.');

/* honeypot: real users never fill this; bots do. Pretend success. */
if (!empty($_POST['website'])) { echo json_encode(array('ok' => true)); exit; }

$form = isset($_POST['form']) ? $_POST['form'] : 'contact';
if (!isset($ROUTES[$form])) $form = 'contact';
$route = $ROUTES[$form];

$name  = clean_header(isset($_POST['name'])  ? $_POST['name']  : '');
$email = clean_header(isset($_POST['email']) ? $_POST['email'] : '');
$phone = clean_header(isset($_POST['phone']) ? $_POST['phone'] : '');
$badFields = 'Please check the form — a name plus a phone number or email address is needed.';
if ($name === '')  fail(400, 'name required', $badFields);
/* 2026-11-05 (Stephen, from Rachel's request): the CONTACT form requires email AND a
   callable phone (at least 7 digits; formatting and extensions allowed). Keyed on the
   POSTED value, not on $form, because $form also falls back to 'contact' for a missing
   or unknown form name. Every other form keeps "phone or email" below. */
if (isset($_POST['form']) && $_POST['form'] === 'contact'){
  if ($email === '') fail(400, 'email required', 'Please add your email address so we can reply.');
  if (strlen(preg_replace('/\D+/', '', $phone)) < 7) fail(400, 'phone required', 'Please add a phone number we can call you back on, with at least 7 digits.');
}
if ($email === '' && $phone === '') fail(400, 'phone or email required', $badFields);
if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) fail(400, 'bad email', 'That email address doesn\'t look right — please check it.');

$subject = clean_header(isset($_POST['subject']) ? $_POST['subject'] : '');
if ($subject === '') $subject = ucfirst($form) . ' — ' . $name;

/* body: prefer a prebuilt summary (quote tool), else assemble every field */
$body = '';
if (!empty($_POST['summary'])) {
  $body = (string)$_POST['summary'];
} else {
  $skip = array('form','subject','summary','website');
  foreach ($_POST as $k => $v){
    if (in_array($k, $skip, true)) continue;
    $body .= ucfirst($k) . ": " . trim((string)$v) . "\n";
  }
}
/* keep the customer-visible content separate from the shop-only meta footer:
   the auto-response echoes $body back to the customer, and their own IP in a
   confirmation email reads as creepy rather than transparent */
$meta = "\n---\nSent by the wooldridgeboats.com " . $form . " form\n"
      . "Time: " . date('Y-m-d H:i:s T') . "\n"
      . "IP: " . (isset($_SERVER['REMOTE_ADDR']) ? $_SERVER['REMOTE_ADDR'] : '?') . "\n";

/* attachments (photos / resume) */
$parts = array();
$total = 0;
$skipped = array();   /* files the host refused (e.g. over upload_max_filesize) - noted for the shop, 2026-10-29 */
if (!empty($_FILES)){
  foreach ($_FILES as $f){
    if (!is_array($f)) continue;
    if ($f['error'] !== UPLOAD_ERR_OK){
      /* this used to be a silent skip: the mail went out without the photo and nobody knew */
      if ($f['error'] !== UPLOAD_ERR_NO_FILE)
        $skipped[] = preg_replace('/[^A-Za-z0-9. _-]/', '_', isset($f['name']) ? (string)$f['name'] : '?') . ' (upload error ' . (int)$f['error'] . ')';
      continue;
    }
    $total += $f['size'];
    if ($total > $MAX_UPLOAD) fail(413, 'attachments too large (8 MB total)', 'Those files add up to more than 8 MB — please send fewer or smaller ones.');
    $ext = strtolower(pathinfo($f['name'], PATHINFO_EXTENSION));
    if (!in_array($ext, $ALLOWED_EXT, true)) fail(415, 'file type not allowed: ' . $ext, 'That file type isn\'t accepted. PDF, Word, or a photo works.');
    $parts[] = array(
      'name' => preg_replace('/[^A-Za-z0-9. _-]/', '_', $f['name']),
      'data' => file_get_contents($f['tmp_name']),
    );
  }
}

if (!empty($skipped)){
  $meta .= "NOT ATTACHED - the host refused: " . implode(', ', $skipped) . "\n";
  wb_log('SKIPPED ' . $form . ' attachments: ' . implode(', ', $skipped));
}

/* ─── credentials ─────────────────────────────────────────────────── */
$cfgPath = wb_find_config();
if ($cfgPath === null){
  wb_log('ABORT ' . $form . ': no .mailsecret.php found walking up from '
    . (isset($_SERVER['DOCUMENT_ROOT']) ? $_SERVER['DOCUMENT_ROOT'] : '?')
    . ' — create it in the hosting account home directory (see the comment block in forms/submit.php)');
  fail(503, 'mail config missing');
}
$WB_LOGFILE = dirname($cfgPath) . '/wb-form-mail.log';

/* ─── per-IP rate limit: the 'build' route ONLY (12 Nov 2026) ─────────
   The Build & Price submit mails visitor-typed text to a visitor-typed
   address (the auto-response), so it gets a ceiling the other routes do
   not have: 20 submissions per IP per hour. Same pattern as
   forms/river-ripper-scores.php. The tally sits beside the credential
   file in the account home, outside every web root. If that file cannot
   be read or written the limit simply does not apply - a storage hiccup
   must never turn a real customer away. Over the limit the answer is
   429 / ok:false, and the page falls back to the visitor's own mail app.
   No other route reaches this block. */
if ($form === 'build'){
  $BUILD_RATE = 20;
  $rateFile = dirname($cfgPath) . '/wb-form-build-rate.json';
  $rateIp   = isset($_SERVER['REMOTE_ADDR']) ? $_SERVER['REMOTE_ADDR'] : '0';
  $rateKey  = md5($rateIp);
  $rateNow  = time();
  $rate = json_decode((string)@file_get_contents($rateFile), true);
  if (!is_array($rate)) $rate = array();
  $hits = array();
  if (isset($rate[$rateKey]) && is_array($rate[$rateKey])){
    foreach ($rate[$rateKey] as $t){
      if ((int)$t > $rateNow - 3600) $hits[] = (int)$t;
    }
  }
  if (count($hits) >= $BUILD_RATE){
    wb_log('RATE-LIMITED build from ' . $rateIp . ' (' . count($hits) . ' in the last hour)');
    fail(429, 'rate limited', 'We have received several builds from you in the last hour. Please try again a little later, or call (206) 722-8998.');
  }
  $hits[] = $rateNow;
  $rate[$rateKey] = $hits;
  foreach ($rate as $k => $v){
    if (!is_array($v) || count($v) === 0 || max($v) < $rateNow - 3600) unset($rate[$k]);
  }
  @file_put_contents($rateFile, json_encode($rate), LOCK_EX);
}

$MAIL = @include $cfgPath;
if (!is_array($MAIL)){
  wb_log('ABORT ' . $form . ': ' . $cfgPath . ' did not return an array');
  fail(503, 'mail config unreadable');
}
/* No default for 'user' on purpose: guessing a mailbox name here would
   produce a 535 that looks like a wrong password. Make the config say it. */
$MAIL = array_merge(array(
  'host' => 'smtp.office365.com',
  'port' => 587,
  'user' => '',
  'pass' => '',
  'from' => 'website@wooldridgeboats.com',
  'transport'     => 'smtp',
  'tenant_id'     => '',
  'client_id'     => '',
  'client_secret' => '',
), $MAIL);

/* Which way out of the building. Absent/'smtp' = the legacy SMTP leg,
   kept byte-equivalent to the 3 Aug behavior; 'graph' = Microsoft Graph
   over HTTPS, the only transport THIS host can deliver (see the header).
   Anything else is a typo and gets a loud config error - never a silent
   fallback onto a transport nobody chose. */
$TRANSPORT = strtolower(trim((string)$MAIL['transport']));
if ($TRANSPORT === '') $TRANSPORT = 'smtp';
if ($TRANSPORT !== 'smtp' && $TRANSPORT !== 'graph'){
  wb_log('ABORT ' . $form . ": unknown 'transport' value '" . $MAIL['transport'] . "' in " . $cfgPath
    . " - use 'smtp' or 'graph'");
  fail(503, 'mail config incomplete');
}
if ($TRANSPORT === 'graph'){
  foreach (array('tenant_id', 'client_id', 'client_secret') as $gk){
    if (trim((string)$MAIL[$gk]) === ''){
      wb_log('ABORT ' . $form . ": transport is 'graph' but '" . $gk . "' is missing or blank in " . $cfgPath
        . ' - the app registration values come from Richard; see FORM MAIL - GO LIVE BRIEFING');
      fail(503, 'mail config incomplete');
    }
  }
} else if (trim((string)$MAIL['user']) === '' || trim((string)$MAIL['pass']) === ''){
  wb_log('ABORT ' . $form . ": 'user' or 'pass' is empty in " . $cfgPath
    . ' — pending SMTP AUTH being enabled on the data@ mailbox (Richard) and the password being put in the file (Stephen)');
  fail(503, 'mail credentials not set');
}
/* What we ASK to send as — the dedicated mailbox itself, so no alias
   rewriting applies. See the header comment. */
$FROM = ($MAIL['from'] !== '') ? $MAIL['from'] : $MAIL['user'];
$fromDomain = (strpos($FROM, '@') !== false) ? substr($FROM, strpos($FROM, '@') + 1) : 'wooldridgeboats.com';

/* shared by both transports: who this goes to, and the auto-response
   text - built once so the two transports can never drift on wording */
$to      = $route['to'];
$envRcpt = array_merge(wb_addr_list($to), wb_addr_list($route['cc']));

$ar_reply = $route['reply'];
$ar_cc    = array();
if (in_array($form, $LEAD_ROUTES, true)){
  /* Danny's reply - see $LEAD_ROUTES above. A build names the boat from the
     WB-INQUIRY block the page sends ("16' Alaskan LT"). A quote request does
     not: its Model line is our best-fit pick, not necessarily the boat they
     asked about. */
  $first = wb_first_name($name);
  if ($form === 'build'){
    $mdl  = wb_inq_field($body, 'Model');
    $len  = wb_inq_field($body, 'Length');
    $what = trim((preg_match('/^\d{2}$/', $len) ? $len . "' " : '') . $mdl);
    $thanks     = 'Thank you for sending us your ' . ($what !== '' ? $what . ' ' : '') . 'build.';
    $ar_subject = 'Your ' . ($what !== '' ? $what . ' ' : '') . 'build — Wooldridge Boats';
  } else if ($form === 'quote'){
    $thanks     = 'Thank you for your quote request.';
    $ar_subject = 'Your quote request — Wooldridge Boats';
  } else {
    $thanks     = 'Thank you for sending us your quiz answers.';
    $ar_subject = 'Your Which Wooldridge answers — Wooldridge Boats';
  }
  $call = (strlen(preg_replace('/\D+/', '', $phone)) >= 7)
    ? "I'm Danny Cook, the Sales Manager here, and I'll call you within a day at the number you gave us."
    : "I'm Danny Cook, the Sales Manager here, and I'll be in touch within a day. If you'd like a call, reply with the best number to reach you.";
  $ar_b = 'Hi' . ($first !== '' ? ' ' . $first : '') . ",\n\n"
        . $thanks . "\n\n"
        . $call . " We can go over any of the options, talk through power or layout, or work out what suits your water best. "
        . "If you'd rather not wait, just reply here or call us at (206) 722-8998.\n\n"
        . "I've also copied Tyler Lee, our Marketing Director. If you'd like more photos, video or anything else that helps you picture the boat, he can get that to you easily.\n\n"
        . "We're looking forward to working with you.\n\n"
        . "Thank you!\n\n"
        . "Danny Cook\nSales Manager\nWooldridge Boats\nOffice: (206) 722-8998\nDirect: (206) 210-9604\ndanny@wooldridgeboats.com\nwooldridgeboats.com\n\n"
        . "----------------------------------------\n"
        . "A copy of what you sent us:\n\n"
        . $body;
  $ar_reply = $LEAD_REPLY_TO;
  $ar_cc    = wb_addr_list($LEAD_CC);
} else {
  $ar_b = "Thank you for your inquiry — this is an automatic confirmation that it reached us.\n\n"
        . "A real person will be in contact with you within 2-3 business days.\n\n"
        . "If it's time-sensitive, call the shop directly: (206) 722-8998, Mon-Thu 6:00am-4:30pm Pacific.\n\n"
        . "Wooldridge Boats - 1303 S 96th St, Seattle, WA 98108\nFamily built since 1915.\n\n"
        . "----------------------------------------\n"
        . "A copy of what you sent us:\n\n"
        . $body;
  $ar_subject = 'We received your ' . ($form === 'careers' ? 'application' : 'inquiry') . ' — Wooldridge Boats';
}
if ($parts) $ar_b .= "\n(Your attached file" . (count($parts) > 1 ? "s" : "") . " reached us too, but "
      . (count($parts) > 1 ? "they aren't" : "it isn't") . " included in this copy.)\n";

/* ─── transport 'graph': two HTTPS round trips, then the truth ────── */
if ($TRANSPORT === 'graph'){
  $graph = new WBGraph(array(
    'tenant_id'     => $MAIL['tenant_id'],
    'client_id'     => $MAIL['client_id'],
    'client_secret' => $MAIL['client_secret'],
    'timeout'       => 15,
  ));

  $gm = array(
    'subject'      => $subject,
    'body'         => array('contentType' => 'Text', 'content' => $body . $meta),
    'from'         => array('emailAddress' => array('address' => $FROM, 'name' => $FROM_NAME)),
    'toRecipients' => wb_graph_rcpt(wb_addr_list($to)),
    /* Graph only carries custom x- headers; X-WB-Form matches the smtp leg */
    'internetMessageHeaders' => array(array('name' => 'X-WB-Form', 'value' => $form)),
  );
  $ccList = wb_addr_list($route['cc']);
  if ($ccList) $gm['ccRecipients'] = wb_graph_rcpt($ccList);
  /* Reply-To is what makes hitting Reply reach the CUSTOMER even though
     the message legitimately comes from our own authenticated mailbox */
  if ($email !== '') $gm['replyTo'] = array(array('emailAddress' => array('address' => $email, 'name' => $name)));
  if ($parts){
    $gm['attachments'] = array();
    foreach ($parts as $p){
      $gm['attachments'][] = array(
        '@odata.type'  => '#microsoft.graph.fileAttachment',
        'name'         => $p['name'],
        'contentType'  => 'application/octet-stream',
        'contentBytes' => base64_encode($p['data']),
      );
    }
  }

  /* 'build' route only: save first, mail second - see "the 'build' route's
     out-tray" above. $qFile stays null for every other route, and for a
     build that could not be saved, and then nothing below changes. */
  $qFile = null;
  if ($form === 'build' && !$parts){            /* the page sends no files; a post that carries some is not saved */
    $qFile = wb_queue_save(dirname($cfgPath), array(
      'saved'      => time(),
      'tries'      => 0,
      'name'       => $name,
      'email'      => $email,
      'reply'      => $ar_reply,
      'ar_cc'      => $ar_cc,
      'gm'         => $gm,
      'ar_subject' => $ar_subject,
      'ar_body'    => $ar_b,
    ));
    if ($qFile === null) wb_log('QUEUE: could not save this build before mailing - it is mailed with no saved copy');
  }

  try {
    $graph->send($FROM, $gm);
  } catch (WBGraphError $e){
    wb_log('FAILED ' . $form . ' -> ' . implode(', ', $envRcpt) . ' via graph : ' . $e->getMessage()
      . ' | trace: ' . implode(' / ', $graph->trace));
    if ($qFile !== null){
      /* the build is safe on this host: the visitor gets a yes, and a later
         'build' submission that does send will deliver it */
      wb_log('QUEUED build for later delivery: ' . basename($qFile));
      echo json_encode(array('ok' => true, 'queued' => true));
      exit;
    }
    fail(502, 'mail send failed');
  }
  wb_log('SENT ' . $form . ' -> ' . implode(', ', $envRcpt) . ' via graph'
    . ($parts ? ' (' . count($parts) . ' attachment' . (count($parts) > 1 ? 's' : '') . ')' : ''));
  if ($qFile !== null) @unlink($qFile);          /* mailed: the saved copy has done its job */

  /* customer auto-response — same rule as the smtp leg: a failed
     auto-response is NOT a failed submission; log it and still say yes */
  if ($AUTO_REPLY && $email !== ''){
    try {
      $arm = array(
        'subject'      => $ar_subject,
        'body'         => array('contentType' => 'Text', 'content' => $ar_b),
        'from'         => array('emailAddress' => array('address' => $FROM, 'name' => 'Wooldridge Boats')),
        'toRecipients' => array(array('emailAddress' => array('address' => $email, 'name' => $name))),
        'replyTo'      => array(array('emailAddress' => array('address' => $ar_reply))),
        /* Auto-Submitted cannot ride Graph (custom headers must be x-);
           X-Auto-Response-Suppress is the one Exchange honors anyway */
        'internetMessageHeaders' => array(array('name' => 'X-Auto-Response-Suppress', 'value' => 'All')),
      );
      if ($ar_cc) $arm['ccRecipients'] = wb_graph_rcpt($ar_cc);   /* lead routes: Danny + Tyler */
      $graph->send($FROM, $arm);
    } catch (WBGraphError $e){
      wb_log('auto-response to the submitter failed (submission itself DID send): ' . $e->getMessage());
    }
  }
  echo json_encode(array('ok' => true));
  if ($form === 'build'){
    /* this build just mailed, so Microsoft is answering: deliver any builds
       saved while it was not. The visitor's answer is finished first where
       the server allows it, so they are not kept waiting on someone else's. */
    $canFinish = false;
    if (function_exists('ignore_user_abort')) @ignore_user_abort(true);
    if (function_exists('fastcgi_finish_request'))        { $canFinish = (@fastcgi_finish_request() !== false); }
    else if (function_exists('litespeed_finish_request')) { $canFinish = (@litespeed_finish_request() !== false); }
    else if (function_exists('flush'))                    { @flush(); }
    wb_queue_flush(dirname($cfgPath), $graph, $FROM, $canFinish);
  }
  exit;
}

/* ─── transport 'smtp': assemble the shop mail ────────────────────── */
$hdrs = array();
$hdrs[] = 'Date: ' . date('r');
$hdrs[] = 'Message-ID: <' . md5(uniqid('wb', true)) . '@' . $fromDomain . '>';
$hdrs[] = 'From: ' . wb_addr($FROM, $FROM_NAME);
$hdrs[] = 'To: ' . $to;
if ($route['cc'] !== '') $hdrs[] = 'Cc: ' . $route['cc'];
/* Reply-To is what makes hitting Reply reach the CUSTOMER even though the
   message legitimately comes from our own authenticated mailbox */
if ($email !== '') $hdrs[] = 'Reply-To: ' . wb_addr($email, $name);
$hdrs[] = 'Subject: ' . wb_hdr($subject);
$hdrs[] = 'X-WB-Form: ' . $form;
$hdrs[] = 'MIME-Version: 1.0';

if ($parts){
  $bnd = 'wb' . md5(uniqid('', true));
  $hdrs[] = 'Content-Type: multipart/mixed; boundary="' . $bnd . '"';
  $msg  = "--$bnd\r\nContent-Type: text/plain; charset=utf-8\r\n\r\n" . $body . $meta . "\r\n";
  foreach ($parts as $p){
    $msg .= "--$bnd\r\nContent-Type: application/octet-stream; name=\"{$p['name']}\"\r\n"
          . "Content-Transfer-Encoding: base64\r\nContent-Disposition: attachment; filename=\"{$p['name']}\"\r\n\r\n"
          . chunk_split(base64_encode($p['data'])) . "\r\n";
  }
  $msg .= "--$bnd--\r\n";
} else {
  $hdrs[] = 'Content-Type: text/plain; charset=utf-8';
  $msg  = $body . $meta;
}
$shopMessage = implode("\r\n", $hdrs) . "\r\n\r\n" . $msg;

/* ─── send it, and report the truth ───────────────────────────────── */
$smtp = new WBSmtp(array(
  'host'    => $MAIL['host'],
  'port'    => $MAIL['port'],
  'user'    => $MAIL['user'],
  'pass'    => $MAIL['pass'],
  'ehlo'    => $fromDomain,
  'timeout' => 20,
));

try {
  $smtp->connect();
  $smtp->send($FROM, $envRcpt, $shopMessage);
} catch (WBSmtpError $e){
  wb_log('FAILED ' . $form . ' -> ' . implode(', ', $envRcpt) . ' via smtp : ' . $e->getMessage()
    . ' | trace: ' . implode(' / ', $smtp->trace));
  $smtp->quit();
  fail(502, 'mail send failed');
}
wb_log('SENT ' . $form . ' -> ' . implode(', ', $envRcpt) . ' via smtp'
  . ($parts ? ' (' . count($parts) . ' attachment' . (count($parts) > 1 ? 's' : '') . ')' : ''));

/* customer auto-response (WEB-F-06 wording — business days, on purpose),
   with a full copy of their own message (Stephen 2 Aug 2026).
   A failed auto-response is NOT a failed submission: the shop already has
   it, so log it and still tell the visitor yes. */
if ($AUTO_REPLY && $email !== ''){
  $ar_h = array();
  $ar_h[] = 'Date: ' . date('r');
  $ar_h[] = 'Message-ID: <' . md5(uniqid('ar', true)) . '@' . $fromDomain . '>';
  $ar_h[] = 'From: ' . wb_addr($FROM, 'Wooldridge Boats');
  $ar_h[] = 'To: ' . wb_addr($email, $name);
  $ar_h[] = 'Reply-To: ' . $ar_reply;
  if ($ar_cc) $ar_h[] = 'Cc: ' . implode(', ', $ar_cc);
  $ar_h[] = 'Subject: ' . wb_hdr($ar_subject);
  $ar_h[] = 'Auto-Submitted: auto-replied';
  $ar_h[] = 'X-Auto-Response-Suppress: All';
  $ar_h[] = 'MIME-Version: 1.0';
  $ar_h[] = 'Content-Type: text/plain; charset=utf-8';

  try {
    $smtp->send($FROM, array_merge(array($email), $ar_cc), implode("\r\n", $ar_h) . "\r\n\r\n" . $ar_b);
  } catch (WBSmtpError $e){
    wb_log('auto-response to the submitter failed (submission itself DID send): ' . $e->getMessage());
  }
}

$smtp->quit();
echo json_encode(array('ok' => true));
