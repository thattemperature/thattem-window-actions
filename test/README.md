# Navigation regression tests

Focused ERT coverage for the rewritten buffer navigation in `8462a72`.
Production code is unchanged. Three independently loadable suites share one
fixture library; loading a suite defines tests without executing them.

## Dependencies

Use Emacs 31.1 with real `cond-let`, `thattem-mode-line`, `nerd-icons` and
`projectile`. `-Q` does not activate your package directory: supply dependency
load paths explicitly or use an Emacs wrapper that contains them. Verification
used `cond-let` at `b992b54d3958c1f76abb05ecd6f60c645aefd647` and
`thattem-mode-line` at `4bf04de861a4cc3a55353b58e7fbfc755ae07c50`.

For example, on Nix:

```sh
nix-shell -p '(emacsPackagesFor emacs-nox).emacsWithPackages (ep: [ ep.nerd-icons ep.projectile ])'
export EMACSLOADPATH="/path/to/cond-let:/path/to/thattem-mode-line:${EMACSLOADPATH-}"
```

A trailing empty `EMACSLOADPATH` component retains the usual Emacs library paths.
The tests load the real package and dependencies; there are no fallback stubs or
missing-dependency skips. No global minor mode is enabled by the test helper.
Emacs 31.1 is the verified environment, not a claim about older compatibility.

## Run directly

From the project root, with dependencies configured:

```sh
emacs -Q --batch -L . -L test \
  --eval '(progn
    (dolist (file (directory-files "test" t "-tests[.]el$"))
      (load file nil t))
    (ert-run-tests-batch-and-exit "^thattem-window-actions-test--"))'
```

Run one suite independently:

```sh
emacs -Q --batch -L . -L test \
  -l test/thattem-window-actions-category-tests.el \
  -f ert-run-tests-batch-and-exit
```

Interactively, add the project and `test/` to `load-path`, load the desired
suites, then run `M-x ert`. No runner script or CI configuration is required.

## Source and compiled validation

Use a source-only scratch copy for source tests. In a separate scratch copy,
compile the package and every test file with warnings treated as errors:

```sh
emacs -Q --batch -L . -L test \
  --eval '(setq byte-compile-error-on-warn t)' \
  -f batch-byte-compile thattem-window-actions.el test/*.el
```

Run the combined command in a fresh process, changing `"-tests[.]el$"` to
`"-tests[.]elc$"` to load compiled suites explicitly. Inspect `load-history` to
confirm the package, helper and suites came from that scratch directory as
`.elc` files. Each suite should also pass alone and in reversed execution order.
ERT exits nonzero for an unexpected failure.

## Coverage and deliberate policy

- `navigation-tests`: forward/reverse alphabetical order and wraparound,
  one/two-member rings, Unicode/space/percent names, renaming, killed members
  and real `buffer-list` integration using a test-only category.
- `category-tests`: help/shell/fundamental/ordinary classes, derived modes,
  custom and nil category lists, minibuffer exclusion, inclusion of hidden
  nonminibuffer buffers, frame-predicate independence and history independence.
- `window-tests`: dedicated/minibuffer guards, side-window navigation,
  mode/header-line callbacks targeting a nonselected window, caller restoration
  after success/error and fixture cleanup after an injected failure.

The new contract is a name-sorted ring over all live buffers of the starting
category except minibuffers. It wraps, stays on its only member, and does not use
core window-history order, the frame `buffer-predicate`, or core skip rules.
Tests do not revive the old expectation of an exhaustion error or require a
per-buffer formatting restoration mechanism.

Most cases control only the no-argument `buffer-list` boundary. Sorting,
category decisions, `switch-to-buffer`, windows and generated mouse wrappers
remain real; one integration case uses the actual live buffer list. Fixtures
restore selection, frame predicate, window parameters/history/dedication and
buffer ordering on normal/error exits and kill only buffers they created.
Nil-valued window-parameter cells retained by core are treated as equivalent to
absent parameters.

Mouse events are supplied directly to callbacks: these are not graphical
hit-testing or command-loop delivery tests. Full mode lifecycle, display-rule
installation, formatting restoration and unrelated commands are outside this
navigation-focused suite.
