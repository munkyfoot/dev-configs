# Tests

Behavioral tests for the shell configuration, written with Python's standard-library `unittest`. No packages need to be installed.

## Running

From the repository root:

```bash
python3 -m unittest discover -s tests -v
```

`tests/` is not a package, so select modules or tests through discovery rather than dotted module names:

```bash
python3 -m unittest discover -s tests -p 'test_configs.py' -v         # shared logic, helpers, banner, img2ascii
python3 -m unittest discover -s tests -p 'test_prompt_refresh.py' -v  # interactive Zsh prompt refresh
python3 -m unittest discover -s tests -k focus -v                     # tests whose names match "focus"
```

## Dependencies and skips

| Needed | Used for | If missing |
| --- | --- | --- |
| Python 3.8+ | Running the suite | – |
| Git 2.28+ | Repository fixtures use [`git init -b`](https://git-scm.com/docs/git-init/2.28.0.html); prompt tests also use `git switch` | Tests that create repositories fail |
| Bash, Zsh | Running each shell's checks | Checks for the missing shell are skipped |
| ImageMagick 7 (`magick`) | Real image conversion tests | Those tests are skipped; other `img2ascii` tests use stubs |
| A POSIX pseudo-terminal (macOS or Linux) | `test_prompt_refresh.py` | – |

Install at least one of Bash or Zsh; use both to cover both sets of wrappers. Native Windows is not supported by this test harness.

## Isolation

- Shells start without your startup files (`bash --noprofile --norc`, `zsh -f`), with `HOME` set to a fresh temporary directory and system/global Git configuration disabled.
- Each test creates its repositories, images and stub commands (for example a logging `git` wrapper on `PATH`) inside that temporary directory, which is removed afterwards.
- Interactive prompt tests run `zsh -f -i` in pseudo-terminals they own and shut down only those sessions.

## What the interactive tests cover

`test_prompt_refresh.py` writes the focus sequences (`ESC[I`, `ESC[O`) directly into a pseudo-terminal and checks the shell's response: when reporting is turned on and off, the redrawn prompt, preserved command line, and how often Git runs. It does not exercise a real terminal emulator, so whether a particular app or tmux actually delivers focus events has to be checked by hand.

The tests verify the submission timestamp, gray Git labels before focus is confirmed, and fresh change markers on focus. They also check that idle time, losing focus, and submitting a command cause no extra Git scans, and that existing widgets, key bindings, and exit status are preserved.

## Manual smoke check

Use a disposable Git repository with one committed file and no pending changes. Load the Zsh prompt in two panes in the same working tree. If using tmux, enable `set -g focus-events on`.

1. Type `sleep 5` in the first pane, wait a few seconds, then submit it. The command's timestamp should update to the submission time.
2. Focus the second pane before the command finishes. The new prompt in the first pane should display the branch in gray with `~`.
3. Run `git switch -c smoke-test` in the second pane. The first should keep its gray label until you refocus it. On focus it should show `smoke-test` in cyan.
4. Type some text and leave the cursor in the middle. Edit a tracked file in the other pane. The first pane should show `smoke-test~` while unfocused, then `smoke-test*` when refocused, with the text and cursor intact. Stage the file and repeat to check `+`.
5. Without focus reporting, expect gray labels even after pressing Enter. Discard the scratch repository when finished.
