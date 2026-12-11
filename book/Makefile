# book/Makefile — The Design of C4
BUILDABOOK ?= buildabook

all: pdf html web readme

pdf:
	$(BUILDABOOK) typst --literal-code
	$(BUILDABOOK) pdf --literal-code

html:
	$(BUILDABOOK) html --literal-code

web:
	$(BUILDABOOK) markdown --literal-code --md-out web
	python3 build-web.py

readme:
	$(BUILDABOOK) readme --literal-code
	python3 -c 'p="README.md"; s=open(p).read().replace(" \u2014 ", ": "); open(p,"w").write(s)'

check:
	$(BUILDABOOK) check --literal-code

clean:
	rm -rf rendered web number_map.csv the-design-of-c4.pdf the-design-of-c4.html

.PHONY: all pdf html web readme check clean
