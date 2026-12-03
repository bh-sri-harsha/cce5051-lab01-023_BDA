# CCE5051 Lab 01 — Git Merge & Rebase Notes

## 1. Git Global Configuration & Aliases

```bash
git config --global init.defaultBranch main
git config --global merge.conflictStyle zdiff3
git config --global core.editor nano
git config --global alias.lg "log --oneline --decorate --graph --all"
git config --global credential.helper 'cache --timeout=10800'
```

- **`git lg`**: Custom alias displaying a compact, color-coded commit graph across all branches (`--oneline --decorate --graph --all`). Must be run inside a directory containing a `.git` folder.
- **`merge.conflictStyle zdiff3`**: Displays three sections during conflicts (`HEAD` / `OURS`, `base` / `BASE`, and incoming / `THEIRS`) with common matching lines stripped out.
- **`git commit -m "msg"` vs. `git commit -am "msg"`**:
  - `-m` commits only files already staged with `git add`.
  - `-am` automatically stages all modified/deleted tracked files and commits them in one step (ignores new untracked files).

---

## 2. `BASE`, `OURS`, and `THEIRS` in Merge vs. Rebase

| Term | Git Stage | Merge (`git merge feature` on `main`) | Rebase (`git rebase main` on `feature`) |
| :--- | :--- | :--- | :--- |
| **`BASE`** | `:1:<file>` | Common ancestor commit before divergence | Common ancestor commit before divergence |
| **`OURS`** | `:2:<file>` | Current branch (`main` / `HEAD`) | Upstream target branch (`main` + already replayed commits at `HEAD`) |
| **`THEIRS`** | `:3:<file>` | Incoming branch (`feature`) | Single incoming `feature` commit currently being replayed |

### Golden Rule for Rebase
- **`OURS`** is always wherever `HEAD` is currently standing.
- **`THEIRS`** is always the single incoming commit currently being replayed onto `HEAD`.

### Why `git merge --abort` Was Safe
- **What it restored**: Removed all conflict markers from working directory files, reset the staging area (index) back to `HEAD`, and deleted `.git/MERGE_HEAD` and `.git/MERGE_MSG`.
- **Why it was safe**: A conflicted merge pauses before creating a merge commit, so `HEAD` never moved and no history was rewritten or lost.

---

## 3. Exercise 02 (`ex02-multi-conflict`) — Resolved Files & Write-up

### Resolved `inventory.py`
```python
def line_total(price, qty):
    return price * qty


def total_value(items, discount_pct=0, tax_pct=0):
    """Return the total value of (price, qty) items after discount and sales tax."""
    subtotal = sum(line_total(p, q) for p, q in items)
    discounted = subtotal * (100 - discount_pct) / 100
    return round(discounted * (100 + tax_pct) / 100, 2)
```

### Resolved `test_inventory.py`
```python
"""Run with: python3 test_inventory.py"""
from inventory import total_value


def test_basic_total():
    assert total_value([(10, 2), (5, 1)]) == 25


def test_discount():
    assert total_value([(100, 1)], discount_pct=10) == 90


def test_tax():
    assert total_value([(100, 1)], tax_pct=18) == 118


def test_discount_then_tax():
    assert total_value([(100, 1)], discount_pct=10, tax_pct=18) == 106.2


if __name__ == "__main__":
    tests = [f for name, f in sorted(globals().items()) if name.startswith("test_")]
    for t in tests:
        t()
    print(f"OK - {len(tests)} tests passed")
```

### Resolved `config.ini`
```ini
[store]
name = Corner Books
currency = INR
low_stock_threshold = 3
```

### Lab Report Write-up: Why Side-Picking Would Have Been Wrong for `config.ini`
Both branches modified different keys inside the same `[store]` block (`main` changed `currency` to `INR`, while `feature/tax` changed `low_stock_threshold` to `3`). Side-picking (`--ours` or `--theirs`) operates at the whole-file level, so choosing `--ours` would have kept `currency = INR` but silently discarded the tax team's `low_stock_threshold = 3` update (reverting it to `5`), whereas choosing `--theirs` would have kept `low_stock_threshold = 3` but overwritten `currency = INR` with `EUR`. Resolving the conflict manually was required to preserve both independent configuration changes.

### Verification Commands
```bash
git diff --check
python3 test_inventory.py
git reset HEAD __pycache__ && rm -rf __pycache__
git add README.md config.ini inventory.py test_inventory.py
git commit
```

---

## 4. Exercise 03 (`ex03-rebase-conflicts`) — Interactive Rebase Guide & Write-up

### Lab Report Write-up: Where the Rebase Stopped & Why Commit B Didn't
- **Stop 1 (Commit A — `69aab5d`, *"Add period to header"*):** Stopped because `69aab5d` modified the report header line, conflicting with `main`'s commit `88135c2` (*"Rename report title"*), which edited the same header line.
- **Why Commit B (`b2cc98e`, *"Add row summary"*) didn't conflict:** Commit B modifies the body/row summary section of `report.py`, which neither `main` (`88135c2`, `fcda804`) nor the earlier commit touched, so Git applied it cleanly.
- **Stop 3 (Commit C — `8800784`, *"Add page count to footer"*):** Stopped because it modified the footer line, conflicting with `main`'s commit `fcda804` (*"Add version to footer"*).

### Lab Report Write-up: What `ours` / `theirs` Meant at Stop 1
During a rebase, Git first checks out the target base (`main` at `fcda804`) and replays feature commits onto it one by one:
- **`OURS` (`HEAD` / `fcda804`):** Upstream `main` (including `88135c2`, *"Rename report title"*).
- **`THEIRS` (`69aab5d`):** The commit from `feature/report-polish` (*"Add period to header"*) currently being replayed onto `main`.

### Step-by-Step Execution
1. Run `git rebase main`
2. **Stop 1 (`Add period to header`)**: Update header in `report.py` to produce `Monthly Sales Report - <period>`, then run:
   ```bash
   git add report.py && git rebase --continue
   ```
3. **Stop 2 (`Add row summary`)**: Applies automatically without stopping.
4. **Stop 3 (`Add page count to footer`)**: Update footer in `report.py` to produce `Generated by reportgen v2 - <pages> page(s)`, then run:
   ```bash
   git add report.py && git rebase --continue
   ```
5. **Verify rewritten history**:
   ```bash
   git lg
   git range-diff main ORIG_HEAD HEAD
   ```
   - `=` indicates an unchanged patch (`Add row summary`).
   - `!` indicates a patch modified during conflict resolution (`Add period to header` and `Add page count to footer`).
