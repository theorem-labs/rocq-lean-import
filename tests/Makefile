MAKE_OPTS:= --no-builtin-rules

# Extract the NDJSON archives before building the tests that import them.
# init and stdlib are Git LFS objects, extracted once when absent.
# lean434/strings.ndjson.zip is in Git: lean434/strings.ndjson is extracted (via a temporary file in the same
# directory, checking the strings.ndjson member and replacing atomically) whenever it is absent or older than the
# archive, left alone when at least as new, and fails the make if the archive is missing, unreadable, corrupt or
# lacks that member.
# ids_vectors.tsv is extracted again whenever ids_vectors.tsv.zip is newer than it (Python's zipfile gives the file
# the time it writes it), so a new archive replaces the file an earlier run extracted.
DUMPS := ../dumps
STRINGS_NDJSON := $(DUMPS)/lean434/strings.ndjson
STRINGS_ZIP := $(STRINGS_NDJSON).zip

# The tests whose Redirect logs <test>.expect checks (check_expect.py): after each make of such a test, its
# .expect is checked, and a missing or empty one fails. Every .expect file must belong to a test named here.
# A test whose Redirect logs nothing checks has no .expect: for example path_deferred_saved.v, the library
# tests/path_deferred_reload.v loads, lean434_stack.v, whose log only ci/build-9.2-cut.sh --revert-fix reads, and
# the tests of the base.
EXPECT_TESTS := bvfin_budget bvfin_overflow bvfin_planted bvfin_transport entry_memory entry_timeout entry_timeout_parse \
  fin_transport_bitwise fin_transport_bitwise_absent \
  fin_transport_budget_name fin_transport_fb_whd \
  fin_transport_ceiling fin_transport_charge fin_transport_lemma_refused fin_transport_nest fin_transport_refused \
  fin_transport_shape fin_transport_share \
  fin_transport_values fin_transport_values_differ lean434_bigint_decide lean434_string_length lean434_strings \
  litarith_absent litarith_beq litarith_bits litarith_bits_cap litarith_bits_check litarith_bits_planted litarith_budget litarith_chain \
  litarith_check litarith_combine litarith_combine_taken \
  litarith_combine_taken4 litarith_combine_taken5 litarith_data litarith_data_taken litarith_data_taken4 \
  litarith_data_taken5 litarith_decision litarith_default_limits litarith_depcast litarith_dvd litarith_eval litarith_gcd litarith_hold \
  litarith_let litarith_let_check litarith_memo litarith_mixed litarith_nobool litarith_open litarith_open_check \
  litarith_open_planted litarith_pair_cap litarith_refused litarith_replay litarith_skip \
  nat_transport nat_transport_budget nat_transport_parts nat_transport_step_budget \
  nat_transport_total negative_controls parse_text_numbering parse_text_recovery parse_text_recovery_prefix \
  parse_unclear_id parse_untagged parse_untagged_prefix parse_wrong_payload parse_wrong_payload_prefix path_choice \
  path_deferred_legacy path_deferred_reload path_deferred_string predeclared relcast relcast_absent relcast_depth \
  relcast_lemma relcast_refused rocqchk_literal_below \
  rocqchk_literal_text squashify squashify_decide squashify_match string_literal_mk uint32_legacy_only \
  uint32_legacy_field \
  transport_check transport_walk transport_work uint32_transport_ofnatlt uint32_transport_shiftleft univ_undeclared \
  utf8size_transport_one utf8size_transport_two \
  core ndjson_quot ids_injective ids_vectors ids_vectors_bound ids_red ids_red_value ids_red_type ids_red_form \
  ids_range ids_range_text ids_print_bound ids_bound ids_ulift_down \
  ids_taken ids_order_earlier ids_order_later ids_order_reload_a ids_order_reload_b ids_order_reload_c \
  ids_order_reload_d ids_order_reload_ab ids_order_reload_ba ids_order_reload_gh ids_order_reload_hg \
  ids_order_reload_hg2 ids_order_reload_e1 ids_order_reload_e2 ids_order_reload_e3 ids_order_reload_f \
  ids_order_reload_f2 ids_order_reload_i ids_order_reload_jk ids_order_saved_g ids_order_saved_h ids_order_saved_i \
  ids_order_saved_e ids_order_saved_f ids_text_require ids_module ids_module2 ids_backtrack ids_order_lazy \
  ids_order_lazy2 ids_order_lazy_range ids_order_saved_m1 ids_order_saved_m2 ids_order_saved_m3 ids_order_reload_m \
  ids_order_saved_wkv ids_order_saved_l1 ids_order_saved_l2 ids_order_lazy_require ids_order_reload_l1v \
  ids_order_reload_l12 ids_order_reload_l21 ids_order_lazy_own ids_order_saved_r1 ids_order_reload_r1 \
  ids_order_saved_rc ids_order_saved_rcv ids_order_reload_rc ids_order_prop ids_order_prop_lazy \
  ids_order_lazy_require0 ids_order_require0 ids_order_saved_q0 ids_order_saved_q1 ids_order_reload_q0 \
  ids_order_reload_q1 ids_order_fin ids_order_fin_lazy ids_order_lv ids_order_saved_rcl ids_order_reload_rcl \
  ids_order_saved_mf ids_order_saved_mg ids_order_saved_mgl ids_order_reload_mg ids_order_reload_mgl \
  ids_order_saved_wkvl ids_order_require0_v ids_order_require0_vl ids_order_saved_mf2 ids_order_reload_mgp \
  ids_order_reload_mgpl ids_order_reload_wv ids_order_reload_wvl ids_order_saved_mgpl ids_order_reload_mgpo \
  ids_order_saved_wp ids_order_saved_wpn ids_order_reload_wp ids_order_reload_wpn ids_order_saved_wd ids_order_saved_wdn \
  ids_order_reload_wd ids_order_reload_wdn ids_order_saved_wl ids_order_saved_wln ids_order_reload_wl ids_order_reload_wln \
  ids_order_reload_wxy ids_order_reload_wxyn ids_order_reload_wyx ids_order_reload_wyxn ids_order_saved_wi \
  ids_order_saved_win ids_order_reload_wi ids_order_reload_win ids_order_saved_wu ids_order_saved_wun \
  ids_order_reload_wu ids_order_reload_wun ids_order_saved_m1l ids_order_saved_m2l ids_order_saved_wko \
  ids_order_saved_wkon ids_order_reload_wko ids_order_reload_wkon ids_order_reload_wuh ids_order_reload_wuhn \
  ids_order_reload_wlr ids_order_reload_wlrn ids_order_reload_wlrl ids_order_reload_wlrln ids_order_wl2 \
  ids_order_wl2n ids_order_saved_wf ids_order_saved_wfn ids_order_reload_wf ids_order_reload_wfn \
  ids_order_saved_wup ids_order_saved_wupn ids_order_reload_wup ids_order_reload_wupn ids_order_saved_wfu \
  ids_order_saved_wfun ids_order_reload_wfu ids_order_reload_wfun ids_print_proj_gap ids_order_saved_z \
  ids_order_reload_zh
