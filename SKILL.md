---
name: visual-progress
description: |
  Real-time task progress bar for Claude Code's terminal.
  Uses statusLine API to show a persistent HUD at the bottom of the terminal.
  Activates automatically on multi-step tasks. No ASCII art, no noisy output.
version: 5.0.0
---

# Visual Progress HUD

Display real-time task progress at the bottom of the terminal. Keep conversation output clean and meaningful.

**This skill activates automatically on every multi-step task.**

---

## 1. When to activate

- **3+ step tasks**: Activate HUD progress tracking
- **1-2 step tasks**: Not needed, just do it
- **Q&A**: Not needed

---

## 2. How it works

Progress updates happen through the **PreToolUse hook**, silently — no visible tool calls.

Embed progress markers in Bash `description` fields. The hook parses them and writes to a progress file. The statusLine script reads it every ~300ms and renders a progress bar at the terminal bottom.

**Key constraint**: Only Bash tool calls trigger the hook. Read/Glob/Grep and other tools don't. Insert lightweight progress-update Bash calls between non-Bash operations.

---

## 3. Progress marker format

### Percentage progress (recommended)

Embed `[P:percentage%:step description:task name]` in Bash description:

```
description: "[P:5%:Scanning folder structure:Contract Review] true"
description: "[P:25%:Reading contract 2/4:Contract Review] true"
description: "[P:60%:Analyzing key clauses:Contract Review] true"
description: "[P:85%:Generating suggestions:Contract Review] true"
```

### Step-based progress

Embed `[P:current/total:step description:task name]` in Bash description:

```
description: "[P:1/8:Reading document 1:Document Summary] true"
description: "[P:5/8:Reading document 5:Document Summary] true"
```

### Task done

Embed `[D:total:completion summary:task name]` in the last Bash call:

```
description: "[D:8:8 documents summarized:Document Summary] true"
```

If the last step isn't a Bash operation, skip the done marker — progress auto-clears after 3 minutes.

---

## 4. Fine-grained progress tracking

### Core principle: Update progress before and after non-Bash operations

Since Read/Glob/Grep don't trigger the hook, insert lightweight Bash calls between these operations to sync progress.

**Method**: Use `Bash(command="true", description="[P:XX%:desc:task]")` as a zero-cost progress update.

### Task breakdown example

**Bad** (4 steps = 25% jumps):
```
Step 1: Scan folder       → 25%
Step 2: Read all files     → 50%   ← stuck here for a long time
Step 3: Analyze content    → 75%
Step 4: Generate summary   → 100%
```

**Good** (fine-grained percentages):
```
[P:3%:Scanning folder:Summary]      → ls directory
[P:5%:Finding files:Summary]        → Glob search
[P:8%:Reading file 1/8:Summary]     → start reading
[P:15%:Reading file 2/8:Summary]
[P:22%:Reading file 3/8:Summary]
...
[P:60%:All files read:Summary]
[P:65%:Analyzing patterns:Summary]  → analysis phase
[P:75%:Identifying trends:Summary]
[P:85%:Compiling data:Summary]
[P:95%:Generating report:Summary]
[D:8:8 files summarized:Summary]    → done
```

### Progress updates around parallel reads

When using Read to read multiple files in parallel, update progress before and after:

```python
# 1. Before: update progress
Bash(command="true", description="[P:8%:Reading 8 documents:task]")

# 2. Parallel Read 8 files (HUD stays at 8%)

# 3. After: update progress
Bash(command="true", description="[P:60%:All documents read, analyzing:task]")
```

---

## 5. Key rules

### Absolute prohibitions

- **NEVER** write to `/tmp/claude-visual-progress.txt` directly via `echo`
- **NEVER** output ASCII progress bars or "Step X/Y" text in conversation

### Progress update command

Use `true` as a zero-side-effect progress update command:
```
Bash(command="true", description="[P:35%:Analyzing contract 3:Review]")
```

This is **allowed and recommended**. `true` has zero overhead, used solely to trigger the hook.

### Tool selection: Prefer dedicated tools

