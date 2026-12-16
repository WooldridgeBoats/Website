#!/usr/bin/perl
# gen_from_canon.pl - THE canon command: the workbook drives the website.
#
# ONE script carries a change in the canon workbook - a standard feature, a spec,
# a description, a lineup fact OR A PRICE - to every surface it reaches, then
# proves it landed. Stephen's rulings: humans edit the workbook only and one
# script regenerates everything downstream (2026-10-10); the pricing canon gets
# the same one-command process, from either computer (2026-10-13); one command
# for both canons, prices first, the workbook owns every price - including the
# 82 overlay-added options - and "this command cant hold anything back"
# (2026-10-14).
#
# Core Perl only; runs on macOS system perl and on Git for Windows perl.
#
#   perl _build/gen_from_canon.pl --xlsx <CANON>/WB\ PRICING\ CANON.xlsx --canon <CANON>/CSV\ MIRRORS
#       --by "<who entered it>" --with "<who it was discussed with>" [--why "<reason>"] [--dry-run]
#   perl _build/gen_from_canon.pl --canon <folder of CSVs>      (legacy: spec tabs only, from the CSVs)
#
#   --dry-run  reports every change it would make and writes nothing. Run it first.
#   --by / --with  required when a price changes (the CHANGE LOG names both - Stephen, 2026-10-13);
#              --why goes into the log and names the price-sheet archive folder.
#   Rarely needed: --repo <Website folder>, --out <WB CANON DATA.json>, --soc-out <WB CANON SOC.json>,
#              --pipeline <PRICE SHEETS/_PIPELINE>, --qb-import <Desktop/QB IMPORT>, --sales-tools <SALES TOOLS>
#              (all found by themselves), --sheets run|dry|skip|force (the branded price sheets; default run; force rebuilds them with no price moved).
#
# HOW A RUN GOES (nothing outside git is written unless every check passes):
#   0. The website repo must have no uncommitted changes to tracked files (git is
#      the rollback), and the workbook is read once (all tabs).
#   1. PRICES. The pricing tabs are compared with the website (const MODELS with
#      tools/RULES_OVERLAY.js applied, and the trailer picker's const DATA).
#      Anything that is not a price - a renamed option, a new or removed row, a
#      changed restriction - is NOT WIRED YET and stops the run before anything is
#      written, with the list. So does a Center Console row that no longer equals
#      its windshield twin (Grant's rule Q-CFG-12: edit the windshield row), an
#      option whose unit does not follow its price, and a trailer whose as-stocked
#      total is not base + standard items.
#   2. Every price that differs is written where it lives: const MODELS (hulls,
#      engines, adders, options - one number at a time, count-guarded), the trailer
#      picker's const DATA, and the 82 overlay-added options' prices via
#      _build/gen_rules_overlay.pl --prices. Then the repo's 18 print price sheets
#      (gen_pricesheets.pl + inject_partials.pl) and the "from" price on the home
#      page, quiz, quote and compare pages (only that number - gen_fleet.pl also
#      rewrites the home page's photos, so it is not run). On EVERY run, price change
#      or not: the options guide's typed prices (option-guide/index.html; each priced
#      line maps to its canon item(s) in _build/option_guide_prices.tsv - Stephen
#      2026-10-15, "Canon fills them"). A priced line the map does not back stops the run.
#   3. SPECS: the configurator's std arrays, tools/STD_DATA.js, the 18 model pages'
#      STD / SPECS / DESC blocks, tools/SPEC_DATA.js (unchanged from v1.1). Since
#      2026-11-03 also each model page's PRICE-NOTE block - the lede under "2026 Base
#      Pricing" - picked from the ENGINES tab's base-engine flag (a $0 engine flagged
#      base = the standard engine and jet ride in the hull price, so the page says so;
#      every other model keeps the before-power sentence). No canon cell holds it, and a
#      note change never rebuilds the branded price sheets (they do not carry it). Since
#      2026-11-03 (later that day) also each model page's PRICES blocks - the "from $" and
#      the per-configuration base-hull tables of the "2026 Base Pricing" fold - rendered
#      from the BOATS tab and the model's LINEUP name (xlsx runs; WBPriceCanon.pm). Until
#      then that fold was static text, and the 10-21 / 10-27 hull moves left ten pages stale.
#      Since 2026-11-04 also the "2026 Package Pricing" fold directly under it (PACKAGES markers
#      around the whole fold; Stephen's ruling: one row per configuration and length, "Ready to
#      Run from $X" / "Fully Loaded from $Y" = the lowest tier-1 / tier-3 price over that row's
#      power options, the CONFIG UPCHARGE rows as notes in the sheet's own adder wording),
#      rendered from the PACKAGES tab (xlsx runs; WBPriceCanon.pm). When step 6a rewrites the
#      PACKAGES tab, the fold is rendered again from the rewritten tab in the same run.
#      Later the same day (Stephen: "it should say what the packages include") the fold also
#      lists what Ready to Run includes and what Fully Loaded adds - the printed sheet's tier
#      legend, built by WBPackages from PRICE SHEETS/_PIPELINE/package-recipes.json against the
#      configurator (the PACKAGES tab carries prices only). So the run needs _PIPELINE
#      (--pipeline, found by itself beside CANON) and stops before writing anything without it.
#   4. stamp_assets.pl, then BOTH checks: verify_spec_canon.pl and the pricing
#      check (verify_pricing_canon.pl's code). On a FAIL every website file is put
#      back (git checkout) and nothing else is written. verify_spec_canon.pl gets the
#      SALES TOOLS folder this run found, so its audit of Tyler's PDFs runs on his Mac
#      too (audit rows never fail a run).
#   5. Only after a PASS: the CSV mirrors (all 14 tabs), WB CANON DATA.json and
#      WB CANON SOC.json (the Sales Order Creator's prices - the Hub server reads
#      it straight from the canon folder, so it is written temp-then-rename and
#      never half-written), then the full check again with those included.
#   6. DOWNSTREAM, each only when what it reads changed: the PACKAGES tab regenerated from the
#      package recipes (written into the workbook through Excel - P3 only - by CANON/_build/
#      write_tab_from_csv.ps1, proved in a fresh Excel); the price sheets' trailer shop add-ons; the price sheets'
#      printed wording for EZ Loader items (trailer-addon-labels.json <- TRAILERS tab PRICE SHEET WORDING rows, 2026-12-16;
#      a wording row naming no STD/OPT item, an empty wording or two items sharing one stops the run before any write);
#      the branded price sheets (all 19 rebuilt and verified - needs Rockwell; a set whose only
#      change is the printed date is left as it was, Tyler's rule adopted by Stephen 2026-10-19;
#      the changed ones are placed with the old ones archived and published to SALES TOOLS);
#      the ITEM CODE LOOKUP page (P3; since 2026-10-20 also carried into CANON.html's "Item codes" tab by
#      QB IMPORT/_build/embed_lookup.pl); the used-boat appraiser; (since 2026-12-08 these three tools live in the Build Hub,
#      BUILD MASTERS/TOOLS/<TOOL>/index.html, and only the P3 - the machine holding the Hub's repository - writes them; see step 6d);
#      the prop selector; the "Boat facts" view in CANON.html (CANON/_build/BOAT FACTS/
#      build_boat_facts.pl, every real run, a failure is loud but not fatal); the Pricing data half of CANON.html
#      (QB IMPORT/_build/census/run_census.ps1 - P3 only, when a pricing mirror changed; it carries the standing
#      "Prices to type in QuickBooks" list). Then this run's QuickBooks price moves printed, a final check of
#      everything, and the CHANGE LOG entry in CANON/README.md.
#   7. What it cannot do from where it runs is printed as OWED, naming the machine.
#      Since 2.3 (2026-11-05, Tyler's ask): one OWED line per lineup model whose SPECS, STD FEATURES or
#      LINEUP rows moved since the last run (mirrors vs the workbook) - "Tyler's SPECS-STANDARD FEATURES
#      PDFs: Rogue HDPE (SPECS: Transom Gauge @16, ...)". It goes into the CHANGE LOG's Owed line too, and
#      /canon-sync drafts Tyler an email from it after a real P3 run. Prices etc. never owe him one.
#
# SALES TOOLS (Tyler's folder; step c publishes the price-sheet PDFs into its PRICE SHEETS)
# is found once, from where SQUIRREL HOLE sits, by WBSpecCanon::find_sales_tools:
# <library>/SALES TOOLS on the P3, <OneDrive>/Wooldridge Boats Inc_ - SALES TOOLS on Tyler's
# Mac, where each folder is its own OneDrive shortcut. The "sales:" line names the folder it
# used. Before 2.2, step c let publish_sales_tools.pl guess <library>/SALES TOOLS, which does
# not exist on the Mac, so every Mac run that rebuilt the sheets stopped there and steps d-i
# never ran (2026-10-15). Not found now = the sheets are still placed in the library, the
# SALES TOOLS copy is OWED, and the run carries on.
#
# Line endings: text is handled as LF internally; a rewritten file keeps the line
# ending it already had on disk. Spec CSV mirrors are LF without BOM; pricing
# mirrors keep their BOM and line endings (see WBPriceCanon::mirror_bytes).
use strict;
use warnings;
use File::Basename qw(dirname basename);
use Cwd qw(abs_path);
use Getopt::Long;
use lib dirname(abs_path(__FILE__));
use WBSpecCanon qw(slurp_bytes slurp_text write_text read_xlsx_tabs tabs_to_csv_text load_canon load_canon_from_tabs
                   render_std_json models_std_spans render_stdgrid render_specs_block render_spec_data_js
                   tagline_html intro_html base_engine_models engines_grid_from_csv price_notes price_note_html
                   find_sales_tools CANON_TABS DRIVEN_TABS);
use WBPriceCanon qw(PRICE_TABS FROM_PAGES load_site canon_from_tabs compare_prices plan_price_writes apply_splices
                    from_prices from_nodes mirror_bytes soc_blobs soc_file_bytes verify_pricing fmt_price
                    OPTION_GUIDE option_guide_plan sheet_stamp keep_unchanged_sheets
                    fold_rows fold_spans render_pricing_fold fold_change_text
                    package_rows package_plan render_package_fold package_span package_change_text check_package_folds);
use JSON::PP;
use Digest::SHA qw(sha256_hex);
use Encode qw(encode);
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

our $VERSION = '2.3';
my ($canon_dir, $xlsx, $repo, $dry, $out, $soc_out, $pipeline, $qb_import, $sales_opt, $by, $with, $why);
my $sheets = 'run';
GetOptions('canon=s' => \$canon_dir, 'xlsx=s' => \$xlsx, 'repo=s' => \$repo, 'dry-run' => \$dry, 'out=s' => \$out,
           'soc-out=s' => \$soc_out, 'pipeline=s' => \$pipeline, 'qb-import=s' => \$qb_import, 'sales-tools=s' => \$sales_opt,
           'sheets=s' => \$sheets, 'by=s' => \$by, 'with=s' => \$with, 'why=s' => \$why) or die "see the header of $0 for usage\n";
