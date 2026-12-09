#!/usr/bin/perl
# hub_mic_check.pl - the check for /hub-mic/, the staff microphone helper the Build Hub opens.
#
#   perl _build/hub_mic_check.pl            # check only; exit 1 if anything is wrong
#   perl _build/hub_mic_check.pl --write    # after editing the page's script: write the script's new
#                                           # hash into the page's Content-Security-Policy, then check
#
# RUN IT FROM THE REPO ROOT, before every commit that touches hub-mic/index.html.
#
# Why it exists (2026-12-09): the page listens to a staff member's voice, so it is held to rules
# the rest of the site is not - no analytics, no pixels, nothing from another host, nothing stored,
# linked from nowhere, absent from the sitemap. Its Content-Security-Policy names the one script
# allowed to run by its SHA-256 hash, which is what stops a tag injected later (by a build step or
# by Cloudflare) from running there. The price: change one character of the script and the hash no
# longer matches, the browser refuses the script, and the page only shows "Open this from the
# Build Hub". --write keeps the two in step; the plain run proves it, and proves the other rules.
use strict; use warnings;
use File::Basename qw(dirname);
use File::Find;
use Cwd qw(abs_path);
use Digest::SHA qw(sha256_base64);

my $write = grep { $_ eq '--write' } @ARGV;
my $root = dirname(dirname(abs_path(__FILE__)));
die "hub_mic_check: derived root does not exist: $root\nRun it from the repo root: perl _build/hub_mic_check.pl\n" unless -d $root;
my $page = "$root/hub-mic/index.html";
die "hub_mic_check: no hub-mic/index.html under $root\n" unless -f $page;

sub slurp { my ($f) = @_; open my $h, '<:raw', $f or die "$f: $!"; local $/; my $t = <$h>; close $h; $t }
sub b64pad { my ($b) = @_; $b .= '=' while length($b) % 4; $b }

my $t = slurp($page);
my @scripts = $t =~ m{<script\b([^>]*)>(.*?)</script>}gs;      # (attrs, body) pairs
my $nscript = @scripts / 2;
my ($attrs, $body) = @scripts ? @scripts[0, 1] : ('', '');
(my $norm = $body) =~ s/\r\n?/\n/g;                             # the browser hashes the text with LF line ends
my $hash = 'sha256-' . b64pad(sha256_base64($norm));
my $CSP_RE = qr{(<meta http-equiv="Content-Security-Policy" content="[^"]*?script-src ')sha256-[A-Za-z0-9+/=]+('[^"]*">)};

if ($write) {
  die "hub_mic_check --write: expected exactly one inline <script>, found $nscript\n" unless $nscript == 1 && $attrs eq '';
  my $n = ($t =~ s{$CSP_RE}{$1$hash$2});
  die "hub_mic_check --write: no Content-Security-Policy meta with a script-src hash to update\n" unless $n;
  if ($t ne slurp($page)) { open my $h, '>:raw', $page or die "$page: $!"; print $h $t; close $h; print "hub-mic/index.html: script hash written ($hash)\n" }
  else { print "hub-mic/index.html: script hash already current ($hash)\n" }
}

my (@bad, @ok);
sub check { my ($pass, $what) = @_; if ($pass) { push @ok, $what } else { push @bad, $what } }

# 1. the one script, and the policy that names it
check($nscript == 1 && $attrs eq '', "exactly one script, inline, no attributes (found $nscript)");
my ($csp) = $t =~ m{<meta http-equiv="Content-Security-Policy" content="([^"]*)">};
$csp //= '';
check($csp =~ /(?:^|;\s*)default-src 'none'(?:;|$)/, "policy: default-src 'none' (nothing loads, nothing is sent)");
check($csp =~ /(?:^|;\s*)script-src '\Q$hash\E'(?:;|$)/, "policy: script-src is the hash of the script in the file, and only that ($hash)");
check($csp !~ /https?:|\*|'self'|'unsafe-eval'|script-src[^;]*'unsafe-inline'|connect-src|report-/, "policy: names no host, no 'self', no wildcard, no report address");
check($csp =~ /require-trusted-types-for 'script'/, "policy: require-trusted-types-for 'script' (the browser refuses text written as HTML)");
my $csp_at = index($t, '<meta http-equiv="Content-Security-Policy"');
my ($first_active) = sort { $a <=> $b } grep { $_ >= 0 } map { index($t, $_) } ('<script', '<style', '<link', '<body');
check($csp_at >= 0 && defined $first_active && $csp_at < $first_active, 'policy: sits before every script, style and link');

