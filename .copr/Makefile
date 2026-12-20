# Used by COPR's "make srpm" SCM build method:
#   make -f .copr/Makefile srpm outdir=<dir> spec=<spec>
SPEC    := packaging/macbook-linux-fixes.spec
NAME    := macbook-linux-fixes
VERSION := $(shell sed -n 's/^Version:[[:space:]]*//p' $(SPEC))

# Every COPR build gets a newer release (timestamp + git hash), so dnf sees
# each push as an update. It is written into the spec itself because COPR
# rebuilds the binary RPMs from the SRPM's spec, where a --define is lost.
srpm:
	dnf -y install git rpm-build make
	git config --global --add safe.directory '*'
	git archive --format=tar.gz --prefix=$(NAME)-$(VERSION)/ \
	    -o $(outdir)/$(NAME)-$(VERSION).tar.gz HEAD
	snap=".$$(date -u +%Y%m%d%H%M).git$$(git rev-parse --short HEAD)"; \
	sed -i "s/%{?snapinfo}/$$snap/" $(SPEC); \
	grep '^Release:' $(SPEC); \
	rpmbuild -bs $(SPEC) \
	    --define "_sourcedir $(outdir)" --define "_srcrpmdir $(outdir)"
