# Install rules shared by the RPM spec and install.sh.
NAME        = macbook-linux-fixes
VERSION     = 1.1.1
PREFIX     ?= /usr
BINDIR     ?= $(PREFIX)/bin
LIBEXECDIR ?= $(PREFIX)/libexec/$(NAME)
DATADIR    ?= $(PREFIX)/share
UNITDIR    ?= /usr/lib/systemd/system
SLEEPDIR   ?= /usr/lib/systemd/system-sleep
POLKITDIR  ?= $(DATADIR)/polkit-1/actions
PLASMOIDDIR?= $(DATADIR)/plasma/plasmoids
STATEDIR   ?= /var/lib/gpu-mode
DESTDIR    ?=

SUBST = sed -e 's|@BINDIR@|$(BINDIR)|g' -e 's|@LIBEXECDIR@|$(LIBEXECDIR)|g'

.PHONY: all install install-core install-plasma dist
all:
	@echo "Nothing to build. Use 'make install' (see README)."

install: install-core install-plasma

install-core:
	install -D -m 0755 src/bin/gpu-switch        $(DESTDIR)$(BINDIR)/gpu-switch
	install -D -m 0755 src/bin/gpu-mode-status   $(DESTDIR)$(BINDIR)/gpu-mode-status
	install -d $(DESTDIR)$(LIBEXECDIR) $(DESTDIR)$(POLKITDIR) $(DESTDIR)$(UNITDIR) $(DESTDIR)$(SLEEPDIR) $(DESTDIR)$(STATEDIR)
	$(SUBST) src/libexec/gpu-mode-helper > $(DESTDIR)$(LIBEXECDIR)/gpu-mode-helper
	chmod 0755 $(DESTDIR)$(LIBEXECDIR)/gpu-mode-helper
	install -m 0755 src/libexec/dgpu-off $(DESTDIR)$(LIBEXECDIR)/dgpu-off
	$(SUBST) src/polkit/es.ajo.gpu-mode.policy > $(DESTDIR)$(POLKITDIR)/es.ajo.gpu-mode.policy
	chmod 0644 $(DESTDIR)$(POLKITDIR)/es.ajo.gpu-mode.policy
	$(SUBST) src/systemd/dgpu-off.service > $(DESTDIR)$(UNITDIR)/dgpu-off.service
	chmod 0644 $(DESTDIR)$(UNITDIR)/dgpu-off.service
	install -m 0755 src/system-sleep/macbook-sleep-fixes $(DESTDIR)$(SLEEPDIR)/macbook-sleep-fixes

install-plasma:
	install -d $(DESTDIR)$(PLASMOIDDIR)/es.ajo.gpumode/contents/ui
	install -m 0644 plasmoid/metadata.json $(DESTDIR)$(PLASMOIDDIR)/es.ajo.gpumode/metadata.json
	$(SUBST) plasmoid/contents/ui/main.qml > $(DESTDIR)$(PLASMOIDDIR)/es.ajo.gpumode/contents/ui/main.qml
	chmod 0644 $(DESTDIR)$(PLASMOIDDIR)/es.ajo.gpumode/contents/ui/main.qml

dist:
	git archive --format=tar.gz --prefix=$(NAME)-$(VERSION)/ -o $(NAME)-$(VERSION).tar.gz HEAD
