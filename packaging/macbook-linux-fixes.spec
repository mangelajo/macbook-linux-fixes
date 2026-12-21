Name:           macbook-linux-fixes
Version:        1.1.1
Release:        1%{?snapinfo}%{?dist}
Summary:        GPU switching and suspend fixes for 2013-2015 MacBook Pros

License:        MIT
URL:            https://github.com/mangelajo/macbook-linux-fixes
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz

BuildArch:      noarch
BuildRequires:  make
BuildRequires:  systemd-rpm-macros
Requires:       polkit
Requires:       kmod
# chattr, used by gpu-switch
Requires:       e2fsprogs
%{?systemd_requires}

%description
Fixes for running Linux on 2013-2015 MacBook Pros (tested on MacBookPro11,5):

- gpu-switch: choose the Intel or discrete GPU for the next boot through the
  gpu-power-prefs EFI variable.
- dgpu-off.service: power off the discrete GPU when the Intel GPU drives the
  screen.
- A systemd sleep hook that works around three suspend bugs: the BCM43602
  WiFi firmware hanging after resume (which then blocks every later suspend),
  a Bluetooth timeout on resume, and CPU cores taking ~3 s each to come back
  during resume (20+ s wake-ups).

%package plasma
Summary:        KDE Plasma tray widget to pick the GPU for the next boot
Requires:       %{name} = %{version}-%{release}
Requires:       plasma-workspace

%description plasma
A system tray widget for KDE Plasma 6 that shows which GPU drives the screen
on a dual-GPU MacBook Pro and lets you pick the GPU for the next boot.

%prep
%autosetup

%build
# Nothing to build.

%install
%make_install \
    PREFIX=%{_prefix} \
    LIBEXECDIR=%{_libexecdir}/%{name} \
    UNITDIR=%{_unitdir} \
    SLEEPDIR=%{_systemd_util_dir}/system-sleep \
    STATEDIR=%{_sharedstatedir}/gpu-mode
install -d %{buildroot}%{_presetdir}
echo "enable dgpu-off.service" > %{buildroot}%{_presetdir}/90-%{name}.preset

%post
%systemd_post dgpu-off.service
# Start the widget's "next boot" as whatever GPU is active now.
if [ ! -s %{_sharedstatedir}/gpu-mode/next-boot ]; then
    %{_bindir}/gpu-mode-status | sed -n 's/^active=//p' > %{_sharedstatedir}/gpu-mode/next-boot || :
fi

%preun
%systemd_preun dgpu-off.service

%postun
%systemd_postun dgpu-off.service

%files
%license LICENSE LICENSE.gpu-switch
%doc README.md
%{_bindir}/gpu-switch
%{_bindir}/gpu-mode-status
%{_libexecdir}/%{name}/
%{_datadir}/polkit-1/actions/es.ajo.gpu-mode.policy
%{_unitdir}/dgpu-off.service
%{_presetdir}/90-%{name}.preset
%{_systemd_util_dir}/system-sleep/macbook-sleep-fixes
%dir %{_sharedstatedir}/gpu-mode
%ghost %{_sharedstatedir}/gpu-mode/next-boot

%files plasma
%{_datadir}/plasma/plasmoids/es.ajo.gpumode/

%changelog
* Mon Dec 21 2026 Miguel Angel Ajo Pelayo <1176434+mangelajo@users.noreply.github.com> - 1.1.1-1
- dgpu-off: wait for the discrete GPU driver to finish probing before powering
  the card off; doing it mid-probe could leave the screen dead at boot

* Sun Dec 20 2026 Miguel Angel Ajo Pelayo <1176434+mangelajo@users.noreply.github.com> - 1.1.0-1
- First package: gpu-switch, dgpu-off.service, sleep hook, Plasma widget
