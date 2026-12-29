MAIN := main
PDF  := $(MAIN).pdf

.PHONY: all pdf diagram clean distclean zip

all: pdf diagram

pdf:
	pdflatex -interaction=nonstopmode -halt-on-error $(MAIN).tex
	bibtex $(MAIN)
	pdflatex -interaction=nonstopmode -halt-on-error $(MAIN).tex
	pdflatex -interaction=nonstopmode -halt-on-error $(MAIN).tex

diagram:
	mkdir -p src/images/figures
	pdflatex -interaction=nonstopmode -halt-on-error -jobname=architecture -output-directory=src/images/figures architecture_standalone.tex
	pdftoppm -png -r 300 -singlefile src/images/figures/architecture.pdf src/images/figures/architecture
	rm -f src/images/figures/architecture.aux src/images/figures/architecture.log

clean:
	rm -f $(MAIN).aux $(MAIN).bbl $(MAIN).blg $(MAIN).log $(MAIN).out \
	      $(MAIN).toc $(MAIN).lof $(MAIN).lot $(MAIN).fls $(MAIN).fdb_latexmk \
	      $(MAIN).glo $(MAIN).gls $(MAIN).glg $(MAIN).acn $(MAIN).acr $(MAIN).alg \
	      $(MAIN).ist $(MAIN).synctex.gz $(MAIN).sta

distclean: clean
	rm -f $(PDF)

zip:
	zip -r -q IOE_Draft_Proposal_LaTeX_v3.zip main.tex preamble.tex vars.tex thapathaliece.cls references.bib README.md Makefile src/