die "--sheets must be run, dry, skip or force\n" unless $sheets =~ /^(run|dry|skip|force)$/;
die "--canon <folder> is required (the CSV mirrors live there)\n" unless defined $canon_dir;
$repo = dirname(dirname(abs_path(__FILE__))) unless defined $repo;
# 2026-10-21: a Windows-style path (backslashes) from PowerShell made dirname() return '.', so the outputs aimed at the
# current folder and the SALES TOOLS lookup failed. Git's perl treats a backslash as an ordinary character: fold them here.
for ($repo, $canon_dir, $xlsx, $out, $soc_out) { s{\\}{/}g if defined }
$repo =~ s{[\\/]+$}{}; $canon_dir =~ s{[\\/]+$}{};
die "repo not found (no build-and-price/index.html under $repo)\n" unless -f "$repo/build-and-price/index.html";
die "--canon folder not found: $canon_dir\n" unless -d $canon_dir;
$out     = dirname($canon_dir) . '/WB CANON DATA.json' unless defined $out;
$soc_out = dirname($canon_dir) . '/WB CANON SOC.json'  unless defined $soc_out;
my $build = "$repo/_build";          # the TARGET repo's own generators (each derives its root from its own location)
my $mode = defined $xlsx ? 'xlsx' : 'csv';
my $canon_root = dirname($canon_dir);            # CANON
my $sqh        = dirname($canon_root);           # SQUIRREL HOLE
# PRICE SHEETS/_PIPELINE: the branded sheets (step 6) and, since 2026-11-04, the package fold's "what each package
# includes" lists (WBPackages + package-recipes.json, the same source the printed sheets use) - so it is found up front
$pipeline = "$sqh/60 SALES AND DEALERS/PRICE SHEETS/_PIPELINE" unless defined $pipeline;
$pipeline =~ s{\x5c}{/}g; $pipeline =~ s{/+$}{};
# Tyler's SALES TOOLS folder, found once from where SQUIRREL HOLE sits (see the header); step 4 and step c use it
my ($sales_tools, $sales_how) = defined $sales_opt ? ($sales_opt, 'given with --sales-tools') : find_sales_tools($sqh);
if (defined $sales_tools) {
  $sales_tools =~ s{\x5c}{/}g; $sales_tools =~ s{/+$}{};
  ($sales_tools, $sales_how) = (undef, "$sales_tools ($sales_how) does not exist") unless -d $sales_tools;
}
my $st_sheets = (defined $sales_tools && -d "$sales_tools/PRICE SHEETS") ? "$sales_tools/PRICE SHEETS" : undef;
print "gen_from_canon.pl $VERSION  mode: $mode", ($dry ? '  (DRY RUN - nothing written)' : ''), "\nrepo : $repo\ncanon: $canon_dir\nout  : $out\n";
print "soc  : $soc_out\n" if $mode eq 'xlsx';
print 'sales: ', (!defined $sales_tools ? "NOT FOUND - $sales_how"
                  : "$sales_tools  ($sales_how)" . ($st_sheets ? '' : ' - but it holds no PRICE SHEETS folder')), "\n";

my @owed;                            # printed at the end: what this run could not do from here
# every helper runs under THIS perl ($^X), never a bare 'perl': Stephen's PowerShell has no perl on PATH (2026-10-21 stop)
sub run_perl {                       # run one of the repo's own generators; die on failure
  my ($what, @args) = @_;
  my $r = system($^X, @args);
  die "$what failed (exit " . ($r >> 8) . ")\n" if $r;
}
sub git_lines { my (@a) = @_; my $cmd = join(' ', 'git', '-C', qq{"$repo"}, @a); my @l = `$cmd`; die "git @a failed\n" if $?; chomp @l; return @l }

# ------------------------------------------------- 0. preflight + workbook ----
unless ($dry) {
  my @dirty = git_lines('status', '--porcelain', '--untracked-files=no');
  die "the website repo has uncommitted changes to tracked files - commit or stash them first (git is this command's rollback):\n"
    . join('', map { "  $_\n" } @dirty) if @dirty;
}
my $C; my %texts; my $tabs;
if ($mode eq 'xlsx') {
  print "xlsx : $xlsx\n";
  $tabs = read_xlsx_tabs($xlsx, { dates => 1 });
  for my $t (CANON_TABS) {
    unless ($tabs->{$t}) { die "workbook has no tab named '$t'\n" if grep { $_ eq $t } DRIVEN_TABS; next }
    $texts{$t} = tabs_to_csv_text($tabs->{$t}, $t);
  }
  for my $t (PRICE_TABS) { die "workbook has no tab named '$t'\n" unless $tabs->{$t} }
  $C = load_canon_from_tabs({ map { $_ => $texts{$_} } DRIVEN_TABS });
} else {
  $C = load_canon($canon_dir);
  print "pricing: SKIPPED - prices are read from the workbook only; run with --xlsx\n";
}
printf "canon: %d models, %d with standard features, %d with specs, %d with descriptions\n",
  scalar @{ $C->{lineup} }, scalar keys %{ $C->{std} }, scalar keys %{ $C->{specs} }, scalar keys %{ $C->{desc} };
# the price note under "2026 Base Pricing" on every model page follows the ENGINES tab's base-engine flag (2026-11-03);
# price_notes() stops the run if a base-engine model is not a jet, so "engine and jet" is never written on a guess
my $N;
{
  my $eg = $mode eq 'xlsx' ? $tabs->{ENGINES} : (-f "$canon_dir/ENGINES.csv" ? engines_grid_from_csv("$canon_dir/ENGINES.csv") : undef);
  if ($eg) {
    my $B = base_engine_models($eg);
    $N = price_notes($C, $B);
    printf "price note: %d model(s) carry a standard engine in the hull price (ENGINES base flag): %s\n", scalar keys %$B, join(', ', sort keys %$B);
  } else { print "price note: ENGINES.csv not found beside the spec mirrors - the model pages' price note is left as it is\n" }
}
# the "2026 Base Pricing" fold on every model page (its "from $" and base-hull tables) is rendered from the BOATS tab
# (2026-11-03). xlsx runs only, like every other price: a CSV-only run leaves the fold as it is and says so.
my $BOATS = $mode eq 'xlsx' ? WBPriceCanon::rows_of($tabs->{BOATS}, 'BOATS') : undef;
print "pricing fold: the model pages' 2026 Base Pricing fold is left as it is (prices come from the workbook only; run with --xlsx)\n" unless $BOATS;
# the "2026 Package Pricing" fold under it (Ready to Run / Fully Loaded from-prices per configuration) is rendered from the
# PACKAGES tab (2026-11-04), xlsx runs only. When this run regenerates the PACKAGES tab downstream (step 6a), the fold is
# rendered again from the rewritten tab and checked there, so the pages never lag the tab by one run.
my $PACKAGES = $mode eq 'xlsx' ? WBPriceCanon::rows_of($tabs->{PACKAGES}, 'PACKAGES') : undef;
print "package fold: the model pages' 2026 Package Pricing fold is left as it is (prices come from the workbook only; run with --xlsx)\n" unless $PACKAGES;
# its "what each package includes" lists are the printed sheet's tier legend (WBPackages, PRICE SHEETS/_PIPELINE): stop now,
# before anything is written, if that folder is not reachable from here
die "STOPPED before writing anything: the 2026 Package Pricing fold's package lists come from PRICE SHEETS/_PIPELINE"
  . " (package-recipes.json + WBPackages.pm) and it is not reachable at $pipeline - pass --pipeline <folder>\n"
  if $PACKAGES && !(-f "$pipeline/package-recipes.json" && -f "$pipeline/WBPackages.pm");
my $PKG_LEGENDS;                     # built on first use: after step 2 has written the configurator the sheets' recipes resolve against
sub package_fold_into {              # (page text, LINEUP row, \count, \list, \marker count) -> the text with its package fold rendered from $PACKAGES
  my ($t, $m, $cnt, $moved, $marks) = @_;
  my ($id, $slug) = ($m->{model_id}, $m->{page_slug});
  $PKG_LEGENDS //= WBPriceCanon::package_legends($repo, $pipeline);
  my $b = package_span($t, $slug);
  my $want = render_package_fold($slug, $m->{model_name}, package_plan(package_rows($id, $PACKAGES), $BOATS, $id), $b->{indent}, $PKG_LEGENDS->{$id});
  if ($b->{have} ne $want) {
    my $what = package_change_text($b->{have}, $want);
    $$cnt++; push @$moved, "$m->{model_name}: $what";
    print "  models/$slug: 2026 Package Pricing fold re-derived from PACKAGES - $what\n";
  }
  $$marks++ unless $b->{marked};
  substr($t, $b->{s}, $b->{len}) = $b->{marked} ? $want : "$want\n";
  return $t;
}

my ($changed_files, $content_changes, $marker_adds, $price_changes, $guide_changes, $note_changes, $fold_changes) = (0, 0, 0, 0, 0, 0, 0);
my @note_moved;                      # model ids whose price note this run rewrote (for the CHANGE LOG)
my @fold_moved;                      # "model: what moved" for every page whose 2026 Base Pricing fold this run rewrote
my ($pkg_changes, @pkg_moved) = (0); # the same for the 2026 Package Pricing fold (2026-11-04)
sub save {                           # write only when the text changed; keep the file's own line ending
  my ($p, $text, $eol, $what) = @_;
  my $old = scalar slurp_text($p);
  if ($old eq $text) { return 0 }
  $changed_files++;
  if ($dry) { print "  would write $what\n" } else { write_text($p, $text, $eol); print "  wrote $what\n" }
  return 1;
}