# The tests of the list $(1) that this make's goals build: all of them for the goal all or for no goal, else
# those a goal names as <test>.vo. EXPECTS and ROCQCHKS share it.
goal_tests = $(if $(or $(filter all,$(MAKECMDGOALS)),$(if $(MAKECMDGOALS),,all)),\
  $(1),\
  $(filter $(patsubst %.vo,%,$(filter %.vo,$(MAKECMDGOALS))),$(1)))
EXPECTS = $(addsuffix .expect,$(call goal_tests,$(EXPECT_TESTS)))
UNLISTED_EXPECTS = $(filter-out $(EXPECT_TESTS:=.expect),$(wildcard *.expect))

# The tests whose .vo the suite checks with rocqchk (the cut's on CI) after the make, because Lean Import stores the
# importer's state in the .vo, which rocqchk must read (src/lean.ml, lean_obj, says what it cannot read). After each
# make of such a test (the goals of EXPECTS), rocqchk checks its .vo with the load path of tests/_CoqProject and the
# flags of ci/build-9.2-cut.sh --check, its output in <test>.rocqchk.log. A failure prints "ROCQCHK FAIL:
# tests/<test>.vo: <the log's first line that is not blank>" and fails the make; a test of the list whose .vo a make
# that passed did not write prints "ROCQCHK MISSING: tests/<test>.vo: ..." and fails it. ci/build-9.2-cut.sh
# (rocqchk_tests) reads this list for the inventory's check:rocqchk rows: the line "ROCQCHK_TESTS :=" and the lines
# a trailing backslash continues it with, and no other assignment to ROCQCHK_TESTS.
ROCQCHK_TESTS := core lean434_bigint rocqchk_literal rocqchk_literal_below rocqchk_literal_over rocqchk_literal_text \
  ids_red ids_taken