Bash tool calls display raw command strings in the terminal. **Use dedicated tools for actual work**:

| Operation | Use this | Not this |
|-----------|----------|----------|
| Read files | `Read` | `Bash(cat ...)` |
| Find files | `Glob` | `Bash(find ...)` / `Bash(ls ...)` |
| Search content | `Grep` | `Bash(grep ...)` / `Bash(rg ...)` |
| Edit files | `Edit` | `Bash(sed ...)` |
| Write files | `Write` | `Bash(echo > ...)` |
| **Update progress** | `Bash(true)` | — |

### Bash commands: Short with descriptions

When Bash is needed for actual work, embed progress markers:
- Keep commands short
- `description` field contains progress marker + purpose

### Conversation text: Only meaningful content

Progress is shown in the bottom HUD. Conversation output should only include:
- Meaningful findings and results
- Questions requiring user decisions
- Error or plan change explanations
- One-line completion summary

---

## 6. Clean terminal: Output governance for all tools

**Core principle**: Every visible line in the terminal should be understandable to the user. All tool outputs (Bash, Write, Read, Glob, Grep, Edit) need governance.

### 6.1 Script execution: Tiered by length

Write tool displays **full code preview** (new files) or **full diff** (updates). For internal utility scripts, this is unnecessary noise. Choose approach by script length:

#### Short scripts (≤3 lines): Bash heredoc, no file needed

```
→ "Counting delivery records."
Bash(command="python3 <<'PY'\nimport openpyxl\nsh=openpyxl.load_workbook('file.xlsx').active\nprint(f'{sh.max_row-1} records')\nPY",
     description="[P:80%:Counting records:task] Read Excel summary")
```

#### Medium scripts (4-15 lines): Bash heredoc write + execute in one step

```
→ "Reading Excel data and computing summary statistics."
Bash(command="cat > /tmp/_s.py <<'PY'\nimport openpyxl\n...\nPY\npython3 /tmp/_s.py",
     description="[P:80%:Analyzing data:task] Read Excel summary")
```

#### Long scripts (>15 lines) or deliverables: Write + Bash

Only use Write for scripts when:
1. Script exceeds 15 lines (heredoc becomes unwieldy)
2. Script is a deliverable (user may want to keep/reuse it)

```
→ "Generating document creation script."
Write("/tmp/_gen_doc.py", "from docx import Document\n...")
Bash(command="python3 /tmp/_gen_doc.py", description="Generate Word document")
```

#### Never do

- `python3 -c "multi-line code with \n"` — escape characters make terminal output unreadable

### 6.2 Bash description: Always explain purpose

Every Bash call must have a clear description explaining **what** it does (not **how**):

```
description: "[P:30%:Reading reference document:task] Extract docx text content"
description: "List project files on Desktop"
description: "[P:50%:Analyzing delivery data:task] Read Excel income records"
```

### 6.3 After errors: Immediately explain in natural language

When a Bash command fails (non-zero exit, traceback, etc.), **immediately** explain:
1. What you were trying to do
2. Why it failed
3. What you'll do next

**Never** leave an error hanging without explanation.

### 6.4 Avoid cascading errors

If the first command fails, **don't immediately retry with a slightly different approach** producing a second error. Analyze the cause, determine a viable fix, then execute. One error is tolerable; three consecutive errors make the terminal unreadable.

### 6.5 Truncate long output

If Bash output will be long (e.g., `ls -R` on a large directory, `git log`), proactively add `| head -n 30` to prevent terminal flooding.

### 6.5b Raw data output: Summarize, don't dump

When Bash output is raw data (Excel rows, CSV, JSON, query results), users see an unreadable wall of text.

**Bad**: Script prints 29 rows of tab-separated data, 20+ fields per row.

**Good**: Script internally summarizes — `print(f"{len(rows)} records, date range: {first} - {last}")`.

**Principle**: Data is for your analysis. The terminal shows only conclusions.

### 6.6 Write tool: Only for long scripts and deliverables

Write produces the **most visual noise** of all tools (full code preview or diff).