# ------------------------------------------------------------- 1-2. PRICES ----
my $price_list = [];
my $WORDING = { pairs => [], problems => [], diffs => [] };   # the price sheets' printed wording plan (2026-12-16)
my $soc_before;                      # the Sales Order Creator blobs as the website held them before this run
if ($mode eq 'xlsx') {
  print "\nPRICES\n";
  $soc_before = soc_blobs($repo);
  my $S = load_site($repo);
  my $PC = canon_from_tabs($tabs);
  my $R = compare_prices($S, $PC);
  my @stop;
  push @stop, map { "NOT WIRED YET  $_->{tab} $_->{key}: $_->{msg}" } @{ $R->{other} };
  push @stop, map { "CENTER CONSOLE $_" } @{ $R->{link} };
  push @stop, map { "ARITHMETIC     $_" } @{ $R->{math} };
  my $P = plan_price_writes($S, $R);
  push @stop, map { "NOT WIRED YET  $_" } @{ $P->{refuse} };
  push @stop, map { "OPTIONS GUIDE  $_" } @{ option_guide_plan($repo, $tabs)->{problems} };
  # 2026-12-16: the price sheets' printed wording for EZ Loader items (TRAILERS tab, PRICE SHEET WORDING rows)
  $WORDING = WBPriceCanon::wording_plan($PC, (-d $pipeline ? $pipeline : undef));
  push @stop, map { "PRICE SHEET WORDING  $_" } @{ $WORDING->{problems} };
  if (@stop) {
    print "STOPPED before writing anything - the workbook holds changes this command cannot carry yet,\n"
        . "or cells that disagree with each other. Fix these in the workbook (or ask for the change to be wired):\n";
    print "  $_\n" for @stop;
    exit 1;
  }
  $price_list = $R->{price};
  $price_changes = @$price_list;
  die "STOPPED before writing anything: this run changes $price_changes price(s). Every canon change is logged with who entered it\n"
    . "and who it was discussed with (Stephen, 2026-10-13). Run it again with --by \"<your name>\" --with \"<names>\" [--why \"<reason>\"].\n"
    if $price_changes && !$dry && !(defined $by && length $by && defined $with && length $with);
  my $twins = grep { $_->{loc}{copy_of} } @$price_list;
  if (!defined $WORDING->{file}) { printf "  %-28s %d row(s); PRICE SHEETS/_PIPELINE not reachable - not compared\n", 'price sheet wording', scalar @{ $WORDING->{pairs} } }
  elsif ($WORDING->{not_in_canon}) { printf "  %-28s the TRAILERS tab has no PRICE SHEET WORDING rows yet - %s (%d wordings) is left as it is\n", 'price sheet wording', WBPriceCanon::WORDING_FILE, $WORDING->{not_in_canon} }
  elsif ($WORDING->{labels_differ}) { printf "  %-28s %d difference(s) from %s - %s rewrites it and rebuilds the branded sheets:\n", 'price sheet wording', scalar @{ $WORDING->{diffs} }, WBPriceCanon::WORDING_FILE, ($dry ? 'a real run' : 'this run'); print "    $_\n" for @{ $WORDING->{diffs} } }
  else { printf "  %-28s %d wording(s) in step with %s%s\n", 'price sheet wording', scalar @{ $WORDING->{pairs} }, WBPriceCanon::WORDING_FILE, ($WORDING->{bytes_differ} ? ' (its comment or layout will be rewritten; no sheet changes)' : '') }
  printf "  %d price(s) differ from the website%s\n", $price_changes, $twins ? " ($twins of them Center Console twins that follow their windshield row)" : '';
  for my $d (@$price_list) {
    printf "    %-8s %-70s %10s -> %s%s\n", $d->{tab}, ($d->{key} =~ s/^[A-Z]+\|//r), ($d->{site} eq '' ? 'on request' : $d->{site}),
      ($d->{canon} eq '' ? 'on request' : $d->{canon}), ($d->{loc}{copy_of} ? '  (twin)' : '');
  }
  if ($price_changes) {
    # a. const MODELS + const DATA, one number at a time
    my $t = $S->{cfg_text};
    my @sp = ((map { [$S->{models_off} + $_->[0], $_->[1], $_->[2]] } @{ $P->{models} }),
              (map { [$S->{data_off} + $_->[0], $_->[1], $_->[2]] } @{ $P->{data} }));
    if (@sp) {
      $t = apply_splices($t, \@sp);
      printf "  configurator: %d number(s) in const MODELS, %d in the trailer picker\n", scalar @{ $P->{models} }, scalar @{ $P->{data} };
      save($S->{cfg_path}, $t, $S->{cfg_eol}, 'build-and-price/index.html');
    }
    # b. the overlay-added options (the workbook owns their prices)
    if (%{ $P->{overlay} }) {
      printf "  rules overlay: %d overlay-added option price(s) from the workbook\n", scalar keys %{ $P->{overlay} };
      if ($dry) { print "  would run gen_rules_overlay.pl --prices\n"; $changed_files++ }
      else {
        my $all = {};                # every added option's workbook price, so the overlay is regenerated from canon in full
        for my $k (keys %{ $S->{rows}{OPTIONS} }) {
          my $r = $S->{rows}{OPTIONS}{$k}; next unless $r->{loc}{kind} eq 'added';
          my $c = $PC->{OPTIONS}{$k}; $all->{ $r->{loc}{id} } = ($c->{price_usd} eq '' ? undef : 0 + $c->{price_usd});
        }
        my $pf = "$build/.canon-prices-$$.json";
        write_text($pf, JSON::PP->new->canonical(1)->encode($all), "\n");
        my $ok = eval { run_perl('gen_rules_overlay.pl', "$build/gen_rules_overlay.pl", '--prices', $pf, "$repo/build-and-price/index.html", "$repo/tools/RULES_OVERLAY.js"); 1 };
        unlink $pf;
        die $@ unless $ok;
        $changed_files++;
      }
    }
    # c. the repo's print price sheets + the "from" prices
    if ($dry) { print "  would re-derive the from-prices\n" }
    else {
      # (the print price sheets themselves are regenerated every run, in c2 below)
      my $F = from_prices(load_site($repo));
      for my $pg (FROM_PAGES) {
        my ($f, $var) = @$pg;
        my ($pt, $peol) = slurp_text("$repo/$f");
        my $n = from_nodes($pt, $var);
        my @fs;
        for my $id (sort keys %$F) {
          my $node = $n->{$id} or die "$f: const $var has no entry for model '$id'\n";
          push @fs, [$node->{s}, $node->{e} - $node->{s} + 1, fmt_price($F->{$id})] unless $node->{v} == $F->{$id};
        }
        if (@fs) { printf "  %s: %d from-price(s)\n", $f, scalar @fs; save("$repo/$f", apply_splices($pt, \@fs), $peol, $f) }
      }
    }
  }
  # c2. the repo's print price sheets - EVERY run since 2026-10-21 pm, price change or not: an option added to or retired
  #     from a model (the Sportster's battery list, carried by the tab writer's -RowChanges) changes a sheet with no price
  #     change, and until then the two generators ran only inside the price branch, so that sheet stayed stale. Both are
  #     idempotent and take seconds; stamp_assets.pl runs after them and puts the asset hashes back.
  if ($dry) { print "  would regenerate pricesheets/ (gen_pricesheets.pl + inject_partials.pl)\n" }
  else { run_perl('gen_pricesheets.pl', "$build/gen_pricesheets.pl"); run_perl('inject_partials.pl', "$build/inject_partials.pl") }
  # d. the options guide's typed prices - every run, price change or not (Stephen 2026-10-15: "Canon fills them").
  #    Planned again here, after a-c, so it starts from the page as it now stands on disk.
  my $OG = option_guide_plan($repo, $tabs);
  die "options guide: " . join("\n  ", @{ $OG->{problems} }) . "\n" if @{ $OG->{problems} };
  if (@{ $OG->{changes} }) {
    $guide_changes = @{ $OG->{changes} };
    printf "  %s: %d typed price(s) re-derived from the workbook\n", OPTION_GUIDE, $guide_changes;
    printf "    %-64s %s -> %s\n", $_->{line}, $_->{have}, $_->{want} for @{ $OG->{changes} };
    save("$repo/" . OPTION_GUIDE, $OG->{text}, $OG->{eol}, OPTION_GUIDE);
  } else { printf "  %s: all %d priced lines match the workbook\n", OPTION_GUIDE, $OG->{lines} }
}

# ------------------------------------------------- 3. SPECS: configurator std ----
print "\nSPECS\n";
{
  my $p = "$repo/build-and-price/index.html";
  my ($t, $eol) = slurp_text($p);
  my @lines = split /\n/, $t, -1;
  my @at = grep { $lines[$_] =~ /^\s*const MODELS = / } 0 .. $#lines;
  die "const MODELS: expected 1 line, found " . scalar(@at) . "\n" unless @at == 1;
  my $line = $lines[$at[0]];
  my $json = JSON::PP->new->decode(($line =~ s/^\s*const MODELS = //r) =~ s/;\s*$//r);
  my @ids = map { $_->{id} } @$json;
  my @bad = grep { !$C->{by_id}{$_} } @ids;
  die "configurator models not in LINEUP: " . join(',', @bad) . " - the lineup is the canon's, fix LINEUP first\n" if @bad;
  my @missing = grep { !$C->{std}{$_} } @ids;
  die "canon has no STD FEATURES rows for: " . join(',', @missing) . "\n" if @missing;
  my $spans = models_std_spans($line, \@ids);
  my $new = ''; my $cur = 0; my $n = 0;
  for my $sp (@$spans) {
    my $want = render_std_json($C->{std}{$sp->{id}});
    my $have = substr($line, $sp->{start}, $sp->{len});
    $n++ if $want ne $have;
    $new .= substr($line, $cur, $sp->{start} - $cur) . $want;
    $cur = $sp->{start} + $sp->{len};
  }
  $new .= substr($line, $cur);
  printf "configurator: %d of %d std arrays differ from the canon\n", $n, scalar @ids;
  $content_changes += $n;
  $lines[$at[0]] = $new;
  save($p, join("\n", @lines), $eol, 'build-and-price/index.html');
  unless ($dry) { run_perl('gen_std_data.pl', "$build/gen_std_data.pl") } else { print "  (dry run: gen_std_data.pl not run)\n" }
}

# ---------------------------------------------------------- SPECS: model pages ----
for my $m (@{ $C->{lineup} }) {
  my $id = $m->{model_id}; my $slug = $m->{page_slug};
  my $p = "$repo/models/$slug/index.html";
  die "model '$id': page $p missing\n" unless -f $p;
  my ($t, $eol) = slurp_text($p);
  my $orig = $t;
  my $d = $C->{desc}{$id} || {};

  # a. standard features grid
  my $grid = render_stdgrid($C->{std}{$id} || die "model '$id': no STD FEATURES rows\n");
  if ($t =~ /^([ \t]*)<!-- STD:\Q$slug\E -->\n/m) {
    my $cnt = () = $t =~ /<!-- STD:\Q$slug\E -->/g; die "models/$slug: $cnt STD markers\n" unless $cnt == 1;
    $t =~ s/^([ \t]*)<!-- STD:\Q$slug\E -->\n(.*?)\n[ \t]*<!-- \/STD -->$/$1 . "<!-- STD:$slug -->\n$1$grid\n$1<!-- \/STD -->"/mse
      or die "models/$slug: STD markers found but the block did not match\n";
    $content_changes++ if $t ne $orig;
  } else {
    my @hits = $t =~ /^([ \t]*)<div class="stdgrid">.*<\/div>$/mg;
    die "models/$slug: stdgrid line count " . scalar(@hits) . " (need exactly 1 to add markers)\n" unless @hits == 1;
    my ($have) = $t =~ /^[ \t]*(<div class="stdgrid">.*<\/div>)$/m;
    $content_changes++ if $have ne $grid;
    $marker_adds++;
    $t =~ s/^([ \t]*)<div class="stdgrid">.*<\/div>$/$1 . "<!-- STD:$slug -->\n$1$grid\n$1<!-- \/STD -->"/me;
  }

  # b. SPECS block
  if (my $s = $C->{specs}{$id}) {
    my $blk = render_specs_block($slug, $s, $d);
    my $cnt = () = $t =~ /<!-- SPECS:\Q$slug\E -->/g; die "models/$slug: $cnt SPECS blocks (need exactly 1)\n" unless $cnt == 1;
    my ($have) = $t =~ /^([ \t]*<!-- SPECS:\Q$slug\E -->.*?<!-- \/SPECS -->)/ms;
    $content_changes++ if $have ne $blk;
    $t =~ s/^[ \t]*<!-- SPECS:\Q$slug\E -->.*?<!-- \/SPECS -->/$blk/ms;
  } else { print "  $id: no SPECS rows in canon - block left alone\n" }

  # c. tagline + intro (DESC markers)
  for my $f (['tagline', 'tagline', \&tagline_html], ['intro', 'page_intro', \&intro_html]) {
    my ($mk, $field, $fn) = @$f;
    next unless defined $d->{$field} && length $d->{$field};
    my $html = $fn->($d->{$field});
    if ($t =~ /<!-- DESC:\Q$slug\E:$mk -->/) {
      my $cnt = () = $t =~ /<!-- DESC:\Q$slug\E:$mk -->/g; die "models/$slug: $cnt DESC:$mk markers\n" unless $cnt == 1;
      my ($have) = $t =~ /<!-- DESC:\Q$slug\E:$mk -->\n?[ \t]*(.*?)\n?[ \t]*<!-- \/DESC -->/s;
      $content_changes++ if $have ne $html;
      if ($mk eq 'tagline') { $t =~ s/<!-- DESC:\Q$slug\E:tagline -->.*?<!-- \/DESC -->/<!-- DESC:$slug:tagline -->$html<!-- \/DESC -->/s }
      else { $t =~ s/^([ \t]*)<!-- DESC:\Q$slug\E:intro -->\n.*?\n[ \t]*<!-- \/DESC -->$/$1 . "<!-- DESC:$slug:intro -->\n$1$html\n$1<!-- \/DESC -->"/mse }
    } elsif ($mk eq 'tagline') {
      my @hits = $t =~ /(<div class="tag">.*?<\/div>)/g;
      die "models/$slug: tagline count " . scalar(@hits) . " (need exactly 1 to add markers)\n" unless @hits == 1;
      $content_changes++ if $hits[0] ne $html; $marker_adds++;
      $t =~ s/<div class="tag">.*?<\/div>/<!-- DESC:$slug:tagline -->$html<!-- \/DESC -->/;
    } else {
      my @hits = $t =~ /<\/figure>\n([ \t]*)(<p style="font-size:16px; line-height:1.7;">.*?<\/p>)$/mg;
      die "models/$slug: intro paragraph count " . (@hits / 2) . " (need exactly 1 to add markers)\n" unless @hits == 2;
      $content_changes++ if $hits[1] ne $html; $marker_adds++;
      $t =~ s/<\/figure>\n([ \t]*)<p style="font-size:16px; line-height:1.7;">.*?<\/p>$/"<\/figure>\n$1<!-- DESC:$slug:intro -->\n$1$html\n$1<!-- \/DESC -->"/me;
    }
  }

  # d. the price note under "2026 Base Pricing" (PRICE-NOTE markers) - from the ENGINES base-engine flag, never typed.
  #    Only the lede is inside the markers; the fold's "from $" and its price table are not touched by this step.
  if ($N) {
    my $html = price_note_html($N->{$id});
    if ($t =~ /<!-- PRICE-NOTE:\Q$slug\E -->/) {
      my $cnt = () = $t =~ /<!-- PRICE-NOTE:\Q$slug\E -->/g; die "models/$slug: $cnt PRICE-NOTE markers\n" unless $cnt == 1;
      my ($have) = $t =~ /<!-- PRICE-NOTE:\Q$slug\E -->(.*?)<!-- \/PRICE-NOTE -->/s;
      if ($have ne $html) { $note_changes++; push @note_moved, $id }
      $t =~ s/<!-- PRICE-NOTE:\Q$slug\E -->.*?<!-- \/PRICE-NOTE -->/<!-- PRICE-NOTE:$slug -->$html<!-- \/PRICE-NOTE -->/s;
    } else {
      my @hits = $t =~ /$WBSpecCanon::PRICE_NOTE_BARE/g;   # (prefix, lede) pairs
      die "models/$slug: 2026 Base Pricing lede count " . (@hits / 2) . " (need exactly 1 to add markers)\n" unless @hits == 2;
      if ($hits[1] ne $html) { $note_changes++; push @note_moved, $id }
      $marker_adds++;
      $t =~ s/$WBSpecCanon::PRICE_NOTE_BARE/$1<!-- PRICE-NOTE:$slug -->$html<!-- \/PRICE-NOTE -->/;
    }
  }

  # e. the "2026 Base Pricing" fold - its "from $" and the per-configuration base-hull tables (PRICES markers) - from the
  #    BOATS tab and this model's LINEUP name, never typed (2026-11-03; static until then, so the 10-21 and 10-27 hull
  #    price moves left ten pages quoting the old number). The lede between the two blocks is step d's, not touched here.
  if ($BOATS) {
    my $rows = fold_rows($id, $BOATS);
    die "models/$slug: the BOATS tab has no BASE HULL row for '$id' - its 2026 Base Pricing fold cannot be written\n" unless @$rows;
    my ($fs, $ts) = fold_spans($t, $slug);
    my ($want_from, $want_tables) = render_pricing_fold($m->{model_name}, $rows, $ts->{indent});
    if ($fs->{have} ne $want_from || $ts->{have} ne $want_tables) {
      my $what = fold_change_text($ts->{have}, $fs->{have}, $rows, $want_from);
      $fold_changes++; push @fold_moved, "$m->{model_name}: $what";
      print "  models/$slug: 2026 Base Pricing fold re-derived from BOATS - $what\n";
    }
    $marker_adds++ unless $fs->{marked} && $ts->{marked};
    die "models/$slug: the fold's from-span does not sit before its tables\n" unless $fs->{s} + $fs->{len} <= $ts->{s};
    my $ind = $ts->{indent};
    substr($t, $ts->{s}, $ts->{len}) = "$ind<!-- PRICES:$slug:tables -->\n$ind$want_tables\n$ind<!-- /PRICES -->";   # the later block first, so the earlier offsets hold
    substr($t, $fs->{s}, $fs->{len}) = "<!-- PRICES:$slug:from -->$want_from<!-- /PRICES -->";
  }

  # f. the "2026 Package Pricing" fold, directly under the Base Pricing fold (PACKAGES markers, the whole fold) - from the
  #    PACKAGES tab, never typed (Stephen's ruling 2026-11-04). Runs after e, so it finds the Base Pricing fold's markers.
  if ($PACKAGES) {
    $t = package_fold_into($t, $m, \$pkg_changes, \@pkg_moved, \$marker_adds);
  }
  save($p, $t, $eol, "models/$slug/index.html");
}

# ------------------------------------------------------------ SPECS: SPEC_DATA.js ----
{
  my $p = "$repo/tools/SPEC_DATA.js";
  my $want = render_spec_data_js($C);
  my ($have, $eol) = -f $p ? slurp_text($p) : ('', "\n");
  if ($have ne $want) { print "tools/SPEC_DATA.js: regenerated from SPECS (differs from the file on disk)\n"; $content_changes++ } else { print "tools/SPEC_DATA.js: unchanged\n" }
  if ($dry) { $changed_files++ if $have ne $want } else { write_text($p, $want, $eol) if $have ne $want }
}

printf "\nsummary: %d price change(s), %d spec content change(s), %d price note(s) %s%s, %d model-page pricing fold(s) %s, %d package fold(s) %s, %d marker set(s) %s, %d website file(s) %s\n",
  $price_changes, $content_changes, $note_changes, ($dry ? 'would change' : 'changed'), (@note_moved ? ' (' . join(', ', @note_moved) . ')' : ''),
  $fold_changes, ($dry ? 'would change' : 'changed'), $pkg_changes, ($dry ? 'would change' : 'changed'),
  $marker_adds, ($dry ? 'would be added' : 'added'), $changed_files, ($dry ? 'would change' : 'written');

# ------------------------------------------------- 4. stamp + BOTH checks ----
my $vrows = [];
unless ($dry) {
  print "\nstamp_assets.pl:\n";
  run_perl('stamp_assets.pl', "$build/stamp_assets.pl", $repo);
  print "\nCHECKS (before anything outside the website is written):\n";
  my @v = ($^X, "$build/verify_spec_canon.pl", '--repo', $repo, '--quiet', '--pipeline', $pipeline, ($mode eq 'xlsx' ? ('--xlsx', $xlsx) : ('--canon', $canon_dir)),
           (defined $sales_tools ? ('--sales-tools', $sales_tools) : ()));
  my $spec_fail = system(@v) ? 1 : 0;
  my $price_fail = 0;
  if ($mode eq 'xlsx') {
    ($vrows) = verify_pricing(repo => $repo, tabs => $tabs, pkg_pipeline => $pipeline);   # pkg_pipeline: the package fold's lists only (pipeline would also check the add-ons, written later in 6b)
    printf "  %-40s %-4s %s\n", @$_ for @$vrows;
    $price_fail = grep { $_->[1] eq 'FAIL' } @$vrows;
  }
  if ($spec_fail || $price_fail) {
    my @changed = git_lines('diff', '--name-only');
    git_lines('checkout', '--', '.') if @changed;
    die "\nVERIFY FAILED - " . ($spec_fail ? 'specs' : '') . ($spec_fail && $price_fail ? ' and ' : '') . ($price_fail ? 'prices' : '')
      . " not in step after writing. Every website file was put back (" . scalar(@changed) . " restored); nothing else was written.\n";
  }
}

# ------------------------------------------------- 5. outside the website ----
sub put_atomic {                     # bytes -> path, via a temp name in the same folder; returns 1 when written
  my ($path, $bytes, $what) = @_;
  if (-f $path && slurp_bytes($path) eq $bytes) { printf "  %-28s unchanged\n", $what; return 0 }
  if ($dry) { printf "  %-28s would write\n", $what; return 1 }
  my $tmp = "$path.tmp-$$";
  open my $fh, '>:raw', $tmp or die "cannot write $tmp: $!\n"; print $fh $bytes; close $fh or die "cannot close $tmp: $!\n";
  unless (rename $tmp, $path) { my $e = $!; unlink $tmp; die "cannot replace $path: $e\n" }
  printf "  %-28s written\n", $what;
  return 1;
}
print "\nOUTSIDE THE WEBSITE\n";
my %old_mirror;                      # the mirrors as they were before this run: the QuickBooks list and the downstream triggers diff against them
for my $t ((CANON_TABS), (PRICE_TABS)) { my $p = "$canon_dir/$t.csv"; $old_mirror{$t} = -f $p ? slurp_bytes($p) : '' }
# 2026-10-21 pm: rows added or removed since the last run (the tab writer's -RowChanges carries them now), for the CHANGE
# LOG, which until now opened an entry only for price and spec changes and so stayed silent on a retired or added option.
# The previous mirrors are parsed with csv_grid() and keyed exactly as the workbook is (canon_from_tabs), so an added row is
# a key the last run never saw and a removed row is a key it had.
my ($rows_changed, %row_diff) = (0);
my @wording_rows;                   # PRICE SHEET WORDING rows added, removed or reworded since the last run (2026-12-16; CHANGE LOG)
if ($mode eq 'xlsx') {
  my %oldgrid; for my $t (PRICE_TABS) { $oldgrid{$t} = csv_grid($old_mirror{$t}) if length $old_mirror{$t} }
  if (keys %oldgrid == scalar(my @pt = PRICE_TABS)) {
    my $OLD = eval { canon_from_tabs(\%oldgrid) }; my $NEW = $OLD ? eval { canon_from_tabs($tabs) } : undef;
    if ($OLD && $NEW) {
      for my $t (qw(BOATS ENGINES OPTIONS TRAILERS)) {
        my @add = sort grep { !exists $OLD->{$t}{$_} } keys %{ $NEW->{$t} };
        my @rem = sort grep { !exists $NEW->{$t}{$_} } keys %{ $OLD->{$t} };
        next unless @add || @rem;
        $row_diff{$t} = { add => \@add, rem => \@rem }; $rows_changed += @add + @rem;
        printf "  rows in %-8s since the last run: %d added, %d removed\n", $t, scalar @add, scalar @rem;
      }
      my %ow = map { ($_->{item} => $_->{description_or_note}) } @{ $OLD->{WORDING} || [] };
      my %nw = map { ($_->{item} => $_->{description_or_note}) } @{ $NEW->{WORDING} || [] };
      push @wording_rows, map { exists $ow{$_} ? "'$_' '$ow{$_}' -> '$nw{$_}'" : "'$_' -> '$nw{$_}' (added)" } grep { !exists $ow{$_} || $ow{$_} ne $nw{$_} } map { $_->{item} } @{ $NEW->{WORDING} || [] };
      push @wording_rows, map { "'$_' (removed)" } grep { !exists $nw{$_} } map { $_->{item} } @{ $OLD->{WORDING} || [] };
      printf "  price sheet wording rows since the last run: %d added, removed or reworded\n", scalar @wording_rows if @wording_rows;
    } else { print "  rows since the last run: not compared (" . ($@ || 'the previous mirrors could not be keyed') . ")\n" }
  } else { print "  rows since the last run: not compared (a previous mirror is missing)\n" }
}
# 2026-11-05 (Tyler's ask, Stephen's go): Tyler's SPECS-STANDARD FEATURES PDFs print the SPECS, STD FEATURES and LINEUP
# tabs. Compare those three tabs as the last run left them (the mirrors) with the workbook now, and owe Tyler one line per
# lineup model whose printed facts moved - from the canon's own change list, never from the PDF text (the audit row's
# substring check missed Rogue 16 ft Transom Gauge). Prices, packages, engines, options, trailers and DESCRIPTIONS do not
# reach those PDFs and owe nothing. The lines start "Tyler's SPECS-STANDARD FEATURES PDFs: " - /canon-sync looks for that.
if ($mode eq 'xlsx') {
  my @need = WBSpecCanon::SPEC_PDF_TABS();
  if (my @gone = grep { !length $old_mirror{$_} } @need) {
    print "  Tyler's spec PDFs: not compared (no previous mirror for " . join(', ', @gone) . ")\n";
    push @owed, "Tyler's SPECS-STANDARD FEATURES PDFs: could not tell what moved (no previous " . join(' / ', @gone) . ' mirror) - check them by hand' if $content_changes;
  } else {
    my @pdf = WBSpecCanon::spec_pdf_owed({ map { $_ => Encode::decode('UTF-8', $old_mirror{$_}) } @need }, { map { $_ => $texts{$_} } @need });
    printf "  Tyler's spec PDFs: %s\n", (@pdf ? scalar(@pdf) . ' model(s) moved - see OWED' : 'nothing they print moved');
    push @owed, "Tyler's SPECS-STANDARD FEATURES PDFs: $_" for @pdf;
  }
}
if ($mode eq 'xlsx') {
  for my $t (CANON_TABS) { next unless defined $texts{$t}; put_atomic("$canon_dir/$t.csv", encode('UTF-8', $texts{$t}), "CSV MIRRORS/$t.csv") }
  for my $t (PRICE_TABS) { my $p = "$canon_dir/$t.csv"; put_atomic($p, mirror_bytes($tabs->{$t}, $t, (-f $p ? slurp_bytes($p) : undef)), "CSV MIRRORS/$t.csv") }
}
my @t = gmtime(time);
my $now = sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ', $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0]);
my $commit = 'unknown';
{ my $c = `git -C "$repo" rev-parse HEAD 2>&1`; $commit = $1 if defined $c && $c =~ /^([0-9a-f]{40})/ }
my $pricing;                         # the pointer WB CANON DATA.json carries to the SOC file
if ($mode eq 'xlsx') {
  my $b = soc_blobs($repo);
  my %cnt = (boats => 0, engines => 0, options => 0, trailers => 0);
  my $PC = canon_from_tabs($tabs);
  $cnt{boats} = keys %{ $PC->{BOATS} }; $cnt{engines} = keys %{ $PC->{ENGINES} }; $cnt{options} = keys %{ $PC->{OPTIONS} };
  $cnt{trailers} = grep { /^T\|/ } keys %{ $PC->{TRAILERS} };
  my $verified = { against_canon_rows => JSON::PP::true, %cnt, verifier => "WBPriceCanon::verify_pricing via gen_from_canon.pl $VERSION" };
  my %sha = map { $_ => sha256_hex($b->{$_}) } keys %$b;
  my $prev = -f $soc_out ? eval { JSON::PP->new->utf8->decode(slurp_bytes($soc_out)) } : undef;
  my $same = $prev && !grep { ($prev->{soc_sha256}{$_} // '') ne $sha{$_} } keys %sha;
  my $when = ($same && $prev->{generated_utc}) ? $prev->{generated_utc} : $now;   # "prices as of" = when they last changed
  my $meta = { generated_utc => $when, generator => "gen_from_canon.pl $VERSION", workbook_sha256 => sha256_hex(slurp_bytes($xlsx)),
               repo_commit => $commit, verified => $verified };
  if ($same) { $meta->{$_} = $prev->{$_} for grep { defined $prev->{$_} } qw(workbook_sha256 repo_commit generator) }   # nothing to tell the sales floor: keep the file byte-for-byte
  put_atomic($soc_out, soc_file_bytes($b, $meta), 'WB CANON SOC.json');
  $pricing = { soc_file => 'WB CANON SOC.json', soc_sha256 => \%sha, verified => $verified, prices_as_of => $when };
}
{
  my %sha;
  for my $t (CANON_TABS) {
    if ($mode eq 'xlsx' && defined $texts{$t}) { $sha{"$t.csv"} = sha256_hex(encode('UTF-8', $texts{$t})) }
    elsif (-f "$canon_dir/$t.csv")             { $sha{"$t.csv"} = sha256_hex(slurp_bytes("$canon_dir/$t.csv")) }
  }
  my %std; my %specs; my %desc;
  for my $m (@{ $C->{lineup} }) {
    my $id = $m->{model_id};
    $std{$id} = [ map { { h => $_->{h}, items => [ map { my %e = (t => $_->{t}); $e{tag} = $_->{tag} if defined $_->{tag} && length $_->{tag}; \%e } @{ $_->{items} } ] } } @{ $C->{std}{$id} || [] } ];
    if (my $s = $C->{specs}{$id}) {
      for my $cat (@{ $s->{categories} }) { for my $row (@{ $cat->{rows} }) { for my $i (0 .. $#{ $s->{lengths} }) {
        my $c = $row->{cells}[$i]; my %e = (category => $cat->{name}, layout => $row->{layout});
        if ($row->{layout} eq 'list') { $e{values} = [ map { { note => $_->[0], value => $_->[1] } } @$c ] }
        elsif (ref $c)                { $e{value} = $c->{v}; $e{note} = $c->{badge} }
        else                          { $e{value} = $c; $e{note} = '' }
        $specs{$id}{ $s->{lengths}[$i] }{ $row->{label} } = \%e;
      } } }
    }
    my $d = $C->{desc}{$id} || {};
    $desc{$id} = { tagline => ($d->{tagline} // ''), intro => ($d->{page_intro} // ''),
                   map { $_ => $d->{$_} } grep { $_ ne 'tagline' && $_ ne 'page_intro' } sort keys %$d };
  }
  my $J = JSON::PP->new->canonical(1)->indent(1)->indent_length(2)->space_after(1);
  my $data = {
    generator     => "gen_from_canon.pl $VERSION",
    source        => { mode => $mode, workbook_or_folder => ($mode eq 'xlsx' ? $xlsx : $canon_dir), repo_commit => $commit, sha256 => \%sha },
    lineup        => [ map { my %r = %$_; \%r } @{ $C->{lineup} } ],
    std_features  => \%std,
    specs         => \%specs,
    descriptions  => \%desc,
    pricing       => $pricing,
  };
  # rewritten only when something other than the timestamp and commit changed
  my $prev = -f $out ? eval { JSON::PP->new->utf8->decode(slurp_bytes($out)) } : undef;
  if ($prev) { delete $prev->{generated_utc}; $prev->{source}{repo_commit} = $commit }
  my $same = $prev && $J->encode($prev) eq $J->encode($data);
  $data->{generated_utc} = $now;
  my $json = $J->encode($data); $json .= "\n" unless $json =~ /\n$/;
  if ($same) { printf "  %-28s unchanged\n", 'WB CANON DATA.json' } else { put_atomic($out, encode('UTF-8', $json), 'WB CANON DATA.json') }
}

# ------------------------------------------------- the full check, again ----
unless ($dry) {
  if ($mode eq 'xlsx') {
    print "\nFULL PRICE CHECK (mirrors and the Sales Order Creator file included):\n";
    my ($rows) = verify_pricing(repo => $repo, tabs => $tabs, mirrors => $canon_dir, soc_file => $soc_out, pkg_pipeline => $pipeline);
    printf "  %-40s %-4s %s\n", @$_ for @$rows;
    my $f = grep { $_->[1] eq 'FAIL' } @$rows;
    die "\nFULL CHECK FAILED after writing - the website files are in place and proven, but a file outside it is not. Read the table above.\n" if $f;
  }
  my @changed = git_lines('diff', '--name-only');
  print "\nwebsite files changed (commit them; Stephen or Tyler pushes):\n", (@changed ? map { "  $_\n" } @changed : "  none\n");
}

# ------------------------------------------------------------ 6. downstream ----
# Everything else canon reaches outside the website. Each step runs when what it reads changed,
# from wherever this run can reach it; what it cannot reach is OWED, naming the machine.
my $odroot     = dirname(dirname($sqh));         # OneDrive - Wooldridge Boats Inc (the library sits one level in)
$pipeline  = "$sqh/60 SALES AND DEALERS/PRICE SHEETS/_PIPELINE" unless defined $pipeline;
$qb_import = "$odroot/Desktop/QB IMPORT" unless defined $qb_import;
my $is_win = ($^O =~ /^(MSWin32|cygwin|msys)$/);
my @done;
# 2026-12-08 (Stephen's ruling): the internal tools move into the Build Hub, one folder each under BUILD HUB/BUILD MASTERS/TOOLS with
# the page named index.html, served behind the Hub sign-in. Only Stephen's side writes into the Hub's folder: the machine that holds
# the Hub's git repository (the P3). BUILD HUB/.git is a one-line pointer OneDrive carries to every machine; the folder it names exists
# only where the repository lives. Anywhere else (Tyler's Mac, STEPHEN-11) a tool whose home is the Hub is not written, and ONE owed
# line names them. On the Hub's machine steps d-f rebuild every run and write only what differs, so the next P3 run catches up.
# The appraiser and the prop selector switch one at a time: their home is the Hub once their old SQUIRREL HOLE folder holds
# "MOVED TO THE BUILD HUB.txt" (the cutover writes it, a rollback takes it away), which every machine can see.
my $hub   = dirname($sqh) . '/BUILD HUB';
my $tools = "$hub/BUILD MASTERS/TOOLS";
my ($hub_owner, $hub_why) = (0, "no Build Hub library beside SQUIRREL HOLE here ($hub)");
if (-f "$hub/.git") {
  my ($gd) = slurp_bytes("$hub/.git") =~ /^gitdir:\s*(.+?)\s*$/m;
  if (defined $gd && -d $gd && -d $tools) { ($hub_owner, $hub_why) = (1, '') }
  else { $hub_why = 'this machine does not hold the Build Hub repository' . (defined $gd ? " ($gd)" : '') . (-d $tools ? '' : ", or $tools is missing") }
}
my @hub_owed;                        # tools whose home is the Hub that this machine may not write
my $moved = sub { my ($old) = @_; return -f "$old/MOVED TO THE BUILD HUB.txt" };
my ($packages_changed, $addons_changed, $labels_changed) = (0, 0, 0);
my $mirror_changed = sub { my ($t) = @_; my $p = "$canon_dir/$t.csv"; return (-f $p ? slurp_bytes($p) : '') ne ($old_mirror{$t} // '') };
# cygpath is called by its full path beside this perl, never by bare name: Stephen's PowerShell has no Git on PATH,
# and the bare call returned '' so the PACKAGES write and the census both got an empty -File (2026-10-21).
sub winpath {
  my ($p) = @_; return $p unless $^O eq 'cygwin' || $^O eq 'msys';
  # 2026-10-21 pm: $^X is a bare "perl" when Git Bash finds perl on PATH, so dirname gives "." and "./cygpath" does not
  # exist; fall back to cygpath on PATH (it is beside perl in Git's usr/bin). The full-path form stays for PowerShell runs.
  my $cp = dirname($^X) . '/cygpath';
  $cp = 'cygpath' if dirname($^X) eq '.' || !(-e $cp || -e "$cp.exe");
  open(my $fh, '-|', $cp, '-w', $p) or die "cannot run $cp: $!\n";
  my $w = <$fh>; close $fh; $w = '' unless defined $w; chomp $w; $w =~ s/\r$//;
  die "cygpath gave no Windows path for $p\n" unless length $w;
  return $w;
}
sub csv_grid {                       # RFC 4180 bytes (UTF-8, BOM allowed, CRLF or LF) -> grid (array of arrays), header first
  my ($bytes) = @_;
  my $txt = Encode::decode('UTF-8', $bytes); $txt =~ s/^\x{FEFF}//; $txt =~ s/\r\n?/\n/g;
  my (@rows, @f) = (); my ($cur, $inq) = ('', 0); my @ch = split //, $txt;
  for (my $i = 0; $i < @ch; $i++) {
    my $c = $ch[$i];
    if ($inq) { if ($c eq '"') { if ($i + 1 < @ch && $ch[$i + 1] eq '"') { $cur .= '"'; $i++ } else { $inq = 0 } } else { $cur .= $c } }
    elsif ($c eq '"') { $inq = 1 }
    elsif ($c eq ',') { push @f, $cur; $cur = '' }
    elsif ($c eq "\n") { push @f, $cur; $cur = ''; push @rows, [@f]; @f = () }
    else { $cur .= $c }
  }
  if (length($cur) || @f) { push @f, $cur; push @rows, [@f] }
  return \@rows;
}
sub same_but_stamps {                # generated pages carry a build time; compare without it
  my ($a, $b) = @_;
  for ($a, $b) { s/\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}(?::\d{2})?//g; s/^.*"canon_engines_file".*$//mg }
  return $a eq $b;
}
sub in_dir { my ($d, $code) = @_; my $here = Cwd::getcwd(); chdir $d or die "cannot enter $d: $!\n"; my @r = eval { $code->() }; my $e = $@; chdir $here; die $e if $e; return @r }
require File::Temp;
my $tmpd = File::Temp::tempdir('canon-XXXXXX', TMPDIR => 1, CLEANUP => 1);

if ($mode eq 'xlsx' && !$dry) {
  print "\nDOWNSTREAM\n";
  # a. PACKAGES - regenerated from the package recipes against the live catalogue (CANON\_build\gen_packages_csv.pl)
  my $gp = "$canon_root/_build/gen_packages_csv.pl";
  if (-f $gp && -f "$pipeline/package-recipes.json") {
    my $csv = "$tmpd/PACKAGES.csv";
    run_perl('gen_packages_csv.pl', $gp, $repo, "$pipeline/package-recipes.json", $pipeline, $csv);
    my $want = slurp_bytes($csv);
    if ($want eq slurp_bytes("$canon_dir/PACKAGES.csv")) { printf "  %-28s in step with the recipes\n", 'PACKAGES tab' }
    elsif ($is_win && -f "$canon_root/_build/write_tab_from_csv.ps1") {
      my $r = system('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', winpath("$canon_root/_build/write_tab_from_csv.ps1"),
        '-Workbook', winpath($xlsx), '-Tab', 'PACKAGES', '-NewCsv', winpath($csv), '-Mirror', winpath("$canon_dir/PACKAGES.csv"),
        '-NumericCols', 'tier1_ready_to_run_usd,tier2_outfitted_usd,tier3_fully_loaded_usd',
        '-KeyCols', 'model_id,row_type,configuration_length,power_option_or_add', '-Apply');
      if ($r) { push @owed, 'PACKAGES tab: the workbook write stopped (its message is above) - close the workbook in Excel and run the command again on the P3' }
      else {
        $tabs = read_xlsx_tabs($xlsx, { dates => 1 });
        my $b = mirror_bytes($tabs->{PACKAGES}, 'PACKAGES', slurp_bytes("$canon_dir/PACKAGES.csv"));
        die "PACKAGES: the workbook tab does not re-read as the regenerated CSV after the write\n" unless $b eq $want;
        put_atomic("$canon_dir/PACKAGES.csv", $b, 'CSV MIRRORS/PACKAGES.csv');
        $packages_changed = 1; push @done, 'PACKAGES tab and its mirror regenerated from the recipes (Excel write proved)';
        # the model pages' 2026 Package Pricing fold follows the rewritten tab in the same run (2026-11-04), then is
        # checked on its own at once; the FINAL CHECK below checks it again with everything else
        $PACKAGES = WBPriceCanon::rows_of($tabs->{PACKAGES}, 'PACKAGES');
        my $before = $pkg_changes;
        for my $m (@{ $C->{lineup} }) {
          my $pp = "$repo/models/$m->{page_slug}/index.html";
          my ($pt, $peol) = slurp_text($pp);
          save($pp, package_fold_into($pt, $m, \$pkg_changes, \@pkg_moved, \$marker_adds), $peol, "models/$m->{page_slug}/index.html");
        }
        my $pc = check_package_folds($repo, $C->{lineup}, $PACKAGES, $BOATS, $PKG_LEGENDS //= WBPriceCanon::package_legends($repo, $pipeline));
        die "PACKAGES: the model pages' 2026 Package Pricing fold does not match the rewritten tab ($pc->{first}) - the pages are written"
          . " but not committed: git checkout the models/ folder to undo, and read the message\n" if $pc->{mismatches};
        push @done, ($pkg_changes - $before) . ' model page(s) re-derived from the rewritten PACKAGES tab (2026 Package Pricing fold) - commit them'
          if $pkg_changes > $before;
      }
    } else { push @owed, 'PACKAGES tab: package prices moved - run the command on the P3 (the workbook tab is written through Excel)' }
  } else { push @owed, 'PACKAGES tab: PRICE SHEETS/_PIPELINE or CANON/_build not reachable from here' }

  # b. the trailer shop add-ons the price sheets print (_PIPELINE/trailer-addons-blessed.json <- SHOP ADD-ON rows)
  my $bj = "$pipeline/trailer-addons-blessed.json";
  if (-f $bj) {
    my $raw = slurp_bytes($bj); my $txt = Encode::decode('UTF-8', $raw);
    my ($root) = WBPriceCanon::jparse($txt, 0);
    my %c = map { $_->{item} => $_ } @{ canon_from_tabs($tabs)->{ADDONS} };
    my (@sp, %seen, @odd);
    for my $it (@{ $root->{h}{items}{a} }) {
      my $dn = $it->{h}{d}; my $d = JSON::PP->new->allow_nonref->decode(substr($txt, $dn->{s}, $dn->{e} - $dn->{s} + 1)); $seen{$d} = 1;
      my $cr = $c{$d} or do { push @odd, "$d is in the price-sheet add-ons but not in the TRAILERS tab"; next };
      my $pn = $it->{h}{p};
      push @sp, [$pn->{s}, $pn->{e} - $pn->{s} + 1, fmt_price($cr->{item_retail_usd_markup_baked})] unless WBPriceCanon::numeq($pn->{v}, $cr->{item_retail_usd_markup_baked});
    }
    push @odd, map { "$_ is a SHOP ADD-ON row but not in the price-sheet add-ons" } grep { !$seen{$_} } sort keys %c;
    push @owed, map { "trailer add-ons (not wired yet): $_" } @odd;
    if (@sp) { put_atomic($bj, Encode::encode('UTF-8', apply_splices($txt, \@sp)), 'trailer-addons-blessed.json'); $addons_changed = 1; push @done, scalar(@sp) . ' trailer shop add-on price(s) into the price sheets\' add-ons' }
    else { printf "  %-28s in step with SHOP ADD-ON rows\n", 'trailer add-ons' }
  } else { push @owed, 'trailer shop add-ons: PRICE SHEETS/_PIPELINE not reachable from here' }

  # b2. the price sheets' printed wording for EZ Loader items (_PIPELINE/trailer-addon-labels.json <- PRICE SHEET WORDING rows,
  #     2026-12-16). The file is written whole from canon, in the tab's row order; the sheets are rebuilt only when a wording moved.
  if (defined $WORDING->{file}) {
    if ($WORDING->{not_in_canon}) { push @owed, "price sheet wording: the TRAILERS tab has no PRICE SHEET WORDING rows yet, so " . WBPriceCanon::WORDING_FILE . " ($WORDING->{not_in_canon} wordings) was left as it is - add the rows to the workbook" }
    elsif ($WORDING->{bytes_differ}) {
      put_atomic($WORDING->{file}, $WORDING->{want}, WBPriceCanon::WORDING_FILE);
      if ($WORDING->{labels_differ}) { $labels_changed = 1; push @done, scalar(@{ $WORDING->{diffs} }) . ' price sheet wording change(s) into ' . WBPriceCanon::WORDING_FILE . ': ' . join('; ', @{ $WORDING->{diffs} }) }
      else { push @done, WBPriceCanon::WORDING_FILE . ' rewritten from the PRICE SHEET WORDING rows (comment or layout only; the ' . scalar(@{ $WORDING->{pairs} }) . ' wordings were already the same)' }
    } else { printf "  %-28s in step with PRICE SHEET WORDING rows\n", 'price sheet wording' }
  } else { push @owed, 'price sheet wording: PRICE SHEETS/_PIPELINE not reachable from here' }

  # c. the branded price sheets (library PRICE SHEETS tree, every format) + Tyler's SALES TOOLS PDFs.
  #    All 19 sets are rebuilt and verified; a set whose only change is the printed date is then left as it was
  #    (WBPriceCanon::keep_unchanged_sheets - Tyler's rule, adopted by Stephen 2026-10-19), the changed ones are
  #    placed with the old ones archived, and SALES TOOLS/PRICE SHEETS (found once, the "sales:" line) is brought into
  #    step. SALES TOOLS not found: the sheets are still placed and its copy is OWED; the run carries on.
  my $need = $price_changes || $content_changes || $packages_changed || $addons_changed || $labels_changed || $rows_changed || $sheets eq q(force);   # 2026-10-27: removed rows change a sheet too; force = rebuild regardless
  if (!$need) { printf "  %-28s no price, package or standard feature moved - not regenerated\n", 'branded price sheets' }
  elsif ($sheets eq 'skip') { push @owed, 'branded price sheets + SALES TOOLS publish (skipped by --sheets skip)' }
  elsif (!-d $pipeline) { push @owed, 'branded price sheets + SALES TOOLS publish: PRICE SHEETS/_PIPELINE not reachable (P3, or a Mac that syncs it)' }
  elsif ((in_dir($pipeline, sub { system($^X, 'WBFonts.pm') }))[0]) { push @owed, 'branded price sheets + SALES TOOLS publish: Rockwell is not installed here (P3, or a Mac with Rockwell in Font Book)' }
  else {
    my $o = "$tmpd/sheets"; mkdir $o or die "cannot make $o\n";
    my $reason = defined $why && length $why ? $why : 'canon update';
    my $dryflag = $sheets eq 'dry' ? ['--dry-run'] : [];
    my $run = sub {                  # run pipeline scripts from PRICE SHEETS/_PIPELINE; the first failure stops the command
      my @steps = @_;
      in_dir($pipeline, sub {
        for my $s (@steps) {
          my ($env, $script, @args) = @$s;
          local @ENV{ keys %$env } = values %$env;
          print "    perl $script\n";
          my $r = system($^X, $script, @args);
          die "branded price sheets: $script failed (exit " . ($r >> 8) . ") - nothing after it ran; the website and canon are already written and proved\n" if $r;
        }
      });
    };
    my @stamps = (sheet_stamp());   # the date the generators print (two if the build runs past midnight)
    print "  branded price sheets: building all 19 in $o (" . ($sheets eq 'dry' ? 'DRY RUN - nothing placed or published' : "archive reason \"$reason\"") . ")\n";
    $run->(
      [{ WB_OFFICIAL => 1 }, 'gen_pricesheets_wb.pl', $repo, 'template.html', $o],
      [{ WB_OFFICIAL => 1 }, 'gen_docx_wb.pl', $repo, $o],
      [{ WB_OFFICIAL => 1 }, 'gen_idml_wb.pl', $repo, $o],
      [{}, 'gen_trailersheet_wb.pl', $repo, "$o/trailer-content.json"],
      [{}, 'gen_single_wb.pl', $repo, 'template.html', "$o/trailer-content.json", "$o/TRAILER-PRICE SHEET.html", 'EZ Loader Trailers - 2026 Price Sheet - Wooldridge Boats'],
      [{ WB_ONLY => 'trailer' }, 'gen_docx_wb.pl', $repo, $o, "$o/trailer-content.json"],
      [{ WB_ONLY => 'trailer' }, 'gen_idml_wb.pl', $repo, $o, 'trailer', "$o/trailer-content.json"],
      [{}, 'print_all.pl', $o],
      [{}, 'verify_official.pl', $repo, "$o/OUTBOARDS"], [{}, 'verify_official.pl', $repo, "$o/INBOARDS"], [{}, 'verify_official.pl', $repo, "$o/OFFSHORES"],
      [{}, 'verify_trailersheet.pl', $repo, "$o/TRAILER-PRICE SHEET.html"],
    );
    push @stamps, sheet_stamp() unless sheet_stamp() eq $stamps[0];
    my $K = keep_unchanged_sheets($o, dirname($pipeline), \@stamps);
    my @chg = map { $_->[0] } @{ $K->{changed} };
    my $kept = @{ $K->{kept} };
    printf "  branded price sheets: %d of %d changed%s; %d differ from the library only by the printed date - left as they are\n",
      scalar @chg, @chg + $kept, (@chg ? '' : ' - nothing to place'), $kept;
    printf "    changed: %-26s %s\n", @$_ for @{ $K->{changed} };
    my @place;
    push @place, [{}, 'distribute.pl', '--src', $o, '--reason', $reason, @$dryflag] if @chg;
    push @place, [{}, 'publish_sales_tools.pl', $repo, '--sales-tools', $st_sheets, @$dryflag] if defined $st_sheets;   # also brings an earlier owed copy into step
    $run->(@place) if @place;
    my $names = @chg ? ' (' . join(', ', @chg) . ')' : '';
    my $left = $kept ? "; the other $kept differed only by the printed date and were left as they were" : '';
    if ($sheets eq 'dry') { push @done, "branded price sheets built and verified, $kept of " . (@chg + $kept) . " unchanged but for the date (DRY RUN: not placed, SALES TOOLS not published)" }
    elsif (!@chg) { push @done, 'branded price sheets rebuilt and verified: all ' . $kept . ' differed only by the printed date, so none was placed' . ($st_sheets ? '; SALES TOOLS checked against the library' : '') }
    else {
      push @done, scalar(@chg) . " branded price sheet(s) changed$names - rebuilt, verified, placed (old ones archived)" . ($st_sheets ? ' and published to SALES TOOLS' : '') . $left;
    }
    push @owed, "SALES TOOLS price sheets$names: SALES TOOLS/PRICE SHEETS not found from here ("
      . (defined $sales_tools ? "$sales_tools holds no PRICE SHEETS folder" : $sales_how) . '). The library tree holds the new sheets; publish them from'
      . ' PRICE SHEETS/_PIPELINE with: perl publish_sales_tools.pl <website repo> --sales-tools "<SALES TOOLS>/PRICE SHEETS" (the P3 finds it without the flag)'
      if @chg && !defined $st_sheets && $sheets ne 'dry';
  }

  # d. the sales desk's ITEM CODE LOOKUP page (built by QB IMPORT/_build/gen_lookup_canon.pl - P3 only). Since 2026-12-08 it lives in the
  #    Build Hub, BUILD MASTERS/TOOLS/ITEM CODE LOOKUP/index.html. On the Hub's machine it is rebuilt every run and written only when it
  #    differs, so a run here catches up whatever an earlier run elsewhere owed; anywhere else it is owed (see the Hub block above).
  my @lk = grep { $mirror_changed->($_) } qw(BOATS ENGINES OPTIONS TRAILERS);
  push @lk, 'CARRY OUT' if $mirror_changed->('CARRY OUT');
  if (!$hub_owner) { push @hub_owed, 'ITEM CODE LOOKUP (' . join(', ', @lk) . ' changed)' if @lk }
  elsif (-f "$qb_import/_build/gen_lookup_canon.pl") {
    my $page = "$tools/ITEM CODE LOOKUP/index.html";
    mkdir dirname($page) unless -d dirname($page);
    my $new = "$tmpd/lookup.html";
    # a fixed hash seed: the generator joins some search text in Perl hash order, so two unseeded runs on the same canon differ in
    # about 1,200 characters and the page would be rewritten (and CANON.html re-embedded) on every run (measured 2026-12-08)
    { local $ENV{PERL_HASH_SEED} = 0; local $ENV{PERL_PERTURB_KEYS} = 0;
      in_dir("$qb_import/_build", sub { run_perl('gen_lookup_canon.pl', 'gen_lookup_canon.pl', '--canon', $canon_root, '--out', $new) }) }
    if (-f $page && same_but_stamps(slurp_bytes($new), slurp_bytes($page))) { printf "  %-28s unchanged\n", 'ITEM CODE LOOKUP' }
    else {
      put_atomic($page, slurp_bytes($new), 'ITEM CODE LOOKUP (Build Hub)'); push @done, 'ITEM CODE LOOKUP rebuilt from canon (Build Hub)';
      # 2026-10-20: the page is also the "Item codes" tab of CANON.html (embed_lookup.pl mirrors it between the LOOKUP markers).
      # Carry the rebuilt page into the tab now; a failure is loud, not fatal (the tab keeps the previous build until it is re-run).
      my $emb = "$qb_import/_build/embed_lookup.pl";
      if (-f $emb) {
        my $r = system($^X, $emb, '--lookup', $page);
        if ($r) { print "  !! embed_lookup.pl failed (exit " . ($r >> 8) . ") - the Item codes tab in CANON.html still shows the previous build\n";
                  push @owed, 'Item codes tab (CANON.html): embed_lookup.pl failed - read its message above and re-run it' }
        else { push @done, 'Item codes tab (CANON.html) refreshed from the rebuilt lookup page' }
      }
    }
  } else { push @owed, "ITEM CODE LOOKUP page: QB IMPORT/_build/gen_lookup_canon.pl not found under $qb_import" . (@lk ? ' - ' . join(', ', @lk) . ' changed' : '') }

  # e. the used-boat appraiser (reads BOATS + TRAILERS). gencanon.pl stays in its SQUIRREL HOLE folder; the page moves to the Build Hub
  #    (TOOLS/USED BOAT APPRAISER/index.html) on its own cutover day, which leaves MOVED TO THE BUILD HUB.txt in the old folder.
  my $ap = "$sqh/60 SALES AND DEALERS/TRADE INS AND PREOWNED/APPRAISAL TOOL";
  my $ap_hub  = $moved->($ap);
  my $ap_page = $ap_hub ? "$tools/USED BOAT APPRAISER/index.html" : "$ap/WB USED BOAT APPRAISER.html";
  my $ap_chg  = $mirror_changed->('BOATS') || $mirror_changed->('TRAILERS');
  if ($ap_hub && !$hub_owner) { push @hub_owed, 'used-boat appraiser (' . join(', ', grep { $mirror_changed->($_) } qw(BOATS TRAILERS)) . ' changed)' if $ap_chg }
  elsif (!$ap_chg && !$ap_hub) { printf "  %-28s its canon files did not change\n", 'used-boat appraiser' }
  elsif (-f "$ap/gencanon.pl" && -f $ap_page) {
    my $copy = "$tmpd/appraiser.html"; { open my $fh, '>:raw', $copy or die "cannot write $copy\n"; print $fh slurp_bytes($ap_page); close $fh }
    run_perl('gencanon.pl', "$ap/gencanon.pl", $canon_dir, $copy);
    if (same_but_stamps(slurp_bytes($copy), slurp_bytes($ap_page))) { printf "  %-28s unchanged\n", 'used-boat appraiser' }
    else { put_atomic($ap_page, slurp_bytes($copy), $ap_hub ? 'USED BOAT APPRAISER (Build Hub)' : 'WB USED BOAT APPRAISER.html'); push @done, 'used-boat appraiser price block regenerated' . ($ap_hub ? ' (Build Hub)' : '') }
  } else { push @owed, "used-boat appraiser: not reachable from here ($ap_page, $ap/gencanon.pl)" }

  # f. the prop selector (reads the ENGINES tab's motor list). _PIPELINE stays in its SQUIRREL HOLE folder; the page and its two data
  #    files move to the Build Hub (TOOLS/PROP SELECTOR/) on its own cutover day, which leaves MOVED TO THE BUILD HUB.txt in the old folder.
  my $pr = "$sqh/80 ENGINEERING AND DESIGN/PROPULSION REFERENCE/PROP SELECTOR";
  my $pr_hub  = $moved->($pr);
  my $pr_data = $pr_hub ? "$tools/PROP SELECTOR" : $pr;
  my $pr_chg  = $mirror_changed->('ENGINES');
  if ($pr_hub && !$hub_owner) { push @hub_owed, 'prop selector (ENGINES changed)' if $pr_chg }
  elsif (!$pr_chg && !$pr_hub) { printf "  %-28s its canon file did not change\n", 'prop selector' }
  elsif (-f "$pr/_PIPELINE/build_reference.pl" && -f "$pr_data/PROP TEST DATA.js") {
    my $w = "$tmpd/prop"; mkdir $w;
    # staged in Perl, not with cp: Git's perl run from plain PowerShell has no cp on its PATH, and the old system('cp', ...) died here
    # (measured 2026-12-08: "Can't exec cp")
    require File::Copy; require File::Find; require File::Path;
    File::Find::find({ no_chdir => 1, wanted => sub { my $rel = substr($File::Find::name, length("$pr/")); my $to = "$w/$rel";
      if (-d $File::Find::name) { File::Path::make_path($to) } else { File::Copy::copy($File::Find::name, $to) or die "prop selector: cannot stage $rel: $!\n" } } }, "$pr/_PIPELINE");
    File::Copy::copy("$pr_data/PROP TEST DATA.js", "$w/PROP TEST DATA.js") or die "prop selector: cannot stage PROP TEST DATA.js: $!\n";
    in_dir($w, sub { run_perl('build_reference.pl', "$w/_PIPELINE/build_reference.pl", $w, "$repo/_build/specs-data.json", "$canon_dir/ENGINES.csv") });
    if (-f "$pr_data/PROP REFERENCE DATA.js" && same_but_stamps(slurp_bytes("$w/PROP REFERENCE DATA.js"), slurp_bytes("$pr_data/PROP REFERENCE DATA.js"))) { printf "  %-28s unchanged\n", 'prop selector' }
    else { put_atomic("$pr_data/PROP REFERENCE DATA.js", slurp_bytes("$w/PROP REFERENCE DATA.js"), 'PROP REFERENCE DATA.js' . ($pr_hub ? ' (Build Hub)' : '')); push @done, 'prop selector data rebuilt' . ($pr_hub ? ' (Build Hub)' : '') }
  } else { push @owed, "prop selector: not reachable from here ($pr/_PIPELINE, $pr_data/PROP TEST DATA.js)" }

  # The one line a machine that is not the Hub's prints for the tools it may not write (Tyler's Mac, STEPHEN-11).
  push @owed, 'Build Hub tools not rebuilt here - only the P3 writes into the Build Hub (' . $hub_why . '): ' . join('; ', @hub_owed)
    . '. Run the canon command on the P3 with the same workbook; it rebuilds them from the current mirrors and changes nothing else' if @hub_owed;

  # g. the "Boat facts" view in CANON.html (owned by the "CANON - one viewer" session; agreed 2026-10-14).
  #    Every real run; a failure is loud but does not fail the canon run - the canon is already written and proved.
  #    It finds SALES TOOLS itself with the same lookup; a --sales-tools given to this command is passed on.
  my $bf = "$canon_root/_build/BOAT FACTS/build_boat_facts.pl";
  if (-f $bf) {
    my $r = system($^X, $bf, '--canon', $canon_root, '--repo', $repo, (defined $sales_opt && defined $sales_tools ? ('--sales-tools', $sales_tools) : ()));
    if ($r) { print "  !! build_boat_facts.pl failed (exit " . ($r >> 8) . ") - the Boat facts view in CANON.html is stale\n";
              push @owed, 'Boat facts view (CANON.html): build_boat_facts.pl failed - read its message above and re-run it' }
    else { push @done, 'Boat facts view (CANON.html) rebuilt' }
  } else { printf "  %-28s not installed yet (CANON/_build/BOAT FACTS/build_boat_facts.pl)\n", 'Boat facts view' }

  # h. the Pricing data half of CANON.html - canon vs the latest QuickBooks export, including "Prices to type in
  #    QuickBooks" (owned by the "CANON - one viewer" session; command agreed 2026-10-14). P3 only (PowerShell 5.1),
  #    only when a pricing mirror changed: it re-runs the census on the newest export against today's mirrors.
  my @pm = grep { $mirror_changed->($_) } ('BOATS', 'ENGINES', 'OPTIONS', 'TRAILERS', 'PACKAGES', 'CARRY OUT');   # the tabs the census reads
  my $rc = "$qb_import/_build/census/run_census.ps1";
  if (!@pm) { printf "  %-28s no pricing mirror changed - not refreshed\n", 'CANON.html pricing data' }
  elsif ($is_win && -f $rc) {
    print "  CANON.html pricing data: re-running the census on the newest QuickBooks export (" . join(', ', @pm) . " changed)\n";
    my $r = system('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', winpath($rc));
    if ($r) { push @owed, 'CANON.html pricing data: run_census.ps1 failed (exit ' . ($r >> 8) . ') - read its message above, then run it again on the P3' }
    else { push @done, 'CANON.html pricing data refreshed against the newest QuickBooks export (census re-run)' }
  } else { push @owed, 'CANON.html pricing data (incl. "Prices to type in QuickBooks"): run QB IMPORT\_build\census\run_census.ps1 on the P3 - ' . join(', ', @pm) . ' changed' }

  # i. the Sales Order Creator during its SHADOW period (Build Hub 32bd646, 2026-10-14): it still quotes from built-in
  #    copies and turns RED when they differ from WB CANON SOC.json, so after a price change those copies must be
  #    re-synced until Stephen cuts it to canon-only. Build Hub lane: this command prints the lines, never writes the SOC.
  #    It goes quiet by itself once the live SOC no longer carries a built-in const MODELS (the canon-only build).
  my $soc_after = soc_blobs($repo);
  my @chg = grep { $soc_before->{$_} ne $soc_after->{$_} } qw(models rules_overlay trailer_data);
  my $socp = dirname($sqh) . '/BUILD HUB/MISC NECESSARY CONTENT/SALES ORDER CREATOR/SALES ORDER CREATOR.html';
  # The cut to canon-only happened 2026-10-14 (Build Hub a913ea9): the live SOC has no built-in const MODELS, so this
  # stays quiet. It only speaks again if the cut is rolled back (git revert a913ea9) - seen from the P3. A machine
  # that cannot see the SOC (Tyler's Mac) says nothing: after the cut there is nothing to re-sync.
  my $shadow = (-f $socp && slurp_bytes($socp) =~ /^[ \t]*const MODELS = /m) ? 1 : 0;
  if (@chg && $shadow) {
    require Digest::MD5;
    my %line = (models        => qq{perl "$canon_root/_build/sync_soc_models_2026-10-13.pl" "$repo/build-and-price/index.html" "$socp" } . Digest::MD5::md5_hex($soc_before->{models}),
                rules_overlay => qq{perl "$repo/_build/sync_soc_rules.pl"},
                trailer_data  => qq{perl "$repo/_build/sync_soc_trailers.pl"});
    push @owed, 'Sales Order Creator (SHADOW build is live again - the canon-only cut was rolled back)'
      . ': its built-in prices now differ from WB CANON SOC.json, so it shows RED until re-synced. On the P3: commit the Build Hub repo, run '
      . join(' ; ', map { $line{$_} } @chg) . ' ; then commit the Build Hub repo again.';
  }
}

# ------------------------------------------------- 7. the QuickBooks typing list ----
# One line per ^ item whose canon price moved in this run (old mirror -> the workbook now). QuickBooks is
# typed by hand (Stephen, 2026-09-22); this is the decision-free list for whoever types it.
my @qb;
if ($mode eq 'xlsx' && !$dry) {
  my %spec = (BOATS => ['qb_item_full_path', 'price_usd'], ENGINES => ['qb_item_full_path', 'price_usd'], OPTIONS => ['qb_item_full_path', 'price_usd'],
              TRAILERS => ['qb_item_full_path', 'as_stocked_retail'], 'CARRY OUT' => ['qb_caret_item_full_path', 'price_usd']);
  for my $t (sort keys %spec) {
    next unless $mirror_changed->($t) || $old_mirror{$t} ne mirror_bytes($tabs->{$t}, $t, $old_mirror{$t});
    my ($pc, $vc) = @{ $spec{$t} };
    my (%was, %now);
    my ($h0, $r0) = WBSpecCanon::parse_csv_text(Encode::decode('UTF-8', $old_mirror{$t}), $t);
    my %i0; @i0{@$h0} = 0 .. $#$h0;
    for my $r (@$r0) { my $p = $r->[ $i0{$pc} ] // ''; next unless $p =~ /^\^/; $was{$p}{ $r->[ $i0{$vc} ] // '' }++ }
    for my $r (@{ WBPriceCanon::rows_of($tabs->{$t}, $t) }) { my $p = $r->{$pc} // ''; next unless $p =~ /^\^/; $now{$p}{ $r->{$vc} // '' }++ }
    for my $p (sort keys %now) {
      my @n = sort keys %{ $now{$p} }; my @w = sort keys %{ $was{$p} || {} };
      next if @n == 1 && @w == 1 && WBPriceCanon::numeq($n[0], $w[0]);
      my $show = sub { join(' / ', map { $_ eq '' ? 'on request' : $_ } @_) };
      push @qb, [$t, $p, (@w ? $show->(@w) : '(new item)'), $show->(@n), (@n > 1 ? 'ROWS DISAGREE - one QuickBooks item carries one price; settle it in the workbook' : '')];
    }
  }
  if (@qb) {
    # The standing list lives on CANON.html, Pricing data > Home > "Prices to type in QuickBooks" (Stephen 2026-10-14:
    # "more like a section of the sync dashboard"; built by the "CANON - one viewer" session from the census, so a row
    # clears only when the price is typed AND a new QuickBooks export lands). The QB IMPORT CSV this step wrote until
    # then is retired. This run's changes are still printed here.
    print "\nQUICKBOOKS - this run moved " . scalar(@qb) . " QuickBooks price(s):\n";
    printf "  %-48s %12s -> %s %s\n", $_->[1], $_->[2], $_->[3], $_->[4] for @qb;
    push @owed, 'QuickBooks: type the ' . scalar(@qb) . ' price(s) above - they are on CANON.html, Pricing data, "Prices to type in QuickBooks"'
      . (($is_win && -f "$qb_import/_build/census/run_census.ps1") ? '' : ' after the census is re-run on the P3');
  }
}

# ------------------------------------------------------------ the final check ----
if ($mode eq 'xlsx' && !$dry) {
  print "\nFINAL CHECK (everything this run reached, the price-sheet add-ons included):\n";
  my ($rows) = verify_pricing(repo => $repo, tabs => $tabs, mirrors => $canon_dir, soc_file => $soc_out, (-d $pipeline ? (pipeline => $pipeline) : ()));
  printf "  %-40s %-4s %s\n", @$_ for @$rows;
  my $f = grep { $_->[1] eq 'FAIL' } @$rows;
  die "\nFINAL CHECK FAILED - read the table above; the CHANGE LOG was not written.\n" if $f;
}

# ------------------------------------------------------------ 8. the CHANGE LOG ----
my $anything = $price_changes || $content_changes || $note_changes || $fold_changes || $pkg_changes || $marker_adds || $packages_changed || $addons_changed || $rows_changed || $labels_changed || @wording_rows;
if ($mode eq 'xlsx' && !$dry && $anything) {
  my $readme = dirname($canon_dir) . '/README.md';
  my @lt = localtime; my $date = sprintf('%04d-%02d-%02d', $lt[5] + 1900, $lt[4] + 1, $lt[3]);
  my @what; push @what, "$price_changes price(s)" if $price_changes; push @what, "$content_changes spec change(s)" if $content_changes;
  push @what, "$note_changes model-page price note(s)" if $note_changes;
  push @what, "$fold_changes model-page pricing fold(s)" if $fold_changes;
  push @what, "$pkg_changes model-page package fold(s)" if $pkg_changes;
  push @what, "$rows_changed row(s) added or removed" if $rows_changed;
  push @what, 'package prices regenerated' if $packages_changed && !$price_changes;
  push @what, 'trailer shop add-on prices' if $addons_changed && !$price_changes;
  push @what, scalar(@wording_rows) . ' price sheet wording row(s)' if @wording_rows;
  push @what, 'price sheet wording' if $labels_changed && !@wording_rows;
  my $who = (defined $by && length $by) ? "entered by $by" : 'entered by NOT GIVEN - fill in';
  my $disc = (defined $with && length $with) ? "discussed with $with" : 'discussed with NOT GIVEN - fill in';
  my $e = "\n### $date - " . join(', ', @what) . " via the canon command ($who, $disc)\n\n";
  $e .= "- **Why**: $why\n" if defined $why && length $why;
  if ($price_changes) {
    my %bytab; push @{ $bytab{ $_->{tab} } }, $_ for @$price_list;
    for my $t (sort keys %bytab) {
      $e .= "- **$t tab**: " . scalar(@{ $bytab{$t} }) . " price(s): " . join('; ', map { ($_->{key} =~ s/^[A-Z]+\|//r) . ' ' . ($_->{site} eq '' ? 'on request' : $_->{site}) . ' -> ' . ($_->{canon} eq '' ? 'on request' : $_->{canon}) } @{ $bytab{$t} }) . ".\n";
    }
  }
  $e .= "- **Specs**: $content_changes content change(s) carried to the configurator and model pages.\n" if $content_changes;
  $e .= "- **Model-page price note**: $note_changes page(s) now carry the sentence the ENGINES base-engine flag calls for (" . join(', ', @note_moved)
      . "); no canon cell changed - the generator picks it from the flag.\n" if $note_changes;
  $e .= "- **Model-page 2026 Base Pricing fold**: $fold_changes page(s) re-derived from the BOATS tab and the LINEUP name: " . join('. ', @fold_moved) . ".\n" if $fold_changes;
  $e .= "- **Model-page 2026 Package Pricing fold**: $pkg_changes page(s) re-derived from the PACKAGES tab: " . join('. ', @pkg_moved) . ".\n" if $pkg_changes;
  for my $t (sort keys %row_diff) {
    my $d = $row_diff{$t}; my @add = map { s/^[A-Z]+\|//r } @{ $d->{add} }; my @rem = map { s/^[A-Z]+\|//r } @{ $d->{rem} };
    $e .= "- **$t rows**: " . scalar(@add) . " added" . (@add ? ' (' . join(', ', @add) . ')' : '') . "; " . scalar(@rem) . " removed" . (@rem ? ' (' . join(', ', @rem) . ')' : '') . ".\n";
  }
  $e .= "- **TRAILERS tab, PRICE SHEET WORDING rows** (what the official price sheets print for an EZ Loader item; the item name is unchanged): " . join('; ', @wording_rows) . ".\n" if @wording_rows;
  # a guide-only realignment is a website fix, not a canon change, so it does not open an entry by itself
  $e .= "- **Options guide**: $guide_changes typed price(s) re-derived from the workbook.\n" if $guide_changes;
  $e .= "- **Generator run**: `gen_from_canon.pl $VERSION --xlsx` $date, both checks PASS; website files written, NOT pushed (Stephen or Tyler pushes).\n";
  $e .= "- **Done downstream**: " . join('; ', @done) . ".\n" if @done;
  $e .= "- **Owed**: " . join('; ', @owed) . ".\n" if @owed;
  my $rb = slurp_bytes($readme);
  my $eol = ($rb =~ /\r\n/) ? "\r\n" : "\n";
  (my $eb = $e) =~ s/\n/$eol/g;
  $rb .= $eol unless $rb =~ /\n\z/;
  put_atomic($readme, $rb . Encode::encode('UTF-8', $eb), 'README.md CHANGE LOG');
  print "  !! the CHANGE LOG entry has no name - fill in who entered it and who it was discussed with\n" unless defined $by && length $by;
}

print "\nDONE DOWNSTREAM:\n", (@done ? map { "  - $_\n" } @done : "  nothing needed\n") if $mode eq 'xlsx' && !$dry;
# a CSV-only run has no workbook to compare the mirrors with, so it keeps the old blanket line (xlsx runs owe per model, step 5)
push @owed, "Tyler's SPECS-STANDARD FEATURES PDFs (his Mac; verify_spec_canon.pl audits them)" if $content_changes && $mode ne 'xlsx';
print "\nOWED - not done by this run:\n", (@owed ? map { "  - $_\n" } @owed : "  nothing\n");
exit 0;
