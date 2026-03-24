# Noise Pattern Registry

Known terminal noise patterns and their fixes. Consult this registry before writing scripts to proactively avoid known issues.

This file is **self-updating** — Claude adds new patterns as they are discovered during tasks.

---

## Python warnings

### openpyxl default style warning
- **Symptom**: `UserWarning: Workbook contains no default style, apply openpyxl's default`
- **Cause**: .xlsx file missing default style definition
- **Fix**: Add `import warnings; warnings.filterwarnings('ignore')` at script top

### python-docx font warnings
- **Symptom**: Font-related warnings when generating Word documents
- **Fix**: Same — `warnings.filterwarnings('ignore')`

---

## Dependency installation

### pip install output flooding
- **Symptom**: Multiple lines of Downloading/Installing/Successfully output
- **Fix**: Use `pip3 install xxx -q` (quiet mode)

### Missing dependency chain errors
- **Symptom**: Script fails → rewrite with different library → that's missing too → install → retry (5 steps of noise)
- **Fix**: Check before writing: `python3 -c 'import xxx' 2>/dev/null && echo OK || pip3 install xxx -q`

---

## File operations

### Write tool code preview
- **Symptom**: Write displays full code content (new files) or full diff (updates)
- **Fix**: Use Bash heredoc for internal scripts ≤15 lines; only use Write for long scripts or deliverables

### Long path display
- **Symptom**: Full absolute paths (80+ chars) cluttering terminal output
- **Fix**: Use variables in scripts to shorten path display

---

## Data output

### Raw data dump
- **Symptom**: Dozens of tab-separated rows with 20+ fields each, completely unreadable
- **Fix**: Script should output only summary conclusions (row count, key stats), not raw rows

---

## Adding new patterns

When you discover a new noise pattern, add it using this format:

```
### Pattern name
- **Symptom**: What appears in the terminal
- **Cause**: Why it happens
- **Fix**: Specific fix to apply
- **Discovered**: YYYY-MM-DD
```
