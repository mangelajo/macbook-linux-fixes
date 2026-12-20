# Used by COPR's "make srpm" SCM build method:
#   make -f .copr/Makefile srpm outdir=<dir> spec=<spec>
SPEC    := packaging/macbook-linux-fixes.spec
NAME    := macbook-linux-fixes
VERSION := $(shell sed -n 's/^Version:[[:space:]]*//p' $(SPEC))
# Every COPR build gets a newer release, so dnf sees pushes as updates.
SNAPINFO = .$(shell date -u +%Y%m%d%H%M).git$(shell git rev-parse --short HEAD)

srpm:
	dnf -y install git rpm-build make
	git config --global --add safe.directory '*'
	git archive --format=tar.gz --prefix=$(NAME)-$(VERSION)/ \
	    -o $(outdir)/$(NAME)-$(VERSION).tar.gz HEAD
	rpmbuild -bs $(SPEC) \
	    --define "_sourcedir $(outdir)" --define "_srcrpmdir $(outdir)" \
	    --define "snapinfo $(SNAPINFO)"
