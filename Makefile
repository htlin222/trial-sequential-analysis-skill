# trial-sequential-analysis-skill - common tasks
R      ?= Rscript
CRAN   ?= https://cloud.r-project.org
DEPS    = c("ggplot2","yaml","jsonlite","scales","curl","xml2","RTSA","meta","ragg","svglite","testthat")

.PHONY: help deps install test test-network check demo examples figures skill clean

help:            ## list targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  make %-12s %s\n", $$1, $$2}'

deps:            ## install R package dependencies
	$(R) -e 'p <- $(DEPS); m <- p[!vapply(p, requireNamespace, TRUE, quietly = TRUE)]; if (length(m)) install.packages(m, repos = "$(CRAN)")'

install: deps    ## install the tsaskill R package (and put bin/tsa on your PATH yourself)
	R CMD INSTALL --no-test-load .
	@echo "CLI: $(CURDIR)/bin/tsa  (add $(CURDIR)/bin to PATH)"

test:            ## run the full test suite (offline)
	cd tests && NOT_CRAN=true $(R) testthat.R

test-network:    ## tests including live PubMed queries
	cd tests && NOT_CRAN=true TSA_TEST_NETWORK=true $(R) testthat.R

check:           ## R CMD check
	R CMD build --no-build-vignettes . && _R_CHECK_FORCE_SUGGESTS_=false R CMD check --no-manual tsaskill_*.tar.gz

demo:            ## build the synthetic binary example end to end in ./tsa-demo
	bin/tsa demo tsa-demo

examples:        ## rebuild examples/ and the README figures in docs/figures
	$(R) scripts/build_examples.R

skill:           ## zip the skill for upload to Claude (trial-sequential-analysis.skill)
	rm -f trial-sequential-analysis.skill
	zip -qr trial-sequential-analysis.skill SKILL.md DESCRIPTION NAMESPACE LICENSE Makefile R inst bin docs/*.md -x '*.Rcheck*'
	@echo "wrote trial-sequential-analysis.skill"

clean:           ## remove build artefacts
	rm -rf tsa-demo tsaskill_*.tar.gz tsaskill.Rcheck trial-sequential-analysis.skill