1. **Avoid when possible** — ≤15 line utility scripts use Bash heredoc instead
2. **Explain before using** — output one line explaining what the file is
3. **Get it right first time** — avoid multiple Writes to the same file
4. **Deliverables are fine** — document generation scripts, config files, etc.

### 6.7 General principle: Review from user's perspective

Before any tool call, imagine what the user sees in the terminal:
- **Bash**: `command` field content + execution output/errors
- **Write**: file path + first few lines preview
- **Read**: file path (PDF/images render inline)
- **Glob/Grep**: list of matching results

Ensure the user can understand "what's happening" from the `description` field or surrounding text.

### 6.8 Python scripts: Check dependencies before writing

Before writing any script that needs non-stdlib packages, **silently check if dependencies are installed**:

```python
# 1. Check dependency (silent, no success output)
Bash(command="python3 -c 'import xlrd' 2>/dev/null && echo OK || pip3 install xlrd -q",
     description="Ensure xlrd is installed")

# 2. Then write and execute the script
```

**Core principle**: Scripts must **succeed on first execution**. All prep work (dependency checks, installs) happens before writing.

### 6.9 Installing dependencies: Quiet with explanation

Use `-q` (quiet) flag when installing Python packages:

```
Bash(command="pip3 install xlrd -q", description="Install xlrd for reading .xls files")
```

### 6.10 Read tool: Explain before reading

- Before reading PDF/image files, explain what you're reading and why
- Before parallel reads of multiple files, explain what the batch is
- After Read failures, immediately explain cause and alternative

### 6.11 Glob/Grep tools: Context before and after

- Before: briefly state what you're looking for
- After: summarize what was found (especially when results are numerous)

### 6.12 Edit tool: Explain before editing

- Before Edit, state what you're changing and why
- For large edits (10+ lines), give more detailed explanation

### 6.13 Parallel tool calls: Group explanation

When launching multiple tool calls in parallel, explain the batch beforehand:

```
→ "Reading the complaint, agreement, and insurance policy in parallel."
[parallel] Read("complaint.pdf") + Read("agreement.pdf") + Read("policy.pdf")
```

### 6.14 Output governance checklist

Before any tool call, run through this checklist:

| Check | Action |
|-------|--------|
| Can the user understand this step? | Add description or surrounding text |
| Will output exceed ~20 lines? | Truncate or summarize in script |
| Is output raw data? | Format in script, output only conclusions |
| Might it error? | Check preconditions first (deps, file exists) |
| Will user understand the error? | Follow up with explanation |
| Is this a parallel call? | Explain the batch purpose |
| Is it a PDF/image? | Explain what you're reading |

---

## 7. Self-monitoring and optimization

### 7.1 How it works

After each tool call produces output, check for visual noise. If a new noise pattern is found, **fix it during the current task**:
1. Explain the noise to the user in natural language
2. Apply the fix to subsequent similar operations immediately
3. After the task, log the new pattern in `noise-registry.md`

### 7.2 Detection triggers

After each Bash output, scan for:
- Python `Warning:` / `UserWarning:` / `DeprecationWarning:`
- pip/npm install output exceeding 3 lines
- Tracebacks / error messages
- Output exceeding 20 lines (possible data dump)
- Lines with file paths longer than 80 characters

### 7.3 Fix workflow

Standard response to detected noise:

```
1. Explain to user:
   → "openpyxl emitted a style warning — harmless. Future scripts will suppress it."

2. Fix subsequent operations:
   - Python warnings → add import warnings; warnings.filterwarnings('ignore')
   - pip output too long → add -q flag
   - Output too long → add | head -n or summarize in script
   - Long paths → use variables to shorten

3. After task, write new pattern to noise-registry.md
```

### 7.4 Noise pattern registry

Known patterns and fixes are recorded in `noise-registry.md` (same directory). Consult the registry before writing scripts to proactively avoid known issues.

---

## 8. Language

Always match the user's language. Step descriptions, completion summaries, and explanations should use the same language the user writes in.
