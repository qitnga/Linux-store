Name:           linux-store
Version:        1.0.0
Release:        1
Summary:        GTK Linux desktop application store
License:        LicenseRef-Proprietary
BuildArch:      noarch
Source0:        %{name}-%{version}.tar.gz

Requires:       bash
Requires:       curl
Requires:       python3
Requires:       python3-gobject
Requires:       xterm
%if 0%{?suse_version}
Requires:       libgtk-3-0
Requires:       typelib-1_0-Gtk-3_0
Requires:       librsvg-2-2
%else
Requires:       gtk3
Requires:       librsvg2
%endif

%description
A GTK desktop application store for installing Linux applications from
distribution repositories and Flathub.

%prep
%autosetup -n linux-store-%{version}

%build

%install
install -Dpm 0755 linux-store %{buildroot}%{_bindir}/linux-store
install -Dpm 0644 linux-store.desktop \
    %{buildroot}%{_datadir}/applications/linux-store.desktop
install -Dpm 0644 linux-store.svg \
    %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/linux-store.svg
install -Dpm 0644 assets/apps.json \
    %{buildroot}%{_datadir}/linux-store/apps.json
install -Dpm 0644 assets/install-commands.txt \
    %{buildroot}%{_datadir}/linux-store/install-commands.txt
install -d %{buildroot}%{_datadir}/linux-store/icons
install -pm 0644 assets/icons/* %{buildroot}%{_datadir}/linux-store/icons/

%files
%{_bindir}/linux-store
%{_datadir}/applications/linux-store.desktop
%{_datadir}/icons/hicolor/scalable/apps/linux-store.svg
%{_datadir}/linux-store/apps.json
%{_datadir}/linux-store/install-commands.txt
%{_datadir}/linux-store/icons/*
