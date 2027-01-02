# BE Major Project Draft Proposal (Thapathali Campus, DOECE)

**Title:** Formal Verification and Experimental Evaluation of Safe KV-Cache Reclamation under Stalled Transfers in Disaggregated LLM Inference  
**Authors (by Roll No.):**
- Pratik Pant (`THA080BCT028`)
- Sitish Kumar Jayaswal (`THA080BCT042`)
- Srijal Basnet (`THA080BCT044`)

## Template & Structure Compliance

Built directly on the official [Thapathali Campus DOECE LaTeX Template](https://github.com/emistcioe/LaTeX-Template-Thapathali-Campus-DOECE) (`thapathaliece.cls`, `_coverBase.tex`, `logo.png`) and structured according to the official **BE Draft Proposal Structure** (`0_draft.md`):

1. Cover Page (`src/frontmatter/_coverBase.tex` + `vars.tex`)
2. Abstract (`src/frontmatter/abstract.tex`)
3. Introduction (`src/chapters/intro.tex`)
4. Objectives (`src/chapters/objectives.tex`)
5. Literature Review (`src/chapters/literature.tex`)
6. Proposed System and Methodology (`src/chapters/method.tex`, `src/chapters/diagram.tex`)
7. Hardware and Software Requirements (`src/chapters/requirements.tex`)
8. Expected Outcomes (`src/chapters/outcomes.tex`)
9. References (`references.bib`, IEEE format)

## Asset & Folder Layout (Ready for Proposal, Mid-Term & Final Reports)

- `src/images/logo.png` — Official TU logo
- `src/images/diagrams/` (`\vectorpath`) — Editable TikZ vector diagrams (`architecture.tex`)
- `src/images/figures/` (`\imgpath`) — Exported figures (`architecture.png`, `architecture.pdf`)
- `src/frontmatter/` — Cover page, abstract (ready for certificate, declaration, TOC later)
- `src/chapters/` — Modular chapters
- `src/backmatter/` — Ready for appendices in progress/final reports

## How to Build

### Local (Pre-configured with TinyTeX in `~/.TinyTeX` and `~/.local/bin`)
```bash
make          # builds main.pdf + exports 300-DPI architecture PNG/PDF
make pdf      # builds main.pdf only
make diagram  # exports src/images/figures/architecture.{png,pdf}
make clean    # cleans auxiliary build files
make zip      # packages Overleaf-ready IOE_Draft_Proposal_LaTeX_v3.zip
```
Or with `latexmk`:
```bash
latexmk -pdf main.tex
```

### Overleaf
Upload `IOE_Draft_Proposal_LaTeX_v3.zip` as a new Overleaf project, set `main.tex` as the main document, and compile with **pdfLaTeX**.

> `Team-notes.md` is for internal team planning and viva preparation; it is not included in `main.tex` or the Overleaf ZIP.

## TLC pilot (`tlc-pilot/`)

`Reclaim.tla` is a small bounded model of the destination blocks, separate from VeriServe's `PdCore.tla`. Each folder in `runs/` holds the configuration and log of one pilot check reported or summarised in the proposal.

To repeat a run, copy its `Reclaim.cfg` next to `Reclaim.tla` and run:

```bash
java -cp tla2tools.jar tlc2.TLC -deadlock -workers 4 Reclaim
```

The `f_u1`, `f_u2` and `f_u3` runs are unsafe on purpose and must report a violation. The `wait_100`, `wait_50`, `f_q1cap` and `f_q2cap` runs show that capacity is not guaranteed to return.

> `docs/`, `Team-notes.md`, `architecture_standalone.tex` and the `architecture` diagrams still describe the earlier three-objective version.
