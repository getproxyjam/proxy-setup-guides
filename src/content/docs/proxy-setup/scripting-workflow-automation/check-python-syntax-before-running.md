---
title: "Python Syntax Checker: py_compile"
description: "Catch syntax errors early with Python's built-in compiler tools, AST parsing, and linters, and understand what each check can and cannot detect."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/check-python-syntax-before-running"
primary_keyword: "python syntax checker"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://docs.python.org/3/library/py_compile.html"
  - "https://docs.python.org/3/library/compileall.html"
  - "https://docs.python.org/3/library/ast.html"
  - "https://docs.astral.sh/ruff/"
related:
  - "run-python-script-from-terminal"
  - "embedding-proxy-in-application-code"
  - "python-etl-pipeline-proxy"
---

Run `python3 -m py_compile script.py` for one file, or `python3 -m compileall -q src/` for a tree. Both compile without running your code.

Tested on 2026-12-23: Python 3.14.11 and Ruff 0.17.8 (python:3.14.11-slim).

Python reports syntax errors when it compiles a module, which normally happens on import or when you run a script. You do not have to wait until execution to find a missing colon, an unclosed bracket, or an invalid indentation level. The standard library includes tools that parse and compile code without running it, and linters add style and logic checks on top. Understanding the difference prevents false confidence: passing a syntax check means the file parses, not that imports resolve or the program is correct.

## Compile a single file with py_compile

The `py_compile` module compiles one source file to bytecode and reports syntax errors:

```bash
python3 -m py_compile script.py
```

If the file is valid, the command prints nothing and exits with status zero. If there is a problem, Python prints a traceback with the filename, line number, and offending text. The compiled file is written to `__pycache__` beside the source. To check many files, or a whole package, use `compileall`:

```bash
python3 -m compileall -q src/
```

The `-q` flag prints only errors. Add `-f` to force recompilation even when cached bytecode looks current, and `-x` with a regular expression to skip directories such as virtual environments. `compileall` exits non-zero when compilation fails, which makes it easy to use in a pre-commit hook or CI step.

Note that `py_compile` still executes nothing from the module. It does not evaluate top-level code, so runtime errors, missing packages, and bad environment variables are not caught. It only verifies that the source is syntactically valid for the interpreter version you invoked.

## Parse with ast for programmatic checks

When you need to inspect the syntax tree, use the `ast` module:

```python
import ast
import pathlib
import sys

def check(path: pathlib.Path) -> bool:
    try:
        ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
    except SyntaxError as exc:
        print(f"{path}:{exc.lineno}:{exc.offset}: {exc.msg}")
        return False
    return True

path = pathlib.Path(sys.argv[1])
raise SystemExit(0 if check(path) else 1)
```

`ast.parse` accepts the source text and optional filename, and raises `SyntaxError` with position information. This is useful in editors, code review bots, or migration scripts that need to analyze imports and function definitions without importing the module. `compile(source, filename, "exec")` is another standard-library option that performs the same parse and compile step used by the interpreter.

Feature-version errors are worth noting. Code that uses newer syntax, such as `match` statements or type parameter syntax, fails on an older interpreter. Parse with the same Python version your production runtime uses, or run the checker in the target environment's virtual environment.

## Linters and formatters

Syntax checking is only one slice of static analysis. Ruff is a fast linter that catches undefined names, unused imports, and many common mistakes, and `ruff check` reports real problems rather than only parse failures. For example:

```bash
ruff check src/
```

Ruff reports files that do not parse in an ordinary run; the old `E999` rule was removed and can no longer be selected. A formatter such as `ruff format` or `black` normalizes whitespace, but formatting alone does not prove code parses, so keep the explicit compile step in automation.

Type checkers such as mypy or pyright perform a different analysis. They can flag calls with the wrong argument types or attributes that do not exist, but they generally require imports to be resolvable. They are not syntax checkers and should not replace one.

## What syntax checks do not cover

A file can parse cleanly and still fail immediately:

- **Import errors**: a missing third-party package or a misspelled module name raises `ModuleNotFoundError` at runtime.
- **Name errors**: a variable used before assignment or outside its scope is only detected by linters or by running the code path.
- **Indentation and runtime logic issues**: syntactically valid indentation can still place a statement in the wrong block.
- **Resource and network failures**: bad proxy credentials, unreachable hosts, or invalid URLs appear only when requests are made.
- **Compatibility problems**: syntax valid in one Python version may be unsupported in another, and dependencies can have their own version constraints.

For scripts that fetch data through an HTTP proxy, no syntax checker will detect a malformed proxy URL. Add a startup validation step that parses the URL with `urllib.parse`, checks the scheme and port, and refuses to continue when required configuration is missing.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `SyntaxError: invalid syntax` | The file does not parse. | Fix the line shown under the file name. |
| `invalid-syntax: Expected a parameter or the end of the parameter list` | Ruff's report of the same kind of problem. | Fix the reported location. |
| ``Rule `syntax-error` (`E999`) was removed and cannot be selected.`` | `--select E999` on a current Ruff. | Drop the option. |

## Fit checks into your workflow

Most editors and IDEs run a linter as you type and underline syntax errors immediately. In a terminal, run `python3 -m py_compile` before `python3 script.py` when editing by hand, or configure your editor to do it on save. In a repository, wire `compileall` and the linter into pre-commit and CI so a bad commit fails fast. Cache and dependency directories should be excluded from scans; pass `-x '(\.venv|node_modules)'` to `compileall` or configure the linter's exclude rules.

Keep the check fast and deterministic. Syntax and lint checks need no network and no secrets, so they can run on every push. Then run a small smoke test with placeholder credentials and a test endpoint, including one request through your [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=check-python-syntax-before-running) endpoint, to catch configuration errors before real work begins.
