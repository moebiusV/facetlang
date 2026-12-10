# book/Makefile — The Design of C4
BUILDABOOK ?= buildabook

all: pdf html readme

pdf:
	$(BUILDABOOK) typst --literal-code
	$(BUILDABOOK) pdf --literal-code

html:
	$(BUILDABOOK) html --literal-code

readme:
	$(BUILDABOOK) readme --literal-code

check:
	$(BUILDABOOK) check --literal-code

clean:
	rm -rf rendered number_map.csv the-design-of-c4.pdf the-design-of-c4.html

.PHONY: all pdf html readme check clean