# 2. not a public page
check($t =~ m{<meta name="robots" content="noindex, nofollow">}, 'robots: noindex, nofollow');
check($t !~ m{rel=["']canonical}i, 'no canonical');
check($t !~ m{PARTIAL:|\#include|<!-- GA4|<!-- META PIXEL|<!-- OG -->|googletagmanager|gtag\(|fbq\(|dataLayer}i, 'no header or footer partial, no analytics, no pixel, no share card');

# 3. nothing loaded, nothing stored, nothing written as HTML
check($t !~ m{<(?:img|iframe|object|embed|video|audio|source|form|base|script\s[^>]*src)\b}i, 'no image, frame, media, form or outside script element');
my @hrefs = $t =~ m{\b(?:href|src|action|poster)\s*=\s*"([^"]*)"}gi;
check(!(grep { !/^data:/ } @hrefs), 'every href/src is a data: address (the icon): ' . scalar(@hrefs) . ' found');
my $css = join("\n", $t =~ m{<style\b[^>]*>(.*?)</style>}gs);
check($css !~ m{\@import|\@font-face|url\s*\(|image-set|src\s*:}i && $t !~ m{\sstyle\s*=}i, 'styles: no @import, no @font-face, no url(), no style attribute');
check($norm !~ m{\bfetch\s*\(|XMLHttpRequest|sendBeacon|WebSocket|EventSource|\bimport\s*\(|importScripts|\.src\s*=|createElement}, 'script: no fetch, beacon, socket, import or created element');
check($norm !~ m{localStorage|sessionStorage|document\.cookie|indexedDB|\bcaches\b|console\.}, 'script: no storage, no cookie, no console logging');
check($norm !~ m{innerHTML|outerHTML|insertAdjacentHTML|document\.write|\beval\s*\(|new\s+Function}, 'script: words are never written as HTML');
my @posts = $norm =~ m{(\.postMessage\s*\([^;]*;)}g;
check(@posts == 1 && $posts[0] =~ /,\s*origin\s*\)\s*;$/ && $norm !~ m{postMessage\s*\([^;]*['"]\*['"]}, 'script: one postMessage, to the checked origin, never "*"');
check($norm !~ m{history\.(?:push|replace)State|location\.(?:hash|search|href)\s*=}, 'script: never writes to the address bar');
check($t !~ /[^\x00-\x7F]/ && $t !~ /\r/, 'file is plain ASCII with LF line ends');

# 4. linked from nowhere, in no list
my $sm = -f "$root/sitemap.xml" ? slurp("$root/sitemap.xml") : '';
check($sm !~ /hub-mic/i, 'sitemap.xml does not list it');
my $rb = -f "$root/robots.txt" ? slurp("$root/robots.txt") : '';
check($rb !~ /hub-mic/i, 'robots.txt does not name it (naming it there would advertise it)');
check(slurp("$root/_build/gen_sitemap.pl") =~ /\^hub-mic\//, '_build/gen_sitemap.pl skips it');
check(slurp("$root/_build/gen_canonicals.pl") =~ /\^hub-mic\//, '_build/gen_canonicals.pl skips it');
my @mentions;
find({ no_chdir => 1, wanted => sub {
  my $p = $File::Find::name;
  if (-d $p) { $File::Find::prune = 1 if $p =~ m{/(?:\.git|\.claude|_build|PHOTO PATHWAYS|hub-mic|assets/photos|assets/preowned)$}; return }
  return unless $p =~ /\.(?:html?|js|css|xml|txt|json|php|htaccess|webmanifest)$/i || $p =~ m{/\.htaccess$};
  my $c = slurp($p);
  push @mentions, substr($p, length($root) + 1) if $c =~ /hub-mic/i;
} }, $root);
check(!@mentions, 'no other page, script, stylesheet or list on the site mentions it' . (@mentions ? ': ' . join(', ', @mentions) : ''));

print "ok    $_\n" for @ok;
print "FAIL  $_\n" for @bad;
printf "\nhub-mic: %d checks, %d failed%s\n", scalar(@ok) + scalar(@bad), scalar(@bad), (@bad ? '' : ' - the page is as the rules say');
exit(@bad ? 1 : 0);