ROCQCHKS = $(call goal_tests,$(ROCQCHK_TESTS))

# The saved library each test Requires inside a Redirect, <test>:<library>, read from the tests' lines
# 'Redirect "<log>" From Test Require <library>.': coqdep does not read a Require inside a Redirect, so each is made
# a prerequisite of the test's .vo in Rocq's makefile (SAVED_DEPS, its --eval options); without it make -j could
# compile a test before the library it loads. coqdep finds every other Require itself. Any other line that starts
# "Redirect" and holds "Require" (two libraries on one line, a qualified name, no From Test) stops the make.
REDIRECTED_REQUIRE := ^Redirect +"[^"]*" +From +Test +Require
SAVED_REQUIRES := $(shell grep -E -H '$(REDIRECTED_REQUIRE)' *.v \
  | sed -n -E 's/^([A-Za-z0-9_]+)\.v:Redirect +"[^"]*" +From +Test +Require +((Import|Export) +)?([A-Za-z0-9_]+)\.[[:space:]]*$$/\1:\4/p')
ifneq ($(words $(SAVED_REQUIRES)),$(strip $(shell grep -E -h '^Redirect .*Require' *.v | wc -l)))
$(error tests/Makefile: a Redirect of a Require in tests/*.v that SAVED_REQUIRES does not read)
endif
SAVED_DEPS = $(foreach p,$(SAVED_REQUIRES),--eval='$(firstword $(subst :, ,$(p))).vo: $(lastword $(subst :, ,$(p))).vo')

# The tests that read $(STRINGS_NDJSON): coqdep does not track Lean Import or Lean Check Ids paths, so each reader's
# .vo gets a prerequisite on $(STRINGS_NDJSON) in Rocq's makefile (STRINGS_DEPS, its --eval options). Finding none,
# or a matching filename outside [A-Za-z0-9_]+.v, stops the make.
STRINGS_MATCHES := $(strip $(shell grep -F -l -- '"$(STRINGS_NDJSON)"' *.v | wc -l))
STRINGS_READERS := $(shell grep -F -l -- '"$(STRINGS_NDJSON)"' *.v | sed -n -E 's/^([A-Za-z0-9_]+)\.v$$/\1/p')
ifneq ($(words $(STRINGS_READERS)),$(STRINGS_MATCHES))
$(error tests/Makefile: a tests/*.v file reading $(STRINGS_NDJSON) has a name STRINGS_READERS does not read)
endif
ifeq ($(words $(STRINGS_READERS)),0)
$(error tests/Makefile: no tests/*.v reads $(STRINGS_NDJSON))
endif
STRINGS_DEPS = $(foreach t,$(STRINGS_READERS),--eval='$(t).vo: $(STRINGS_NDJSON)')

define STRINGS_EXTRACT
import os, shutil, sys, tempfile, zipfile

zpath, opath, member = sys.argv[1], sys.argv[2], "strings.ndjson"
if not os.path.isfile(zpath):
    sys.exit(f"tests/Makefile: missing archive {zpath}")
if not os.access(zpath, os.R_OK):
    sys.exit(f"tests/Makefile: unreadable archive {zpath}")
zst = os.stat(zpath)
if os.path.isfile(opath) and os.stat(opath).st_mtime_ns >= zst.st_mtime_ns:
    sys.exit(0)
outdir = os.path.dirname(opath) or "."
tmp = None
try:
    with zipfile.ZipFile(zpath) as zf:
        info = zf.getinfo(member)
        if info.is_dir():
            raise KeyError(f"{member} is a directory")
        with zf.open(info) as src:
            with tempfile.NamedTemporaryFile(dir=outdir, prefix=".strings.ndjson.", suffix=".tmp", delete=False) as dst:
                tmp = dst.name
                shutil.copyfileobj(src, dst)
    umask = os.umask(0o022)
    os.umask(umask)
    os.chmod(tmp, 0o666 & ~umask)
    if os.stat(tmp).st_mtime_ns < zst.st_mtime_ns:
        os.utime(tmp, ns=(zst.st_mtime_ns, zst.st_mtime_ns))
    os.replace(tmp, opath)
    tmp = None
except BaseException as exc:
    if tmp is not None:
        try:
            os.unlink(tmp)
        except OSError:
            pass
    sys.exit(f"tests/Makefile: failed to extract {member} from {zpath}: {exc}")
endef
export STRINGS_EXTRACT

# Rocq's makefile compiles each test (its .vo, .vos and .vok rules) with $(ROCQ) compile. check_expect.py --rocq
# runs that command after it deletes the logs of the test it compiles, so a log only an earlier compile wrote
# cannot satisfy an assertion; a make that compiles nothing keeps the logs.
.PHONY: submake
submake: Makefile.rocq
	@for f in init stdlib; do \
	  test -f $(DUMPS)/$$f.ndjson || \
	    ( cd $(DUMPS) && python3 -m zipfile -e $$f.ndjson.zip $$(dirname $$f) ) || exit; \
	done
	@python3 -c "$$STRINGS_EXTRACT" '$(STRINGS_ZIP)' '$(STRINGS_NDJSON)'
	@test ids_vectors.tsv -nt ids_vectors.tsv.zip || python3 -m zipfile -e ids_vectors.tsv.zip . || exit
	@status=0; failed=0; \
	$(MAKE) $(MAKE_OPTS) -f Makefile.rocq $(SAVED_DEPS) $(STRINGS_DEPS) ROCQ='python3 check_expect.py --rocq $(COQBIN)rocq' $(MAKECMDGOALS) || status=$$?; \
	expects=''; for spec in $(EXPECTS); do \
	  if [ $$status -eq 0 ] || [ -f "$${spec%.expect}.vo" ]; then expects="$$expects $$spec"; fi; \
	done; \
	if [ -n "$$expects" ]; then python3 check_expect.py $$expects || failed=1; fi; \
	for t in $(ROCQCHKS); do \
	  if [ -f "$$t.vo" ]; then \
	    $(COQBIN)rocqchk -silent -o -Q ../src LeanImport -R . Test Test.$$t > "$$t.rocqchk.log" 2>&1 || { \
	      first=$$(sed -n '/[^[:space:]]/{p;q;}' "$$t.rocqchk.log"); \
	      echo "ROCQCHK FAIL: tests/$$t.vo: $${first:-no output}" >&2; failed=1; }; \
	  elif [ $$status -eq 0 ]; then \
	    echo "ROCQCHK MISSING: tests/$$t.vo: no such file after the make (is $$t.v in tests/_CoqProject?)" >&2; failed=1; \
	  fi; \
	done; \
	for spec in $(UNLISTED_EXPECTS); do \
	  echo "EXPECT FAIL: tests/$$spec: its test is not in EXPECT_TESTS of tests/Makefile" >&2; failed=1; \
	done; \
	if [ $$status -eq 0 ]; then status=$$failed; fi; \
	exit $$status

Makefile.rocq: _CoqProject
	$(COQBIN)rocq makefile -f $< -o $@

%:: submake ;

# known sources

Makefile: ;

_CoqProject: ;
